import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets as W
import qs.modules.common.functions
import qs.modules.settingsPc.widgets

ContentPage {
    id: page

    function setAvatar(url) {
        const cleanPath = decodeURIComponent(FileUtils.trimFileProtocol(url));
        const ext = cleanPath.split(".").pop().toLowerCase();
        if (["png", "jpg", "jpeg", "webp", "bmp"].indexOf(ext) === -1)
            return;
        Config.options.profile.avatarPicture = cleanPath;
        Config.options.profile.avatarPath = cleanPath.substring(0, cleanPath.lastIndexOf("/"));
    }

    FileDialog {
        id: avatarFileDialog
        title: Translation.tr("Choose an image")
        nameFilters: [Translation.tr("Images (*.png *.jpg *.jpeg *.webp)"), Translation.tr("All files (*)")]
        onAccepted: page.setAvatar(selectedFile.toString())
    }
    forceWidth: true

    property string descriptionMode: Config.options.profile.descriptionText === "::uptime::" ? "uptime" : "distro"
    property bool avatarDropHover: false
    property bool importDropHover: false

    function presetMenuActions(name, scope, hasOrigin) {
        const actions = [];
        if (scope === "mine") {
            actions.push({ id: "rename", icon: "edit", label: Translation.tr("Rename") });
            if (!hasOrigin) {
                actions.push({ id: "export", icon: "ios_share", label: Translation.tr("Export ZIP"), onTrigger: () => Presets.exportZip(name) });
                if (Presets.isPublished(name))
                    actions.push({ id: "unshare", icon: "cloud_off", label: Translation.tr("Remove from gallery"), confirm: true, onTrigger: () => Presets.unpublish(name) });
                else
                    actions.push({ id: "upload", icon: "cloud_upload", label: Translation.tr("Upload"), onTrigger: () => Presets.publish(name) });
            }
        } else if (scope === "downloaded" || scope === "imported") {
            actions.push({ id: "install", icon: "download_done", label: Translation.tr("Install"), onTrigger: () => Presets.install(name, scope) });
        }
        return actions;
    }

    Component.onCompleted: {
        if (Config.options.profile.onlinePresets)
            PresetsOnline.ensureFresh();
    }

    FileView {
        id: importReadFile
        property string suggestedName: ""
        printErrors: false
        onLoaded: {
            Presets.importJsonText(importReadFile.text(), importReadFile.suggestedName);
        }
    }

    FileDialog {
        id: zipImportDialog
        title: Translation.tr("Choose a preset ZIP")
        nameFilters: [Translation.tr("Preset ZIP (*.zip)"), Translation.tr("All files (*)")]
        onAccepted: Presets.importZip(FileUtils.trimFileProtocol(selectedFile.toString()))
    }

    FileDialog {
        id: previewPickDialog
        property string pendingName: ""
        title: Translation.tr("Choose the preview image (a screenshot of your desktop)")
        nameFilters: [Translation.tr("Images (*.png *.jpg *.jpeg *.webp)"), Translation.tr("All files (*)")]
        onAccepted: Presets.publishWithPreview(previewPickDialog.pendingName, FileUtils.trimFileProtocol(selectedFile.toString()))
    }

    Connections {
        target: Presets
        function onPickPreviewRequested(name) {
            previewPickDialog.pendingName = name;
            previewPickDialog.open();
        }
    }

    Loader {
        parent: page
        anchors.fill: parent
        z: 10
        active: Presets.uploadGuideOpen
        sourceComponent: W.PresetUploadGuide {
            presetName: Presets.uploadGuideName
            onProceed: Presets.confirmUploadGuide()
            onCancel: Presets.cancelUploadGuide()
        }
    }

    W.PresetGithubSignInDialog {
        visible: Presets.deviceFlowOpen
    }

    ColumnLayout {
        id: mainLayout
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 20

        ContentSection {
            icon: "person"
            shape: W.MaterialShape.Shape.Circle
            title: Translation.tr("Avatar")

            RowLayout {
                Layout.fillWidth: true
                spacing: 16

                Rectangle {
                    id: avatarDropTarget
                    implicitWidth: 72
                    implicitHeight: 72
                    radius: width / 2
                    color: page.avatarDropHover ? Appearance.colors.colPrimaryContainerHover : "transparent"
                    border.width: page.avatarDropHover ? 2 : 0
                    border.color: Appearance.colors.colPrimary

                    UserAvatar {
                        anchors.fill: parent
                        anchors.margins: 4
                    }

                    W.MaterialSymbol {
                        anchors.centerIn: parent
                        visible: page.avatarDropHover
                        text: "download"
                        iconSize: 24
                        color: Appearance.colors.colPrimary
                    }

                    DropArea {
                        anchors.fill: parent
                        keys: ["text/uri-list"]
                        onEntered: drag => {
                            drag.accept(Qt.CopyAction);
                            page.avatarDropHover = true;
                        }
                        onExited: page.avatarDropHover = false
                        onDropped: drop => {
                            page.avatarDropHover = false;
                            if (!drop.hasUrls || drop.urls.length === 0)
                                return;
                            page.setAvatar(drop.urls[0].toString());
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    W.StyledText {
                        text: Translation.tr("Drag an image here to use it as your avatar")
                        color: Appearance.colors.colOnLayer0
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }

                    W.RippleButtonWithIcon {
                        Layout.alignment: Qt.AlignLeft
                        materialIcon: "image"
                        mainText: Translation.tr("Choose an image")
                        onClicked: avatarFileDialog.open()
                    }

                    W.RippleButtonWithIcon {
                        visible: Config.options.profile.avatarPicture !== ""
                        Layout.alignment: Qt.AlignLeft
                        materialIcon: "restart_alt"
                        mainText: Translation.tr("Use Windows account picture")
                        colBackground: Appearance.colors.colSecondaryContainer
                        colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                        colRipple: Appearance.colors.colSecondaryContainerActive
                        onClicked: {
                            Config.options.profile.avatarPicture = "";
                            Config.options.profile.avatarPath = "";
                        }
                    }
                }
            }

            ContentSubsection {
                title: Translation.tr("Identity")

                GroupedList {
                    ConfigTextArea {
                        id: displayNameField
                        Layout.fillWidth: true
                        buttonIcon: "badge"
                        text: Translation.tr("Display name")
                        placeholderText: SystemInfo.username
                        value: Config.options.profile.displayName

                        Timer {
                            id: displayNameDebounceTimer
                            interval: 800
                            onTriggered: Config.options.profile.displayName = displayNameField.value
                        }
                        onValueChanged: displayNameDebounceTimer.restart()
                    }

                    ConfigSwitch {
                        buttonIcon: "visibility_off"
                        text: Translation.tr("Hide computer name")
                        checked: Config.options.profile.hideHostname
                        onCheckedChanged: {
                            Config.options.profile.hideHostname = checked;
                        }
                        W.StyledToolTip {
                            text: Translation.tr("Keeps the computer name out of the sidebar and the cheatsheet, for screenshots and recordings")
                        }
                    }

                    ConfigSelectionArray {
                        text: Translation.tr("Description text")
                        icon: "subtitles"
                        currentValue: page.descriptionMode
                        onSelected: newValue => {
                            page.descriptionMode = newValue;
                            Config.options.profile.descriptionText = newValue === "uptime" ? "::uptime::" : "::distro::";
                        }
                        options: [
                            { displayName: Translation.tr("Distro"), icon: "deployed_code", value: "distro" },
                            { displayName: Translation.tr("Uptime"), icon: "timelapse", value: "uptime" }
                        ]
                    }
                }
            }
        }

        ContentSection {
            icon: "wall_art"
            shape: W.MaterialShape.Shape.Pentagon
            title: Translation.tr("Presets")

            GroupedList {
                ConfigTextArea {
                    id: presetNameField
                    Layout.fillWidth: true
                    fieldWidth: 300
                    buttonIcon: "newsmode"
                    text: Translation.tr("Save as")
                    placeholderText: Translation.tr("Name, description (optional)")

                    confirmButtonVisible: presetNameField.value.trim() !== ""
                    confirmButtonIcon: "save"
                    onConfirmClicked: {
                        Presets.save(presetNameField.value);
                        presetNameField.value = "";
                    }
                }

                ConfigSwitch {
                    buttonIcon: "cloud_download"
                    text: Translation.tr("Show online presets")
                    checked: Config.options.profile.onlinePresets
                    onCheckedChanged: {
                        Config.options.profile.onlinePresets = checked;
                        if (checked)
                            PresetsOnline.refresh();
                    }
                }

                W.RippleButtonWithIcon {
                    Layout.fillWidth: true
                    materialIcon: "folder_open"
                    mainText: Translation.tr("Open presets folder")
                    colBackground: Appearance.colors.colSecondaryContainer
                    colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                    colRipple: Appearance.colors.colSecondaryContainerActive
                    onClicked: Presets.openPresetsFolder()
                }

                W.RippleButtonWithIcon {
                    Layout.fillWidth: true
                    materialIcon: "folder_zip"
                    mainText: Translation.tr("Import ZIP")
                    colBackground: Appearance.colors.colSecondaryContainer
                    colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                    colRipple: Appearance.colors.colSecondaryContainerActive
                    onClicked: zipImportDialog.open()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                spacing: 6
                visible: Presets.githubBusy || Presets.githubError !== ""

                W.MaterialSymbol {
                    text: Presets.githubError !== "" ? "error" : "cloud_sync"
                    iconSize: Appearance.font.pixelSize.small
                    color: Presets.githubError !== "" ? Appearance.colors.colError : Appearance.colors.colSubtext
                }
                W.StyledText {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: Presets.githubError !== "" ? Presets.githubError : Translation.tr("Talking to GitHub…")
                    color: Presets.githubError !== "" ? Appearance.colors.colError : Appearance.colors.colSubtext
                    font.pixelSize: Appearance.font.pixelSize.smaller
                }
            }

            Rectangle {
                id: importDropTarget
                Layout.fillWidth: true
                Layout.topMargin: 6
                implicitHeight: 52
                radius: Appearance.rounding.normal
                color: page.importDropHover ? Appearance.colors.colPrimaryContainerHover : Appearance.colors.colLayer1
                border.width: page.importDropHover ? 2 : 0
                border.color: Appearance.colors.colPrimary

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 8
                    W.MaterialSymbol {
                        text: "upload_file"
                        iconSize: Appearance.font.pixelSize.larger
                        color: Appearance.colors.colOnLayer1
                    }
                    W.StyledText {
                        text: Translation.tr("Drop a preset .json file here to import it")
                        color: Appearance.colors.colOnLayer1
                    }
                }

                DropArea {
                    anchors.fill: parent
                    keys: ["text/uri-list"]
                    onEntered: drag => {
                        drag.accept(Qt.CopyAction);
                        page.importDropHover = true;
                    }
                    onExited: page.importDropHover = false
                    onDropped: drop => {
                        page.importDropHover = false;
                        if (!drop.hasUrls || drop.urls.length === 0)
                            return;
                        const cleanPath = FileUtils.trimFileProtocol(drop.urls[0]);
                        if (!cleanPath.toLowerCase().endsWith(".json"))
                            return;
                        const base = cleanPath.split("/").pop().replace(/\.json$/i, "");
                        importReadFile.suggestedName = base;
                        importReadFile.path = cleanPath;
                        importReadFile.reload();
                    }
                }
            }

            W.StyledText {
                Layout.fillWidth: true
                Layout.topMargin: 10
                visible: Presets.lastSkippedKeys.length > 0
                wrapMode: Text.Wrap
                text: Translation.tr("Kept your current value for: %1").arg(Presets.lastSkippedKeys.join(", "))
                color: Appearance.colors.colSubtext
                font.pixelSize: Appearance.font.pixelSize.smaller
            }

            W.StyledText {
                Layout.fillWidth: true
                Layout.topMargin: 20
                visible: Presets.folderModel.count === 0
                horizontalAlignment: Text.AlignHCenter
                text: Translation.tr("No presets yet")
                color: Appearance.colors.colSubtext
                font.pixelSize: Appearance.font.pixelSize.normal
            }

            Flow {
                Layout.topMargin: 10
                Layout.fillWidth: true
                width: parent.width
                spacing: 12
                visible: Presets.folderModel.count > 0

                Repeater {
                    model: Presets.folderModel
                    delegate: W.PresetsCard {
                        id: presetDelegate
                        required property string fileName
                        required property string filePath

                        property string presetName: fileName.replace(".json", "")
                        property string presetWallpaper: ""
                        property string presetDescription: ""
                        property string presetOrigin: ""

                        FileView {
                            path: presetDelegate.filePath
                            printErrors: false
                            watchChanges: true
                            onFileChanged: reload()
                            onLoaded: {
                                try {
                                    const data = JSON.parse(text());
                                    presetDelegate.presetWallpaper = Presets.previewImage(data);
                                    presetDelegate.presetDescription = data?._presetMeta?.description ?? "";
                                    presetDelegate.presetOrigin = data?._presetMeta?.origin ?? "";
                                } catch (e) {}
                            }
                        }

                        imageSource: presetDelegate.presetWallpaper
                        title: presetDelegate.presetName
                        description: presetDelegate.presetDescription !== "" ? presetDelegate.presetDescription : Translation.tr("Saved preset")
                        menuActions: page.presetMenuActions(presetDelegate.presetName, "mine", presetDelegate.presetOrigin !== "")
                        onApply: () => Presets.apply(presetDelegate.presetName)
                        onRemove: () => Presets.remove(presetDelegate.presetName)
                        onOverwrite: () => Presets.overwrite(presetDelegate.presetName, { description: presetDelegate.presetDescription, origin: presetDelegate.presetOrigin })
                        onRename: newName => Presets.rename(presetDelegate.presetName, newName)
                    }
                }
            }

            ContentSubsection {
                title: Translation.tr("Downloaded")
                visible: Presets.onlineFolderModel.count > 0

                Flow {
                    Layout.fillWidth: true
                    width: parent.width
                    spacing: 12

                    Repeater {
                        model: Presets.onlineFolderModel
                        delegate: W.PresetsCard {
                            id: onlineDelegate
                            required property string fileName
                            required property string filePath

                            property string presetName: fileName.replace(".json", "")
                            property string presetWallpaper: ""
                            property string presetDescription: ""

                            FileView {
                                path: onlineDelegate.filePath
                                printErrors: false
                                onLoaded: {
                                    try {
                                        const data = JSON.parse(text());
                                        onlineDelegate.presetWallpaper = Presets.previewImage(data);
                                        onlineDelegate.presetDescription = data?._presetMeta?.description ?? "";
                                    } catch (e) {}
                                }
                            }

                            imageSource: onlineDelegate.presetWallpaper
                            title: PresetsOnline.displayName(onlineDelegate.presetName).replace(/_/g, " ")
                            description: onlineDelegate.presetDescription !== "" ? onlineDelegate.presetDescription : Translation.tr("Downloaded preset")
                            menuActions: page.presetMenuActions(onlineDelegate.presetName, "downloaded", false)
                            onApply: () => Presets.applyOnline(onlineDelegate.presetName)
                            onRemove: () => Presets.removeOnline(onlineDelegate.presetName)
                        }
                    }
                }
            }

            ContentSubsection {
                title: Translation.tr("Imported")
                visible: Presets.importedFolderModel.count > 0

                Flow {
                    Layout.fillWidth: true
                    width: parent.width
                    spacing: 12

                    Repeater {
                        model: Presets.importedFolderModel
                        delegate: W.PresetsCard {
                            id: importedDelegate
                            required property string fileName
                            required property string filePath

                            property string presetName: fileName.replace(".json", "")
                            property string presetWallpaper: ""
                            property string presetDescription: ""

                            FileView {
                                path: importedDelegate.filePath
                                printErrors: false
                                onLoaded: {
                                    try {
                                        const data = JSON.parse(text());
                                        importedDelegate.presetWallpaper = Presets.previewImage(data);
                                        importedDelegate.presetDescription = data?._presetMeta?.description ?? "";
                                    } catch (e) {}
                                }
                            }

                            imageSource: importedDelegate.presetWallpaper
                            title: importedDelegate.presetName
                            description: importedDelegate.presetDescription !== "" ? importedDelegate.presetDescription : Translation.tr("Imported preset")
                            menuActions: page.presetMenuActions(importedDelegate.presetName, "imported", false)
                            onApply: () => Presets.applyImported(importedDelegate.presetName)
                            onRemove: () => Presets.removeImported(importedDelegate.presetName)
                        }
                    }
                }
            }
        }

        ContentSection {
            icon: "link"
            shape: W.MaterialShape.Shape.Bun
            title: Translation.tr("Browse Online")
            visible: Config.options.profile.onlinePresets

            GroupedList {
                W.RippleButtonWithIcon {
                    Layout.fillWidth: true
                    materialIcon: "refresh"
                    mainText: PresetsOnline.loading ? Translation.tr("Loading…") : Translation.tr("Refresh")
                    enabled: !PresetsOnline.loading
                    colBackground: Appearance.colors.colSecondaryContainer
                    colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                    colRipple: Appearance.colors.colSecondaryContainerActive
                    onClicked: PresetsOnline.refresh()
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 6
                    W.MaterialSymbol {
                        text: PresetsOnline.error !== "" ? "error" : "wallpaper"
                        iconSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colSubtext
                    }
                    W.StyledText {
                        text: PresetsOnline.error !== "" ? PresetsOnline.error : Translation.tr("%1 presets available").arg(PresetsOnline.pending.length)
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.smaller
                    }
                }
            }

            Flow {
                Layout.topMargin: 10
                Layout.fillWidth: true
                width: parent.width
                spacing: 12
                visible: PresetsOnline.pending.length > 0

                Repeater {
                    model: PresetsOnline.pending
                    delegate: Rectangle {
                        id: onlineCard
                        required property var modelData
                        implicitWidth: 260
                        implicitHeight: 190
                        radius: Appearance.rounding.normal
                        color: Appearance.colors.colLayer1

                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 0

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 120
                                color: Appearance.colors.colLayer2
                                clip: true

                                W.StyledImage {
                                    anchors.fill: parent
                                    fillMode: Image.PreserveAspectCrop
                                    source: PresetsOnline.thumbFor(onlineCard.modelData) || onlineCard.modelData.screenshot
                                    cache: true
                                    sourceSize.width: 400
                                    sourceSize.height: 220
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.margins: 10
                                spacing: 8

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    W.StyledText {
                                        Layout.fillWidth: true
                                        text: onlineCard.modelData.title
                                        elide: Text.ElideRight
                                        color: Appearance.colors.colOnLayer1
                                    }
                                    W.PresetAuthorChip {
                                        author: onlineCard.modelData.author ?? ""
                                        textColor: Appearance.colors.colSubtext
                                    }
                                }

                                W.RippleButton {
                                    implicitWidth: 32
                                    implicitHeight: 32
                                    buttonRadius: Appearance.rounding.full
                                    colBackground: Appearance.colors.colPrimary
                                    colBackgroundHover: Appearance.colors.colPrimaryHover
                                    colRipple: Appearance.colors.colPrimaryActive
                                    enabled: PresetsOnline.downloadingName === ""
                                    onClicked: PresetsOnline.download(onlineCard.modelData)

                                    contentItem: W.MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: PresetsOnline.downloadingName === onlineCard.modelData.name ? "hourglass_top" : "download"
                                        iconSize: Appearance.font.pixelSize.normal
                                        color: Appearance.colors.colOnPrimary
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
