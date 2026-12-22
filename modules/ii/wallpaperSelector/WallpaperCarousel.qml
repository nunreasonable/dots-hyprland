import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Qt5Compat.GraphicalEffects
import Quickshell

FocusScope {
    id: root
    property bool shown: true
    property bool fan: false
    property bool useDarkMode: Appearance.m3colors.darkmode
    property bool spicyRevealed: false
    property string colorFilter: ""
    property int current: -1
    property var entries: []

    readonly property int count: root.entries.length
    readonly property var currentEntry: root.current >= 0 && root.current < root.count ? root.entries[root.current] : null
    readonly property real cardHeight: Math.max(120, stripArea.height)
    readonly property real narrowWidth: Math.round(root.cardHeight * 0.3)
    readonly property real focusWidth: Math.round(Math.min(root.cardHeight * 16 / 9, root.width * 0.5))
    readonly property real dpr: (QsWindow.window as QsWindow)?.devicePixelRatio ?? 1
    readonly property string stripThumbnailSize: Images.thumbnailSizeNameForDimensions(root.focusWidth, root.cardHeight)
    readonly property string currentTargetPath: Wallpapers.desktopWallpaperFor(Wallpapers.selectorDesktopId) || Config.options.background.wallpaperPath
    readonly property bool inSpicyDir: Wallpapers.isInSpicyFolder(Wallpapers.effectiveDirectory)
    readonly property bool spicyBlurActive: root.inSpicyDir && !root.spicyRevealed
    onInSpicyDirChanged: if (!root.inSpicyDir) root.spicyRevealed = false

    function rebuild() {
        const model = Wallpapers.folderModel;
        const keep = root.currentEntry?.filePath ?? "";
        const out = [];
        for (let i = 0; i < model.count; i++) {
            const entry = {
                filePath: model.get(i, "filePath"),
                fileName: model.get(i, "fileName"),
                fileIsDir: model.get(i, "fileIsDir"),
                fileUrl: model.get(i, "fileUrl")
            };
            if (root.colorFilter === "" || entry.fileIsDir || WallpaperColors.buckets[entry.filePath] === root.colorFilter)
                out.push(entry);
        }
        root.entries = out;
        const kept = keep === "" ? -1 : out.findIndex(entry => entry.filePath === keep);
        if (kept >= 0) root.current = kept;
        else root.selectCurrentWallpaper();
    }

    function scanColors() {
        if (root.colorFilter === "") return;
        const model = Wallpapers.folderModel;
        const paths = [];
        for (let i = 0; i < model.count; i++) {
            if (!model.get(i, "fileIsDir")) paths.push(model.get(i, "filePath"));
        }
        Wallpapers.generateThumbnail("large");
        WallpaperColors.scan(paths, "large");
    }

    function setColorFilter(name) {
        root.colorFilter = root.colorFilter === name ? "" : name;
        root.scanColors();
        root.rebuild();
    }

    function moveSelection(delta) {
        if (root.spicyBlurActive || root.count === 0) return;
        root.current = Math.max(0, Math.min(root.count - 1, root.current + delta));
    }

    function activate(index) {
        if (root.spicyBlurActive || index < 0 || index >= root.count) return;
        const entry = root.entries[index];
        previewTimer.stop();
        if (!entry.fileIsDir && GlobalStates.wallpaperSelectorTarget === "lockWall") {
            Wallpapers.setLockWallpaper(entry.filePath);
            GlobalStates.wallpaperSelectorOpen = false;
            return;
        }
        Wallpapers.select(entry.filePath, entry.fileIsDir, root.useDarkMode);
        if (!entry.fileIsDir) Wallpapers.stopPreview();
    }

    function pick(index) {
        root.forceActiveFocus();
        if (index === root.current) root.activate(index);
        else root.current = index;
    }

    function selectCurrentWallpaper() {
        const found = root.entries.findIndex(entry => entry.filePath === root.currentTargetPath);
        root.current = found >= 0 ? found : (root.count > 0 ? 0 : -1);
    }

    onCurrentChanged: {
        if (strip.currentIndex !== root.current) strip.currentIndex = root.current;
        if (Config.options.background.enableWallpaperPreview && GlobalStates.wallpaperSelectorTarget !== "lockWall"
            && !root.spicyBlurActive && Wallpapers.selectorDesktopId === Wallpapers.currentDesktopId)
            previewTimer.restart();
    }

    Timer {
        id: previewTimer
        interval: 300
        onTriggered: {
            const entry = root.currentEntry;
            if (!GlobalStates.wallpaperSelectorOpen || root.spicyBlurActive || !entry || entry.fileIsDir) return;
            Wallpapers.startPreview(entry.filePath);
        }
    }

    Timer {
        id: rebuildTimer
        interval: 60
        onTriggered: root.rebuild()
    }

    Connections {
        target: Wallpapers
        function onDirectoryChanged() {
            Wallpapers.stopPreview();
            root.current = -1;
            if (root.shown && !root.fan) Wallpapers.generateThumbnail(root.stripThumbnailSize);
        }
        function onChanged() {
            if (Config.options.wallpaperSelector.closeAfterSelection)
                GlobalStates.wallpaperSelectorOpen = false;
        }
    }

    Connections {
        target: Wallpapers.folderModel
        function onCountChanged() {
            rebuildTimer.interval = 60;
            rebuildTimer.restart();
            root.scanColors();
        }
    }

    Connections {
        target: WallpaperColors
        function onRevisionChanged() {
            if (root.colorFilter === "") return;
            rebuildTimer.interval = 400;
            if (!rebuildTimer.running) rebuildTimer.start();
        }
    }

    Connections {
        target: GlobalStates
        function onWallpaperSelectorOpenChanged() {
            if (GlobalStates.wallpaperSelectorOpen) {
                root.rebuild();
                root.selectCurrentWallpaper();
                root.forceActiveFocus();
                if (!root.fan) Wallpapers.generateThumbnail(root.stripThumbnailSize);
                root.scanColors();
            } else {
                root.spicyRevealed = false;
                previewTimer.stop();
                Wallpapers.stopPreview();
                WallpaperColors.stop();
                GlobalStates.wallpaperSelectorTarget = "wallpaper";
            }
        }
    }

    Component.onCompleted: {
        if (!root.fan) Wallpapers.generateThumbnail(root.stripThumbnailSize);
        root.rebuild();
        root.forceActiveFocus();
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            GlobalStates.wallpaperSelectorOpen = false;
        } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Up) {
            Wallpapers.navigateUp();
        } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Left) {
            Wallpapers.navigateBack();
        } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Right) {
            Wallpapers.navigateForward();
        } else if (event.key === Qt.Key_Backspace) {
            Wallpapers.navigateUp();
        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
            root.moveSelection(-1);
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) {
            root.moveSelection(1);
        } else if (event.key === Qt.Key_PageUp) {
            root.moveSelection(-5);
        } else if (event.key === Qt.Key_PageDown) {
            root.moveSelection(5);
        } else if (event.key === Qt.Key_Home) {
            root.moveSelection(-root.count);
        } else if (event.key === Qt.Key_End) {
            root.moveSelection(root.count);
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.activate(root.current);
        } else {
            return;
        }
        event.accepted = true;
    }

    ScriptModel {
        id: entryModel
        values: root.entries
        objectProp: "filePath"
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const delta = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y) ? event.angleDelta.x : event.angleDelta.y;
            if (delta !== 0) root.moveSelection(delta > 0 ? -1 : 1);
        }
    }

    MouseArea {
        anchors.fill: parent
        visible: root.fan
        onClicked: GlobalStates.wallpaperSelectorOpen = false
    }

    Item {
        id: fanArea
        anchors.fill: parent
        visible: root.fan && !root.spicyBlurActive

        readonly property real pivotX: fanArea.width - 96
        readonly property real pivotY: fanArea.height / 2
        readonly property real radius: Math.hypot(fanArea.pivotX, fanArea.pivotY) + 24
        readonly property real centerSpan: 34
        readonly property real sideSpan: 6.5
        readonly property int side: 9

        Repeater {
            model: root.fan ? entryModel : null

            delegate: Item {
                id: wedge
                required property var modelData
                required property int index
                readonly property int offset: wedge.index - root.current
                readonly property bool near: Math.abs(wedge.offset) <= fanArea.side
                readonly property bool isCurrent: wedge.offset === 0
                readonly property bool isVideo: Platform.isWindows && Wallpapers.isVideoPath(wedge.modelData.fileName)
                readonly property bool isImage: Images.isValidImageByName(wedge.modelData.fileName) || wedge.isVideo
                property real span: wedge.isCurrent ? fanArea.centerSpan : fanArea.sideSpan
                readonly property real halfHeight: fanArea.radius * Math.tan(wedge.span / 2 * Math.PI / 180)

                x: fanArea.pivotX
                y: fanArea.pivotY
                z: 100 - Math.abs(wedge.offset)
                visible: wedge.opacity > 0
                opacity: wedge.near ? 1 : 0
                rotation: wedge.isCurrent ? 0 : -Math.sign(wedge.offset) * (fanArea.centerSpan / 2 + (Math.abs(wedge.offset) - 0.5) * fanArea.sideSpan)

                Behavior on rotation {
                    NumberAnimation {
                        duration: 280
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on span {
                    NumberAnimation {
                        duration: 280
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on opacity {
                    NumberAnimation { duration: 200 }
                }

                Loader {
                    active: wedge.near || wedge.opacity > 0
                    x: -fanArea.radius
                    y: -wedge.halfHeight
                    width: fanArea.radius
                    height: wedge.halfHeight * 2

                    sourceComponent: Item {
                        id: slice

                        Item {
                            id: sliceContent
                            anchors.fill: parent
                            visible: false

                            Rectangle {
                                anchors.fill: parent
                                color: Appearance.colors.colLayer1
                            }

                            ThumbnailImage {
                                anchors.fill: parent
                                visible: wedge.isImage
                                generateThumbnail: Platform.isWindows
                                sourcePath: wedge.isImage ? wedge.modelData.filePath : ""
                                thumbnailSizeName: "xx-large"
                                sourceSize: Qt.size(fanArea.radius * root.dpr, fanArea.radius * root.dpr)
                                cache: false
                                fillMode: Image.PreserveAspectCrop
                            }

                            MaterialSymbol {
                                visible: !wedge.isImage
                                anchors.verticalCenter: parent.verticalCenter
                                x: parent.width * 0.55
                                text: wedge.modelData.fileIsDir ? "folder" : "draft"
                                iconSize: 48
                                color: Appearance.colors.colOnLayer1
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: "black"
                                opacity: wedge.isCurrent ? 0 : 0.35
                                Behavior on opacity {
                                    NumberAnimation { duration: 200 }
                                }
                            }
                        }

                        Shape {
                            id: sliceMask
                            anchors.fill: parent
                            visible: false
                            containsMode: Shape.FillContains

                            ShapePath {
                                fillColor: "white"
                                strokeWidth: -1
                                startX: sliceMask.width
                                startY: sliceMask.height / 2
                                PathLine { x: 0; y: 0 }
                                PathLine { x: 0; y: sliceMask.height }
                                PathLine { x: sliceMask.width; y: sliceMask.height / 2 }
                            }
                        }

                        OpacityMask {
                            anchors.fill: parent
                            source: sliceContent
                            maskSource: sliceMask
                        }

                        Shape {
                            id: sliceEdge
                            anchors.fill: parent

                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: wedge.isCurrent ? Appearance.colors.colPrimary : Qt.rgba(1, 1, 1, 0.35)
                                strokeWidth: wedge.isCurrent ? 2 : 1
                                startX: 0
                                startY: 0
                                PathLine { x: sliceEdge.width; y: sliceEdge.height / 2 }
                                PathLine { x: 0; y: sliceEdge.height }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            containmentMask: sliceMask
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.pick(wedge.index)
                        }
                    }
                }
            }
        }

        Rectangle {
            x: fanArea.pivotX - width / 2
            y: fanArea.pivotY - height / 2
            z: 200
            width: 112
            height: 112
            radius: 56
            color: Appearance.colors.colLayer0
            border.width: 2
            border.color: Appearance.colors.colPrimary

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 0

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    font.family: Appearance.font.family.monospace
                    font.pixelSize: Appearance.font.pixelSize.huge
                    color: Appearance.colors.colOnLayer0
                    text: root.count > 0 ? String(root.current + 1).padStart(2, "0") : "00"
                }
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    font.family: Appearance.font.family.monospace
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                    text: `/ ${root.count}`
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: root.fan ? 16 : 0
        spacing: 12

        Rectangle {
            id: header
            Layout.alignment: Qt.AlignHCenter
            z: 300
            implicitWidth: headerRow.implicitWidth + 16
            implicitHeight: headerRow.implicitHeight + 10
            radius: Appearance.rounding.full
            color: Appearance.colors.colLayer0
            border.width: 1
            border.color: Appearance.colors.colLayer0Border

            RowLayout {
                id: headerRow
                anchors.centerIn: parent
                spacing: 4

                RippleButton {
                    implicitWidth: 32
                    implicitHeight: 32
                    buttonRadius: Appearance.rounding.full
                    onClicked: Wallpapers.navigateUp()
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        horizontalAlignment: Text.AlignHCenter
                        text: "arrow_upward"
                        iconSize: Appearance.font.pixelSize.larger
                        color: Appearance.colors.colOnLayer0
                    }
                    StyledToolTip {
                        text: Translation.tr("Parent folder (Backspace)")
                    }
                }

                StyledText {
                    Layout.maximumWidth: 320
                    Layout.leftMargin: 4
                    elide: Text.ElideMiddle
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnLayer0
                    text: root.fan && root.currentEntry ? root.currentEntry.fileName
                        : (FileUtils.fileNameForPath(FileUtils.trimFileProtocol(Wallpapers.effectiveDirectory).replace(/\/+$/, "")) || "/")
                }

                StyledText {
                    visible: !root.fan
                    Layout.leftMargin: 6
                    font.family: Appearance.font.family.monospace
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colSubtext
                    text: root.count > 0 ? `${root.current + 1} / ${root.count}` : "0"
                }

                Rectangle {
                    Layout.leftMargin: 6
                    Layout.rightMargin: 2
                    implicitWidth: 1
                    implicitHeight: 18
                    color: Appearance.colors.colLayer0Border
                }

                Repeater {
                    model: WallpaperColors.groups

                    delegate: MouseArea {
                        id: chip
                        required property var modelData
                        readonly property bool selected: root.colorFilter === chip.modelData.name
                        implicitWidth: 18
                        implicitHeight: 18
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.setColorFilter(chip.modelData.name)

                        Rectangle {
                            anchors.centerIn: parent
                            width: chip.selected ? 18 : (chip.containsMouse ? 15 : 12)
                            height: width
                            radius: width / 2
                            color: chip.modelData.color
                            border.width: chip.selected ? 2 : 0
                            border.color: Appearance.colors.colOnLayer0
                            Behavior on width {
                                NumberAnimation { duration: 120 }
                            }
                        }
                    }
                }

                StyledText {
                    visible: root.colorFilter !== "" && WallpaperColors.pending > 0
                    Layout.leftMargin: 4
                    font.family: Appearance.font.family.monospace
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                    text: `${WallpaperColors.pending}…`
                }

                RippleButton {
                    Layout.leftMargin: 4
                    implicitWidth: 32
                    implicitHeight: 32
                    buttonRadius: Appearance.rounding.full
                    onClicked: Wallpapers.randomFromCurrentFolder(root.useDarkMode)
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        horizontalAlignment: Text.AlignHCenter
                        text: "shuffle"
                        iconSize: Appearance.font.pixelSize.larger
                        color: Appearance.colors.colOnLayer0
                    }
                    StyledToolTip {
                        text: Translation.tr("Random wallpaper from this folder")
                    }
                }

                RippleButton {
                    implicitWidth: 32
                    implicitHeight: 32
                    buttonRadius: Appearance.rounding.full
                    onClicked: Config.options.wallpaperSelector.style = root.fan ? "carousel" : "fan"
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        horizontalAlignment: Text.AlignHCenter
                        text: root.fan ? "view_carousel" : "filter_tilt_shift"
                        iconSize: Appearance.font.pixelSize.larger
                        color: Appearance.colors.colOnLayer0
                    }
                    StyledToolTip {
                        text: root.fan ? Translation.tr("Switch to the carousel style") : Translation.tr("Switch to the fan style")
                    }
                }

                RippleButton {
                    implicitWidth: 32
                    implicitHeight: 32
                    buttonRadius: Appearance.rounding.full
                    onClicked: Config.options.wallpaperSelector.style = "grid"
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        horizontalAlignment: Text.AlignHCenter
                        text: "grid_view"
                        iconSize: Appearance.font.pixelSize.larger
                        color: Appearance.colors.colOnLayer0
                    }
                    StyledToolTip {
                        text: Translation.tr("Switch to the grid style")
                    }
                }
            }
        }

        Item {
            id: stripArea
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: strip
                anchors.fill: parent
                orientation: ListView.Horizontal
                spacing: 8
                currentIndex: -1
                model: root.fan ? null : entryModel
                visible: !root.fan && !root.spicyBlurActive
                interactive: false
                highlightRangeMode: ListView.StrictlyEnforceRange
                preferredHighlightBegin: (width - root.focusWidth) / 2
                preferredHighlightEnd: (width + root.focusWidth) / 2
                highlightMoveDuration: 260
                cacheBuffer: root.focusWidth
                onCurrentIndexChanged: if (strip.currentIndex !== root.current && strip.currentIndex >= 0) root.current = strip.currentIndex

                delegate: Item {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property bool isCurrent: card.index === root.current
                    readonly property bool isVideo: Platform.isWindows && Wallpapers.isVideoPath(card.modelData.fileName)
                    readonly property bool isImage: Images.isValidImageByName(card.modelData.fileName) || card.isVideo

                    width: card.isCurrent ? root.focusWidth : root.narrowWidth
                    height: root.cardHeight
                    Behavior on width {
                        NumberAnimation {
                            duration: 260
                            easing.type: Easing.OutCubic
                        }
                    }

                    Rectangle {
                        id: cardBody
                        anchors.fill: parent
                        radius: Appearance.rounding.normal
                        color: Appearance.colors.colLayer1

                        Loader {
                            anchors.fill: parent
                            active: card.isImage
                            sourceComponent: ThumbnailImage {
                                id: thumb
                                generateThumbnail: Platform.isWindows
                                sourcePath: card.modelData.filePath
                                thumbnailSizeName: root.stripThumbnailSize
                                sourceSize: Qt.size(root.focusWidth * root.dpr, root.cardHeight * root.dpr)
                                cache: false
                                fillMode: Image.PreserveAspectCrop
                                clip: true

                                Connections {
                                    target: Wallpapers
                                    function onThumbnailGeneratedFile(filePath) {
                                        if (thumb.status !== Image.Error) return;
                                        if (Qt.resolvedUrl(thumb.sourcePath) !== Qt.resolvedUrl(filePath)) return;
                                        thumb.source = "";
                                        thumb.source = thumb.thumbnailPath;
                                    }
                                }

                                layer.enabled: true
                                layer.effect: OpacityMask {
                                    maskSource: Rectangle {
                                        width: cardBody.width
                                        height: cardBody.height
                                        radius: cardBody.radius
                                    }
                                }
                            }
                        }

                        Loader {
                            anchors.centerIn: parent
                            width: Math.min(parent.width, 96)
                            height: width
                            active: !card.isImage
                            sourceComponent: DirectoryIcon {
                                fileModelData: card.modelData
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: cardBody.radius
                            color: "black"
                            opacity: card.isCurrent ? 0 : (cardMouse.containsMouse ? 0.15 : 0.4)
                            Behavior on opacity {
                                NumberAnimation { duration: 180 }
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: cardBody.radius
                            color: "transparent"
                            border.width: card.isCurrent ? 2 : 0
                            border.color: Appearance.colors.colPrimary
                        }

                        Rectangle {
                            visible: card.modelData.filePath === root.currentTargetPath
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 8
                            implicitWidth: 10
                            implicitHeight: 10
                            radius: 5
                            color: Appearance.colors.colPrimary
                            border.width: 2
                            border.color: Appearance.colors.colOnPrimary
                        }

                        MaterialSymbol {
                            visible: card.isVideo
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: 8
                            text: "play_circle"
                            iconSize: Appearance.font.pixelSize.larger
                            color: "white"
                        }

                        Rectangle {
                            visible: card.isCurrent || !card.isImage
                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            anchors.margins: 8
                            implicitWidth: Math.min(nameText.implicitWidth + 16, parent.width - 16)
                            implicitHeight: nameText.implicitHeight + 8
                            radius: Appearance.rounding.full
                            color: ColorUtils.transparentize(Appearance.colors.colLayer0, 0.2)

                            StyledText {
                                id: nameText
                                anchors.centerIn: parent
                                width: Math.min(implicitWidth, parent.width - 16)
                                elide: Text.ElideMiddle
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: Appearance.colors.colOnLayer0
                                text: card.modelData.fileName
                            }
                        }
                    }

                    MouseArea {
                        id: cardMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pick(card.index)
                    }
                }
            }

            StyledText {
                anchors.centerIn: parent
                visible: root.count === 0 && !root.spicyBlurActive
                text: root.colorFilter !== "" ? Translation.tr("No wallpapers with this color") : Translation.tr("No wallpapers here")
                font.pixelSize: Appearance.font.pixelSize.larger
                color: Appearance.colors.colOnLayer0
                style: Text.Outline
                styleColor: Appearance.colors.colLayer0
            }

            Rectangle {
                anchors.centerIn: parent
                visible: root.spicyBlurActive
                implicitWidth: spicyContent.implicitWidth + 48
                implicitHeight: spicyContent.implicitHeight + 40
                radius: Appearance.rounding.large
                color: Appearance.colors.colLayer2

                ColumnLayout {
                    id: spicyContent
                    anchors.centerIn: parent
                    spacing: 10

                    MaterialSymbol {
                        Layout.alignment: Qt.AlignHCenter
                        text: "visibility_off"
                        iconSize: 40
                        color: Appearance.colors.colOnLayer2
                    }
                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Translation.tr("Sensitive content")
                        font.pixelSize: Appearance.font.pixelSize.larger
                        color: Appearance.colors.colOnLayer2
                    }
                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.maximumWidth: 420
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: SpicyStuff.allowed ? Translation.tr("This folder contains spicy wallpapers.\nMake sure no one is looking before showing it.") : SpicyStuff.restriction
                        color: Appearance.colors.colSubtext
                    }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 6
                        spacing: 8
                        DialogButton {
                            buttonText: Translation.tr("Go back")
                            onClicked: Wallpapers.setDirectory(`${Directories.pictures}/Wallpapers`)
                        }
                        DialogButton {
                            visible: SpicyStuff.allowed
                            buttonText: Translation.tr("Show")
                            onClicked: {
                                root.spicyRevealed = true;
                                root.selectCurrentWallpaper();
                                root.forceActiveFocus();
                            }
                        }
                    }
                }
            }
        }
    }
}
