pragma ComponentBehavior: Bound
pragma Singleton
import qs.modules.common
import qs.modules.common.utils
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Controls
import Qt.labs.synchronizer
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string defaultScreenshotDir: `${FileUtils.trimFileProtocol(Directories.pictures)}/Screenshots`

    function saveDir() {
        const custom = Config.options.screenSnip.savePath;
        if (!Platform.isWindows) return custom;
        if (!Config.options.screenSnip.saveToFolder) return "";
        return custom !== "" ? custom : root.defaultScreenshotDir;
    }

    enum Action {
        Copy,
        Edit,
        Search,
        CharRecognition,
        Record,
        RecordWithSound
    }

    property string imageSearchEngineBaseUrl: Config.options.search.imageSearch.imageSearchEngineBaseUrl
    property string fileUploadApiEndpoint: "https://uguu.se/upload"

    property var _pendingOcr: ({})
    property string _editPath: ""

    function removeWindowsTemp(path) {
        if (!path) return;
        const shot = WindowsNative.ready ? WindowsNative.screenshot : null;
        if (typeof shot?.discardCapture === "function") shot.discardCapture(path);
        else Quickshell.execDetached(["cmd", "/c", "del", "/f", "/q", path.replace(/\//g, "\\")]);
    }

    Connections {
        target: (Platform.isWindows && WindowsNative.ready) ? WindowsNative.ocr : null
        function onRecognized(requestId, text, ok, error) {
            if (!(requestId in root._pendingOcr)) return;
            const path = root._pendingOcr[requestId];
            delete root._pendingOcr[requestId];
            root.removeWindowsTemp(path);

            if (ok) {
                WindowsNative.clipboard.copyText(text);
                const preview = text.length > 200 ? text.slice(0, 200) + "…" : text;
                Notifications.sendDesktop(Translation.tr("Text copied"), preview || Translation.tr("(no text found)"));
            } else {
                Notifications.sendDesktop(Translation.tr("Text recognition failed"), error);
            }
        }
    }

    readonly property string windowsLensScript: FileUtils.trimFileProtocol(`${Directories.scriptPath}/images/lens-search.ps1`)
    property string _lensPage: ""

    function searchWithLens(imagePath, pagePath) {
        lensPageCleanup.stop();
        if (root._lensPage !== "" && root._lensPage !== pagePath) root.removeWindowsTemp(root._lensPage);
        root._lensPage = pagePath;
        lensProc.exec(["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden",
            "-File", root.windowsLensScript, "-Image", imagePath, "-Page", pagePath]);
    }

    Process {
        id: lensProc
        stderr: StdioCollector { id: lensErr }
        onExited: (exitCode) => {
            if (exitCode === 0) {
                lensPageCleanup.restart();
                return;
            }
            console.warn("[Region Selector] Google Lens search failed:", lensErr.text.trim());
            root.removeWindowsTemp(root._lensPage);
            root._lensPage = "";
            Notifications.sendDesktop(Translation.tr("Image search failed"), Translation.tr("Could not prepare the screenshot for Google Lens"));
        }
    }

    Timer {
        id: lensPageCleanup
        interval: 60000
        onTriggered: {
            root.removeWindowsTemp(root._lensPage);
            root._lensPage = "";
        }
    }

    function timestampForFilename() {
        const d = new Date();
        const pad = n => String(n).padStart(2, "0");
        return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}_${pad(d.getHours())}.${pad(d.getMinutes())}.${pad(d.getSeconds())}`;
    }

    function runWindows(x, y, width, height, screenshotPath, action, saveDir = "", monitorOffsetX = 0, monitorOffsetY = 0) {
        if (!WindowsNative.ready || !WindowsNative.screenshot || !WindowsNative.clipboard) {
            console.warn("[Region Selector] Windows native helpers not ready, skipping snip.");
            return;
        }

        const rx = Math.round(x);
        const ry = Math.round(y);
        const rw = Math.round(width);
        const rh = Math.round(height);

        switch (action) {
            case ScreenshotAction.Action.Copy: {
                const savePath = saveDir === ""
                    ? `${screenshotPath}-crop.png`
                    : `${saveDir}/screenshot-${root.timestampForFilename()}.png`;
                if (saveDir !== "" && WindowsNative.fsUtils) WindowsNative.fsUtils.makePath(saveDir);
                if (WindowsNative.screenshot.cropToFile(screenshotPath, rx, ry, rw, rh, savePath)) {
                    WindowsNative.clipboard.copyImageFile(savePath);
                }
                if (saveDir === "") root.removeWindowsTemp(savePath);
                break;
            }
            case ScreenshotAction.Action.Edit: {
                const editPath = `${screenshotPath}-edit.png`;
                if (WindowsNative.screenshot.cropToFile(screenshotPath, rx, ry, rw, rh, editPath)) {
                    root.removeWindowsTemp(root._editPath);
                    root._editPath = editPath;
                    Quickshell.execDetached(["mspaint", editPath]);
                } else {
                    root.removeWindowsTemp(editPath);
                }
                break;
            }
            case ScreenshotAction.Action.Search: {
                const searchPath = `${screenshotPath}-search.png`;
                if (WindowsNative.screenshot.cropToFile(screenshotPath, rx, ry, rw, rh, searchPath)) {
                    if (root.imageSearchEngineBaseUrl.includes("lens.google.com")) {
                        root.searchWithLens(searchPath, `${screenshotPath}-lens.html`);
                        break;
                    }
                    const psCommand = `$resp = curl.exe -s -F "files[]=@${searchPath}" ${root.fileUploadApiEndpoint} | ConvertFrom-Json; `
                        + `Start-Process ("${root.imageSearchEngineBaseUrl}" + $resp.files[0].url); `
                        + `Remove-Item -Force '${searchPath}'`;
                    Quickshell.execDetached(["powershell", "-NoProfile", "-WindowStyle", "Hidden", "-Command", psCommand]);
                } else {
                    root.removeWindowsTemp(searchPath);
                }
                break;
            }
            case ScreenshotAction.Action.CharRecognition: {
                if (!WindowsNative.ocr) break;
                const cropPath = `${screenshotPath}-ocr.png`;
                if (WindowsNative.screenshot.cropToFile(screenshotPath, rx, ry, rw, rh, cropPath)) {
                    const requestId = WindowsNative.ocr.recognizeText(cropPath);
                    root._pendingOcr[requestId] = cropPath;
                } else {
                    root.removeWindowsTemp(cropPath);
                }
                break;
            }
            case ScreenshotAction.Action.Record:
                root.startWindowsRecording(rx + monitorOffsetX, ry + monitorOffsetY, rw, rh,
                    Config.options.screenRecord.systemAudio, Config.options.screenRecord.microphone);
                break;
            case ScreenshotAction.Action.RecordWithSound:
                root.startWindowsRecording(rx + monitorOffsetX, ry + monitorOffsetY, rw, rh,
                    true, Config.options.screenRecord.microphone);
                break;
            default:
                console.warn("[Region Selector] Unknown snip action, skipping snip.");
        }
    }

    readonly property QtObject windowsRecorder: (Platform.isWindows && WindowsNative.ready) ? WindowsNative.screenRecorder : null
    readonly property bool windowsNativeRecorder: root.windowsRecorder?.available ?? false
    readonly property bool windowsNativeRecording: root.windowsNativeRecorder && root.windowsRecorder.recording
    property bool _recordingMicrophone: false

    Connections {
        target: root.windowsNativeRecorder ? root.windowsRecorder : null
        function onStarted(path) {
            Notifications.sendDesktop(Translation.tr("Starting recording"), FileUtils.fileNameForPath(path));
        }
        function onFinished(path) {
            root.notifyRecordingStopped(path);
        }
        function onFailed(reason) {
            Notifications.sendDesktop(Translation.tr("Recording failed"), reason);
        }
        function onSoundUnavailable(reason) {
            Notifications.sendDesktop(root._recordingMicrophone
                ? Translation.tr("Recording without system audio")
                : Translation.tr("Recording without sound"), reason);
        }
        function onMicrophoneUnavailable(reason, blocked) {
            if (blocked) root.notifyMicrophoneBlocked();
            else Notifications.sendDesktop(Translation.tr("Recording without microphone"), reason);
        }
    }

    property int _microphoneNoticeId: -1
    function notifyMicrophoneBlocked() {
        root._microphoneNoticeId = Notifications.sendDesktop(Translation.tr("Microphone blocked"),
            Translation.tr("Windows' privacy settings are blocking the microphone, so this recording goes on without it. Turn on microphone access and \"Let desktop apps access your microphone\"."),
            ["-A", `privacy=${Translation.tr("Open privacy settings")}`]) ?? -1;
    }
    function openMicrophonePrivacySettings() {
        Qt.openUrlExternally("ms-settings:privacy-microphone");
    }

    function startWindowsRecording(x, y, width, height, sound, microphone = false) {
        const saveDir = Config.options.screenRecord.savePath;
        root._recordingMicrophone = microphone;
        if (root.windowsNativeRecorder) {
            root.windowsRecorder.start(Math.round(x), Math.round(y), Math.round(width), Math.round(height), sound, saveDir, microphone);
            return;
        }

        const evenW = width - (width % 2);
        const evenH = height - (height % 2);
        const args = [
            "powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", root.windowsRecordScript,
            "-X", String(Math.round(x)), "-Y", String(Math.round(y)),
            "-Width", String(evenW), "-Height", String(evenH),
            "-PidFile", Directories.recordingPidFile
        ];
        if (saveDir) args.push("-SaveDir", saveDir);
        if (sound) args.push("-Sound");
        if (microphone) args.push("-Mic");
        windowsRecordProc.command = args;
        windowsRecordProc.running = true;
        Notifications.sendDesktop(Translation.tr("Starting recording"), Translation.tr("Recording region…"));
    }

    function stopWindowsRecording() {
        if (root.windowsNativeRecording) {
            root.windowsRecorder.stop();
            return;
        }
        windowsRecordProc.command = ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
            root.windowsRecordScript, "-Stop", "-PidFile", Directories.recordingPidFile];
        windowsRecordProc.running = true;
    }

    function toggleWindowsScreenRecording(monitor, sound, microphone = false) {
        if (!monitor) return;
        if (root.windowsNativeRecorder) {
            if (root.windowsNativeRecording) root.windowsRecorder.stop();
            else root.startWindowsRecording(monitor.x, monitor.y, monitor.width, monitor.height, sound, microphone);
            return;
        }
        windowsScreenToggleProc.monitor = monitor;
        windowsScreenToggleProc.sound = sound;
        windowsScreenToggleProc.microphone = microphone;
        windowsScreenToggleProc.running = true;
    }

    Process {
        id: windowsScreenToggleProc
        property var monitor: null
        property bool sound: false
        property bool microphone: false
        command: root.windowsRecordingStatusCommand()
        onExited: (exitCode, exitStatus) => {
            const m = windowsScreenToggleProc.monitor;
            if (exitCode === 0) root.stopWindowsRecording();
            else if (exitCode === 2) root.startWindowsRecording(m.x, m.y, m.width, m.height, windowsScreenToggleProc.sound, windowsScreenToggleProc.microphone);
            else root.offerFfmpegInstall();
        }
    }

    property int _ffmpegNoticeId: -1
    property int _recordingNoticeId: -1
    property string _recordingNoticePath: ""
    function notifyRecordingStopped(path) {
        root._recordingNoticePath = path;
        root._recordingNoticeId = Notifications.sendDesktop(Translation.tr("Recording Stopped"), path,
            ["-A", `copyfile=${Translation.tr("Copy video")}`]) ?? -1;
    }
    function offerFfmpegInstall() {
        const reason = root.windowsRecorder?.unavailableReason ?? "";
        const body = (reason ? Translation.tr("Built-in recording is unavailable: %1.").arg(reason) + " " : "")
            + Translation.tr("Recording can use ffmpeg instead (the shell may need a restart to find it after installing).");
        root._ffmpegNoticeId = Notifications.sendDesktop(Translation.tr("Recording needs ffmpeg"), body,
            ["-A", `install=${Translation.tr("Install with winget")}`]) ?? -1;
    }
    Connections {
        target: Platform.isWindows ? Notifications : null
        function onDesktopActionInvoked(id, action) {
            if (id === root._recordingNoticeId && action === "copyfile") {
                WindowsNative.clipboard?.copyFile(root._recordingNoticePath);
                return;
            }
            if (id === root._microphoneNoticeId && action === "privacy") {
                root._microphoneNoticeId = -1;
                root.openMicrophonePrivacySettings();
                return;
            }
            if (id !== root._ffmpegNoticeId || action !== "install") return;
            root._ffmpegNoticeId = -1;
            Quickshell.execDetached(["powershell", "-NoProfile", "-Command",
                "Start-Process winget -ArgumentList 'install','--exact','--id','Gyan.FFmpeg'"]);
        }
    }

    readonly property string windowsRecordScript: FileUtils.trimFileProtocol(`${Directories.scriptPath}/videos/record.ps1`)

    Process {
        id: windowsRecordProc
        stdout: SplitParser {
            onRead: line => {
                if (line === "nosound") {
                    Notifications.sendDesktop(root._recordingMicrophone
                        ? Translation.tr("Recording without system audio")
                        : Translation.tr("Recording without sound"),
                        Translation.tr("No loopback device found. Enable \"Stereo Mix\" in Windows sound settings (Recording devices) or install a virtual audio cable."));
                } else if (line === "micblocked") {
                    root.notifyMicrophoneBlocked();
                } else if (line === "nomic") {
                    Notifications.sendDesktop(Translation.tr("Recording without microphone"), Translation.tr("No microphone found"));
                } else if (line.startsWith("saved ")) {
                    root.notifyRecordingStopped(line.slice(6));
                }
            }
        }
    }

    function windowsRecordingStatusCommand() {
        const pidFile = Directories.recordingPidFile;
        const script = `if (Test-Path '${pidFile}') { `
            + `$p = Get-Content '${pidFile}' -ErrorAction SilentlyContinue | Select-Object -First 1; `
            + `if ($p -and (Get-Process -Id $p -ErrorAction SilentlyContinue)) { exit 0 }; `
            + `Remove-Item -Force '${pidFile}' -ErrorAction SilentlyContinue }; `
            + `if (Get-Command ffmpeg -ErrorAction SilentlyContinue) { exit 2 } else { exit 1 }`;
        return ["powershell", "-NoProfile", "-Command", script];
    }

    function getCommand(x, y, width, height, screenshotPath, action, saveDir = "", systemAudio = false, microphone = false) {
        // Set command for action
        const rx = Math.round(x);
        const ry = Math.round(y);
        const rw = Math.round(width);
        const rh = Math.round(height);
        const cropBase = `magick ${StringUtils.shellSingleQuoteEscape(screenshotPath)} `
            + `-crop ${rw}x${rh}+${rx}+${ry} +repage`
        const cropToStdout = `${cropBase} -`
        const cropInPlace = `${cropBase} '${StringUtils.shellSingleQuoteEscape(screenshotPath)}'`
        const cleanup = `rm '${StringUtils.shellSingleQuoteEscape(screenshotPath)}'`
        const slurpRegion = `${rx},${ry} ${rw}x${rh}`
        const uploadAndGetUrl = (filePath) => {
            return `curl -sF files[]=@'${StringUtils.shellSingleQuoteEscape(filePath)}' ${root.fileUploadApiEndpoint} | jq -r '.files[0].url'`
        }
        const audioFlags = (systemAudio ? " --sound" : "") + (microphone ? " --mic" : "")
        const annotationCommand = `${Config.options.regionSelector.annotation.useSatty ? "satty" : "swappy"} -f -`;
        switch (action) {
            case ScreenshotAction.Action.Copy:
                if (saveDir === "") {
                    // not saving the screenshot, just copy to clipboard
                    return ["bash", "-c", `${cropToStdout} | wl-copy && ${cleanup}`]
                    break;
                }
                return [
                    "bash", "-c",
                    `mkdir -p '${StringUtils.shellSingleQuoteEscape(saveDir)}' && \
                    saveFileName="screenshot-$(date '+%Y-%m-%d_%H.%M.%S').png" && \
                    savePath="${saveDir}/$saveFileName" && \
                    ${cropToStdout} | tee >(wl-copy) > "$savePath" && \
                    ${cleanup}`
                ]

                break;
            case ScreenshotAction.Action.Edit:
                return ["bash", "-c", `${cropToStdout} | ${annotationCommand} && ${cleanup}`]
                break;
            case ScreenshotAction.Action.Search:
                return ["bash", "-c", `${cropInPlace} && xdg-open "${root.imageSearchEngineBaseUrl}$(${uploadAndGetUrl(screenshotPath)})" && ${cleanup}`]
                break;
            case ScreenshotAction.Action.CharRecognition:
                return ["bash", "-c", `${cropInPlace} && tesseract '${StringUtils.shellSingleQuoteEscape(screenshotPath)}' stdout -l $(tesseract --list-langs | awk 'NR>1{print $1}' | tr '\\n' '+' | sed 's/\\+$/\\n/') | wl-copy && ${cleanup}`]
                break;
            case ScreenshotAction.Action.Record:
                return ["bash", "-c", `${Directories.recordScriptPath} --region '${slurpRegion}'${audioFlags}`]
                break;
            case ScreenshotAction.Action.RecordWithSound:
                return ["bash", "-c", `${Directories.recordScriptPath} --region '${slurpRegion}' --sound${microphone ? " --mic" : ""}`]
                break;
            default:
                console.warn("[Region Selector] Unknown snip action, skipping snip.");
                return;
        }
    }
}
