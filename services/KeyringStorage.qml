pragma Singleton
pragma ComponentBehavior: Bound

import qs
import qs.modules.common
import qs.modules.common.functions
import Quickshell;
import Quickshell.Io;
import QtQuick;

/**
 * For storing sensitive data in the keyring.
 * Use this for small data only, since it stores a JSON of the contents directly and doesn't use a database.
 */
Singleton {
    id: root

    signal dataChanged()
    signal saved(bool ok)

    property bool loaded: false
    property bool readFailed: false
    property var keyringData: ({})
    
    property var properties: {
        "application": "illogical-impulse",
        "explanation": Translation.tr("For storing API keys and other sensitive information"),
    }
    property var propertiesAsArgs: Object.keys(root.properties).reduce(
        function(arr, key) {
            return arr.concat([key, root.properties[key]]);
        }, []
    )
    property string keyringLabel: Translation.tr("%1 Safe Storage").arg("illogical-impulse")

    property var pendingFields: []
    readonly property int credentialPartLength: 1200

    function credentialTarget(index) {
        return index === 0 ? root.properties.application : `${root.properties.application}#${index}`;
    }

    function storedText() {
        const credentials = WindowsNative.credentials;
        if (!credentials)
            return null;
        let raw = credentials.read(root.credentialTarget(0));
        if (!raw)
            return credentials.exists(root.credentialTarget(0)) ? null : "";
        for (let index = 1; index < 64 && credentials.exists(root.credentialTarget(index)); index++) {
            const part = credentials.read(root.credentialTarget(index));
            if (!part)
                return null;
            raw += part;
        }
        return raw;
    }

    function readStored() {
        const raw = root.storedText();
        root.readFailed = raw === null;
        if (raw === null) {
            console.error("[KeyringStorage] Could not read the stored credential, keeping it untouched.");
            return null;
        }
        if (raw.length === 0)
            return {};
        try {
            const data = JSON.parse(raw);
            if (data && typeof data === "object")
                return data;
        } catch (e) {}
        console.error("[KeyringStorage] Failed to parse stored credential, starting empty.");
        return {};
    }
    onLoadedChanged: {
        if (!root.loaded || root.pendingFields.length === 0)
            return;
        const pending = root.pendingFields;
        root.pendingFields = [];
        for (const field of pending)
            root.setNestedField(field.path, field.value);
    }

    function setNestedField(path, value) {
        if (!root.loaded) {
            root.pendingFields = root.pendingFields.concat([{ path: path, value: value }]);
            root.fetchKeyringData();
            return;
        }
        if (Platform.isWindows) {
            const stored = root.readStored();
            if (stored !== null)
                root.keyringData = stored;
        }
        if (!root.keyringData) root.keyringData = {};
        let keys = path;
        let obj = root.keyringData;
        let parents = [obj];

        // Traverse and collect parent objects
        for (let i = 0; i < keys.length - 1; ++i) {
            if (!obj[keys[i]] || typeof obj[keys[i]] !== "object") {
                obj[keys[i]] = {};
            }
            obj = obj[keys[i]];
            parents.push(obj);
        }

        // Set the value at the innermost key
        obj[keys[keys.length - 1]] = value;

        // Reassign each parent object from the bottom up to trigger change notifications
        for (let i = keys.length - 2; i >= 0; --i) {
            let parent = parents[i];
            let key = keys[i];
            // Shallow clone to change object identity (spread replaced with Object.assign)
            parent[key] = Object.assign({}, parent[key]);
        }

        // Finally, reassign root.keyringData to trigger top-level change
        root.keyringData = Object.assign({}, root.keyringData);

        saveKeyringData();
    }

    function fetchKeyringData() {
        if (Platform.isWindows) {
            if (!WindowsNative.credentials) {
                Qt.callLater(() => root.fetchKeyringData());
                return;
            }
            root.keyringData = root.readStored() ?? {};
            root.loaded = true;
            return;
        }
        // console.log("[KeyringStorage] Fetching keyring data...");
        // console.log("[KeyringStorage] getData command:'" + getData.command.join("' '") + "'");
        getData.running = true;
    }

    function saveKeyringData() {
        if (Platform.isWindows) {
            if (!WindowsNative.credentials) {
                Qt.callLater(() => root.saveKeyringData());
                return;
            }
            if (root.readFailed) {
                console.error("[KeyringStorage] Not saving, the stored credential could not be read.");
                root.saved(false);
                return;
            }
            const text = JSON.stringify(root.keyringData);
            let count = 0;
            let ok = true;
            for (let start = 0; start === 0 || start < text.length; start += root.credentialPartLength) {
                if (!WindowsNative.credentials.write(root.credentialTarget(count), text.slice(start, start + root.credentialPartLength))) {
                    console.error(`[KeyringStorage] Failed to save part ${count} of the stored credential.`);
                    ok = false;
                }
                count++;
            }
            for (let index = count; index < 64 && WindowsNative.credentials.exists(root.credentialTarget(index)); index++)
                WindowsNative.credentials.remove(root.credentialTarget(index));
            root.dataChanged();
            root.saved(ok);
            return;
        }
        saveData.stdinEnabled = true;
        saveData.running = true;
    }

    Process {
        id: saveData
        command: [
            "secret-tool", "store", "--label=" + keyringLabel,
            ...propertiesAsArgs,
        ]
        onRunningChanged: {
            if (saveData.running) {
                // console.log("[KeyringStorage] Saving with command: '" + saveData.command.join("' '") + "'");
                saveData.write(JSON.stringify(root.keyringData));
                root.dataChanged()
                stdinEnabled = false // End input stream
            }
        }
        onExited: (exitCode, exitStatus) => root.saved(exitCode === 0)
    }

    Process {
        id: getData
        command: [ // We need to use echo for a newline so splitparser does parse
            "bash", "-c", `${Directories.scriptPath}/keyring/try_lookup.sh 2> /dev/null`,
        ]
        stdout: StdioCollector {
            id: keyringDataOutputCollector
            onStreamFinished: {
                const data = keyringDataOutputCollector.text;
                if (data.length === 0 || !data.startsWith("{")) return;
                try {
                    root.keyringData = JSON.parse(data);
                    // console.log("[KeyringStorage] Keyring data fetched:", JSON.stringify(root.keyringData));
                } catch (e) {
                    console.error("[KeyringStorage] Failed to get keyring data, reinitializing.");
                    root.keyringData = {};
                    saveKeyringData()
                }
            }
        }
        onExited: (exitCode, exitStatus) => {
            // console.log("[KeyringStorage] Keyring data fetch process exited with code:", exitCode);
            if (exitCode === 1) {
                console.error("[KeyringStorage] Entry not found, initializing.");
                root.keyringData = {};
                saveKeyringData()
            }
            if (exitCode !== 2) {
                root.loaded = true;
            }
        }
    }
    
}
