import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.settings
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt.labs.synchronizer
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland

import qs.modules.ii.sidebarRight.quickToggles
import qs.modules.ii.sidebarRight.quickToggles.classicStyle

import qs.modules.ii.sidebarRight.bluetoothDevices
import qs.modules.ii.sidebarRight.media
import qs.modules.ii.sidebarRight.nightLight
import qs.modules.ii.sidebarRight.volumeMixer
import qs.modules.ii.sidebarRight.vpn
import qs.modules.ii.sidebarRight.wifiNetworks

Item {
    id: root
    property int sidebarWidth: Appearance.sizes.sidebarWidth
    property int sidebarPadding: 10
    property string settingsQmlPath: Quickshell.shellPath("settings.qml")
    property bool showAudioOutputDialog: false
    property bool showAudioInputDialog: false
    property bool showBluetoothDialog: false
    property bool showNightLightDialog: false
    property bool showWifiDialog: false
    property bool showVpnDialog: false

    function takeBluetoothRequest() {
        if (!GlobalStates.bluetoothDialogRequested)
            return;
        GlobalStates.bluetoothDialogRequested = false;
        if (Bluetooth.defaultAdapter)
            root.showBluetoothDialog = true;
    }

    Component.onCompleted: {
        root.takeBluetoothRequest();
        root.riseLikeAPhone();
    }
    property bool editMode: false
    property int editTabIndex: 0
    readonly property string editTab: root.editTabs[root.editTabIndex]?.id ?? "layout"
    readonly property var editTabs: Config.options.sidebar.quickToggles.style === "android"
        ? [
            { id: "toggles", name: Translation.tr("Toggles"), icon: "toggle_on" },
            { id: "layout", name: Translation.tr("Layout"), icon: "dashboard_customize" }
        ]
        : [{ id: "layout", name: Translation.tr("Layout"), icon: "dashboard_customize" }]

    readonly property var activePlayer: MprisController.activePlayer

    Connections {
        target: Vpn
        function onDialogRequested() {
            root.showVpnDialog = true;
        }
    }

    Connections {
        target: GlobalStates
        function onBluetoothDialogRequestedChanged() {
            root.takeBluetoothRequest();
        }
        function onSidebarRightOpenChanged() {
            root.riseLikeAPhone();
            if (!GlobalStates.sidebarRightOpen) {
                root.editMode = false;
                root.showWifiDialog = false;
                root.showVpnDialog = false;
                root.showBluetoothDialog = false;
                root.showAudioOutputDialog = false;
                root.showAudioInputDialog = false;
            }
        }
    }

    implicitHeight: sidebarRightBackground.implicitHeight
    implicitWidth: sidebarRightBackground.implicitWidth

    transform: Translate {
        id: phoneRise
    }
    NumberAnimation {
        id: phoneRiseAnimation
        target: phoneRise
        property: "y"
        from: root.height * 0.6
        to: 0
        duration: 620
        easing.type: Easing.OutBounce
    }
    function riseLikeAPhone() {
        if (SekaiTheme.active && GlobalStates.sidebarRightOpen)
            phoneRiseAnimation.restart();
    }

    StyledRectangularShadow {
        target: sidebarRightBackground
        visible: StyleTheme.softShadow
    }
    SekaiBlock {
        visible: SekaiTheme.active
        width: sidebarRightBackground.width
        height: sidebarRightBackground.height
        cornerRadius: 34
        ringWidth: 6
        fillColor: SekaiTheme.dark ? SekaiTheme.deep : "#f6f6fa"
    }
    StyleShadow {
        target: sidebarRightBackground
        radius: sidebarRightBackground.radius
        visible: StyleTheme.hardShadow && !SekaiTheme.active
    }
    Rectangle {
        id: sidebarRightBackground

        anchors.fill: parent
        implicitHeight: parent.height - Appearance.sizes.hyprlandGapsOut * 2
        implicitWidth: sidebarWidth - Appearance.sizes.hyprlandGapsOut * 2
        color: (SekaiTheme.active || StyleTheme.key === "mainel")
            ? "transparent" : Appearance.colors.colUiBackground
        border.width: StyleTheme.surface.frame ? 0 : 1
        border.color: Appearance.colors.colLayer0Border
        radius: StyleTheme.surface.radiusOuter ?? Appearance.rounding.screenRounding - Appearance.sizes.hyprlandGapsOut + 1

        Loader {
            active: StyleTheme.key === "aquario"
            anchors.fill: parent
            sourceComponent: AquarioGlass {
                radius: sidebarRightBackground.radius
            }
        }

        StyleFrame {
            radius: sidebarRightBackground.radius
            visible: StyleTheme.surface.frame && !SekaiTheme.active
        }

        Flickable {
            id: sectionFlick
            anchors.fill: parent
            anchors.margins: sidebarPadding
            anchors.topMargin: SekaiTheme.active ? 18 : QuadrinhoTheme.active ? 16 : sidebarPadding
            anchors.bottomMargin: SekaiTheme.active ? 18 + SekaiTheme.shadowOffset : QuadrinhoTheme.active ? 16 : sidebarPadding
            anchors.leftMargin: SekaiTheme.active || QuadrinhoTheme.active ? 16 : sidebarPadding
            anchors.rightMargin: SekaiTheme.active || QuadrinhoTheme.active ? 16 : sidebarPadding
            contentWidth: width
            contentHeight: sectionColumn.height
            interactive: false
            clip: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds

            WheelHandler {
                onWheel: event => {
                    const max = Math.max(0, sectionFlick.contentHeight - sectionFlick.height);
                    sectionFlick.contentY = Math.max(0, Math.min(max, sectionFlick.contentY - event.angleDelta.y / 2));
                }
            }

            Loader {
                active: QuadrinhoTheme.active
                anchors.fill: sectionColumn
                sourceComponent: QuadrinhoSidebarPanels {
                    column: sectionColumn
                }
            }

            ReorderableColumn {
                id: sectionColumn
                width: sectionFlick.width
                height: Math.max(sectionFlick.height, sectionColumn.naturalTotal)
                itemSpacing: StyleTheme.surface.gap ?? sidebarPadding
                order: root.sectionOrder
                editMode: root.editMode && root.editTab === "layout"
                fillKey: "notifications"
                fillMinHeight: 0
                fillHideBelow: 60
                onReordered: newOrder => Config.options.sidebar.sectionOrder = newOrder
                componentForKey: key => root.sectionComponents[key] ?? null
                isKeyActive: key => root.sectionActive(key)
            }
        }
    }

    readonly property var sectionComponents: ({
        "banner": bannerSection,
        "sliders": slidersSection,
        "quickToggles": quickTogglesSection,
        "media": mediaSection,
        "notifications": notificationsSection,
        "bottom": bottomSection
    })

    function sectionActive(key) {
        const sidebar = Config.options.sidebar;
        switch (key) {
        case "sliders":
            return sidebar.quickSliders.enable && (sidebar.quickSliders.showMic || sidebar.quickSliders.showVolume || sidebar.quickSliders.showBrightness);
        case "media":
            return sidebar.mediaPlayer && root.activePlayer !== null;
        case "bottom":
            return sidebar.bottomGroup;
        default:
            return true;
        }
    }

    readonly property var defaultSectionOrder: ["banner", "sliders", "quickToggles", "media", "notifications", "bottom"]
    readonly property var sectionOrder: {
        const saved = Array.from(Config.options.sidebar.sectionOrder).filter(key => root.defaultSectionOrder.includes(key));
        const unique = saved.filter((key, i) => saved.indexOf(key) === i);
        return unique.concat(root.defaultSectionOrder.filter(key => !unique.includes(key)));
    }

    Component {
        id: bannerSection
        Loader {
            sourceComponent: QuadrinhoTheme.active ? quadrinhoHeader : Config.options.sidebar.banner ? bannerComponent : normalComponent
        }
    }

    Component {
        id: quadrinhoHeader
        QuadrinhoSidebarHeader {
            editMode: root.editMode
            settingsQmlPath: root.settingsQmlPath
            onEditToggled: root.editMode = !root.editMode
        }
    }

    Component {
        id: bannerComponent
        Item {
            implicitHeight: 180

            Rectangle {
                id: bannerRect
                readonly property real inset: 5
                anchors.fill: parent
                radius: Appearance.rounding.normal
                color: Appearance.colors.colLayer1

                Rectangle {
                    id: wallpaperRect
                    property bool panning: false
                    property real dragDX: 0
                    property real dragDY: 0
                    readonly property real aspect: bannerImage.implicitHeight > 0 ? bannerImage.implicitWidth / bannerImage.implicitHeight : 1
                    readonly property real coverWidth: aspect > width / height ? height * aspect : width
                    readonly property real coverHeight: aspect > width / height ? height : width / aspect
                    readonly property real overflowX: Math.max(0, coverWidth - width)
                    readonly property real overflowY: Math.max(0, coverHeight - height)
                    readonly property real focusX: overflowX > 0 ? Math.max(0, Math.min(1, Config.options.sidebar.bannerFocusX - dragDX / overflowX)) : 0.5
                    readonly property real focusY: overflowY > 0 ? Math.max(0, Math.min(1, Config.options.sidebar.bannerFocusY - dragDY / overflowY)) : 0.5

                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        topMargin: bannerRect.inset
                        leftMargin: bannerRect.inset
                        rightMargin: bannerRect.inset
                    }
                    height: 120
                    radius: Math.max(0, bannerRect.radius - bannerRect.inset)
                    color: "transparent"

                    Item {
                        anchors.fill: parent
                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: wallpaperRect.width
                                height: wallpaperRect.height
                                radius: wallpaperRect.radius
                            }
                        }

                        StyledImage {
                            id: bannerImage
                            x: -wallpaperRect.overflowX * wallpaperRect.focusX
                            y: -wallpaperRect.overflowY * wallpaperRect.focusY
                            width: wallpaperRect.coverWidth
                            height: wallpaperRect.coverHeight
                            fillMode: Image.PreserveAspectCrop
                            source: Config.options.sidebar.bannerImage !== ""
                                ? Config.options.sidebar.bannerImage
                                : Wallpapers.stillPath
                            cache: false
                            antialiasing: true
                            sourceSize.width: wallpaperRect.width * 2
                            sourceSize.height: wallpaperRect.height * 2
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: ColorUtils.transparentize(Appearance.colors.colPrimary, 0.8)
                        border.width: 2
                        border.color: Appearance.colors.colPrimary
                        opacity: wallpaperRect.panning ? 1 : 0
                        visible: opacity > 0

                        Behavior on opacity {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: "open_with"
                            iconSize: 28
                            color: Appearance.colors.colPrimary
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: Appearance.colors.colPrimary
                        opacity: dropArea.containsDrag ? 0.25 : 0
                        visible: opacity > 0
                        Behavior on opacity {
                            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                        }
                    }

                    DropArea {
                        id: dropArea
                        anchors.fill: parent
                        keys: ["text/uri-list"]
                        onEntered: drag => drag.accept(Qt.CopyAction)
                        onDropped: drop => {
                            if (!drop.hasUrls || drop.urls.length === 0) return;
                            const cleanPath = FileUtils.trimFileProtocol(drop.urls[0]);
                            const ext = cleanPath.split(".").pop().toLowerCase();
                            const accepted = ["png", "jpg", "jpeg", "webp", "bmp", "gif"];
                            if (accepted.indexOf(ext) !== -1) {
                                Config.options.sidebar.bannerImage = cleanPath;
                                Config.options.sidebar.bannerFocusX = 0.5;
                                Config.options.sidebar.bannerFocusY = 0.5;
                            }
                        }
                    }

                    MouseArea {
                        id: bannerMouse
                        property real lastX: 0
                        property real lastY: 0
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: wallpaperRect.panning ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onPressed: mouse => {
                            lastX = mouse.x;
                            lastY = mouse.y;
                        }
                        onPressAndHold: mouse => {
                            if (mouse.button === Qt.LeftButton) wallpaperRect.panning = true;
                        }
                        onPositionChanged: mouse => {
                            if (!wallpaperRect.panning) return;
                            wallpaperRect.dragDX += mouse.x - lastX;
                            wallpaperRect.dragDY += mouse.y - lastY;
                            lastX = mouse.x;
                            lastY = mouse.y;
                        }
                        onReleased: {
                            if (!wallpaperRect.panning) return;
                            Config.options.sidebar.bannerFocusX = wallpaperRect.focusX;
                            Config.options.sidebar.bannerFocusY = wallpaperRect.focusY;
                            wallpaperRect.dragDX = 0;
                            wallpaperRect.dragDY = 0;
                            wallpaperRect.panning = false;
                        }
                        onCanceled: {
                            wallpaperRect.dragDX = 0;
                            wallpaperRect.dragDY = 0;
                            wallpaperRect.panning = false;
                        }
                        onClicked: event => {
                            if (event.button === Qt.RightButton) {
                                Config.options.sidebar.bannerImage = "";
                                Config.options.sidebar.bannerFocusX = 0.5;
                                Config.options.sidebar.bannerFocusY = 0.5;
                            }
                        }
                        StyledToolTip {
                            extraVisibleCondition: bannerMouse.containsMouse && !wallpaperRect.panning
                            text: Translation.tr("Drag an image here to set it as the banner\nRight-click to reset")
                        }
                    }
                }

                Column {
                    anchors {
                        left: parent.left
                        bottom: parent.bottom
                        leftMargin: bannerRect.inset + 8
                        bottomMargin: 8
                    }
                    spacing: 1

                    UserAvatar {
                        width: 48
                        height: 48
                    }

                    StyledText {
                        text: (Config.options.profile.displayName === "" ? SystemInfo.username : Config.options.profile.displayName) + (SystemInfo.hostname === "" || Config.options.profile.hideHostname ? "" : "@" + SystemInfo.hostname)
                        font.pixelSize: Appearance.font.pixelSize.small
                        font.weight: Font.DemiBold
                        color: StyleTheme.key === "aquario" ? AquarioTheme.text : Appearance.colors.colOnLayer1
                    }
                    StyledText {
                        text: Translation.tr("Up • %1").arg(DateTime.uptime)
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        color: StyleTheme.key === "aquario" ? AquarioTheme.textWeak : Appearance.colors.colOnLayer1
                        opacity: StyleTheme.key === "aquario" ? 1 : 0.6
                    }
                }

                ButtonGroup {
                    anchors {
                        right: parent.right
                        bottom: parent.bottom
                        margins: 4
                    }
                    color: "transparent"
                    padding: 4

                    QuickToggleButton {
                        toggled: root.editMode
                        buttonIcon: "edit"
                        onClicked: root.editMode = !root.editMode
                        StyledToolTip {
                            text: Translation.tr("Edit sidebar")
                        }
                    }
                    QuickToggleButton {
                        toggled: false
                        buttonIcon: "restart_alt"
                        onClicked: {
                            if (!Platform.isWindows) Quickshell.execDetached(["hyprctl", "reload"]);
                            Quickshell.reload(true);
                        }
                        StyledToolTip {
                            text: Translation.tr("Reload Hyprland & Quickshell")
                        }
                    }
                    QuickToggleButton {
                        toggled: false
                        buttonIcon: "settings"
                        onClicked: {
                            GlobalStates.sidebarRightOpen = false;
                            if (Platform.isWindows)
                                SettingsApp.open();
                            else
                                Quickshell.execDetached(["qs", "-p", root.settingsQmlPath]);
                        }
                        StyledToolTip {
                            text: Translation.tr("Settings")
                        }
                    }
                    QuickToggleButton {
                        toggled: false
                        buttonIcon: "power_settings_new"
                        onClicked: {
                            GlobalStates.sessionOpen = true;
                        }
                        StyledToolTip {
                            text: Translation.tr("Session")
                        }
                    }
                }
            }
        }
    }

    Component {
        id: normalComponent
        SystemButtonRow {}
    }

    Component {
        id: slidersSection
        Loader {
            active: root.sectionActive("sliders")
            sourceComponent: QuickSliders {}
        }
    }

    Component {
        id: quickTogglesSection
        Item {
            id: quickTogglesItem
            implicitHeight: (classicImpl.item?.implicitHeight ?? 0) + (androidImpl.item?.implicitHeight ?? 0)

            Rectangle {
                visible: StyleTheme.key === "mainel"
                anchors.fill: parent
                color: StyleTheme.surface.fill ?? Appearance.colors.colLayer1
                radius: StyleTheme.surface.radiusOuter ?? Appearance.rounding.normal
            }

            LoaderedQuickPanelImplementation {
                id: classicImpl
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                styleName: "classic"
                sourceComponent: ClassicQuickPanel {}
            }

            LoaderedQuickPanelImplementation {
                id: androidImpl
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: classicImpl.bottom
                styleName: "android"
                sourceComponent: AndroidQuickPanel {
                    editMode: root.editMode && root.editTab === "toggles"
                }
            }
        }
    }

    Component {
        id: mediaSection
        Loader {
            active: root.sectionActive("media") && GlobalStates.sidebarRightOpen
            sourceComponent: SidebarMediaCard {
                player: root.activePlayer
            }
        }
    }

    Component {
        id: notificationsSection
        CenterWidgetGroup {}
    }

    Component {
        id: bottomSection
        Loader {
            active: root.sectionActive("bottom")
            sourceComponent: BottomWidgetGroup {}
        }
    }

    Toolbar {
        id: editToolbar
        z: 60
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.editMode ? 22 : -height - 30
        opacity: root.editMode ? 1 : 0

        Behavior on anchors.bottomMargin {
            animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
        }
        Behavior on opacity {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }

        ToolbarTabBar {
            id: editTabBar
            tabButtonList: root.editTabs

            Synchronizer on currentIndex {
                property alias source: root.editTabIndex
            }
        }

        IconToolbarButton {
            text: "check"
            onClicked: root.editMode = false
        }
    }

    ToggleDialog {
        shownPropertyString: "showAudioOutputDialog"
        dialog: VolumeDialog {
            isSink: true
        }
    }

    ToggleDialog {
        shownPropertyString: "showAudioInputDialog"
        dialog: VolumeDialog {
            isSink: false
        }
    }

    ToggleDialog {
        shownPropertyString: "showBluetoothDialog"
        dialog: BluetoothDialog {}
        onShownChanged: {
            if (!Bluetooth.defaultAdapter) return;
            if (!shown) {
                Bluetooth.defaultAdapter.discovering = false;
            } else {
                Bluetooth.defaultAdapter.enabled = true;
                Bluetooth.defaultAdapter.discovering = true;
            }
        }
    }

    ToggleDialog {
        shownPropertyString: "showNightLightDialog"
        dialog: NightLightDialog {}
    }

    ToggleDialog {
        shownPropertyString: "showWifiDialog"
        dialog: WifiDialog {}
        onShownChanged: {
            if (!shown) return;
            Network.enableWifi();
            Network.rescanWifi();
        }
    }

    ToggleDialog {
        shownPropertyString: "showVpnDialog"
        dialog: VpnDialog {}
        onShownChanged: if (shown) Vpn.refresh()
    }

    component ToggleDialog: Loader {
        id: toggleDialogLoader
        required property string shownPropertyString
        property alias dialog: toggleDialogLoader.sourceComponent
        readonly property bool shown: root[shownPropertyString]
        anchors.fill: parent

        onShownChanged: if (shown) toggleDialogLoader.active = true;
        active: shown
        onActiveChanged: {
            if (active) {
                item.show = true;
                item.forceActiveFocus();
            }
        }
        Connections {
            target: toggleDialogLoader.item
            function onDismiss() {
                toggleDialogLoader.item.show = false
                root[toggleDialogLoader.shownPropertyString] = false;
            }
            function onVisibleChanged() {
                if (!toggleDialogLoader.item.visible && !root[toggleDialogLoader.shownPropertyString]) toggleDialogLoader.active = false;
            }
        }
    }

    component LoaderedQuickPanelImplementation: Loader {
        id: quickPanelImplLoader
        required property string styleName
        Layout.alignment: item?.Layout.alignment ?? Qt.AlignHCenter
        Layout.fillWidth: item?.Layout.fillWidth ?? false
        visible: active
        active: Config.options.sidebar.quickToggles.style === styleName
        Connections {
            target: quickPanelImplLoader.item
            function onOpenAudioOutputDialog() {
                root.showAudioOutputDialog = true;
            }
            function onOpenAudioInputDialog() {
                root.showAudioInputDialog = true;
            }
            function onOpenBluetoothDialog() {
                root.showBluetoothDialog = true;
            }
            function onOpenNightLightDialog() {
                root.showNightLightDialog = true;
            }
            function onOpenWifiDialog() {
                root.showWifiDialog = true;
            }
            function onOpenVpnDialog() {
                root.showVpnDialog = true;
            }
        }
    }

    component SystemButtonRow: Item {
        id: systemButtonRow
        implicitHeight: Math.max(uptimeContainer.implicitHeight, systemButtonsRow.implicitHeight)

        readonly property color distroIconColor: {
            const name = Config.options.custom.iconColor || "onLayer0"
            return Appearance.colors[`col${name.charAt(0).toUpperCase()}${name.slice(1)}`] ?? Appearance.colors.colOnLayer0
        }

        StyleCard {
            id: uptimeContainer
            anchors {
                top: parent.top
                bottom: parent.bottom
                left: parent.left
            }
            stockColor: Appearance.colors.colLayer1
            stockRadius: height / 2
            implicitWidth: uptimeRow.implicitWidth + 24
            implicitHeight: uptimeRow.implicitHeight + 8

            Row {
                id: uptimeRow
                anchors.centerIn: parent
                spacing: 8

                Item {
                    id: distroIconArea
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: 25
                    implicitHeight: 25

                    CustomIcon {
                        id: distroIcon
                        anchors.fill: parent
                        source: Config.options.custom.distroIcon || SystemInfo.distroIcon
                        customFolder: Config.options.custom.distroIcon !== "" ? Config.options.custom.iconsPath : ""
                        colorize: Config.options.custom.colorizeIcon
                        color: systemButtonRow.distroIconColor
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: iconPickerPopup.visible = !iconPickerPopup.visible
                    }

                    Popup {
                        id: iconPickerPopup
                        y: distroIconArea.height + 8
                        width: 260
                        padding: 12
                        modal: true
                        dim: false
                        closePolicy: Popup.CloseOnPressOutside | Popup.CloseOnEscape

                        enter: Transition {
                            ParallelAnimation {
                                NumberAnimation { property: "scale"; from: 0.6; to: 1; duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
                                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 160 }
                            }
                        }
                        exit: Transition {
                            ParallelAnimation {
                                NumberAnimation { property: "scale"; to: 0.85; duration: 140 }
                                NumberAnimation { property: "opacity"; to: 0; duration: 120 }
                            }
                        }

                        background: Rectangle {
                            color: Appearance.m3colors.m3surfaceContainer
                            radius: Appearance.rounding.normal
                            border.width: 1
                            border.color: Appearance.colors.colLayer0Border
                        }

                        contentItem: ColumnLayout {
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                StyledText {
                                    Layout.fillWidth: true
                                    text: Translation.tr("Pick an icon")
                                    color: Appearance.colors.colOnLayer0
                                }
                                RippleButton {
                                    implicitWidth: 28
                                    implicitHeight: 28
                                    buttonRadius: Appearance.rounding.full
                                    enabled: Config.options.custom.distroIcon !== ""
                                    onClicked: { Config.options.custom.distroIcon = ""; }
                                    contentItem: MaterialSymbol {
                                        anchors.centerIn: parent
                                        horizontalAlignment: Text.AlignHCenter
                                        text: "restart_alt"
                                        iconSize: Appearance.font.pixelSize.normal
                                        color: Appearance.colors.colOnLayer1
                                    }
                                    StyledToolTip {
                                        text: Translation.tr("Reset to the distro icon")
                                    }
                                }
                            }

                            IconPickerGrid {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 236
                                customFolder: Config.options.custom.iconsPath
                                currentValue: Config.options.custom.distroIcon
                                colorize: Config.options.custom.colorizeIcon
                                iconColor: systemButtonRow.distroIconColor
                                onSelected: name => { Config.options.custom.distroIcon = name; }
                            }

                            ConfigSwitch {
                                buttonIcon: "colors"
                                text: Translation.tr("Colorize")
                                checked: Config.options.custom.colorizeIcon
                                onCheckedChanged: { Config.options.custom.colorizeIcon = checked; }
                            }
                        }
                    }
                }
                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnLayer0
                    text: Translation.tr("Up %1").arg(DateTime.uptime)
                    textFormat: Text.PlainText
                }
            }
        }

        ButtonGroup {
            id: systemButtonsRow
            anchors {
                top: parent.top
                bottom: parent.bottom
                right: parent.right
            }
            color: PanelTheme.card(Appearance.colors.colLayer1)
            border.width: PanelTheme.cardBorderWidth
            border.color: PanelTheme.cardBorderColor
            padding: 4

            QuickToggleButton {
                toggled: root.editMode
                buttonIcon: "edit"
                onClicked: root.editMode = !root.editMode
                StyledToolTip {
                    text: Translation.tr("Edit sidebar")
                }
            }
            QuickToggleButton {
                toggled: false
                buttonIcon: "restart_alt"
                onClicked: {
                    if (!Platform.isWindows) Quickshell.execDetached(["hyprctl", "reload"])
                    Quickshell.reload(true);
                }
                StyledToolTip {
                    text: Translation.tr("Reload Hyprland & Quickshell")
                }
            }
            QuickToggleButton {
                toggled: false
                buttonIcon: "settings"
                onClicked: {
                    GlobalStates.sidebarRightOpen = false;
                    if (Platform.isWindows)
                        SettingsApp.open();
                    else
                        Quickshell.execDetached(["qs", "-p", root.settingsQmlPath]);
                }
                StyledToolTip {
                    text: Translation.tr("Settings")
                }
            }
            QuickToggleButton {
                toggled: false
                buttonIcon: "power_settings_new"
                onClicked: {
                    GlobalStates.sessionOpen = true;
                }
                StyledToolTip {
                    text: Translation.tr("Session")
                }
            }
        }
    }
}
