import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Qt5Compat.GraphicalEffects
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

Item {
    id: root

    required property Item pager
    property int staggerMs: 45

    property date viewMonth: new Date(DateTime.clock.date.getFullYear(), DateTime.clock.date.getMonth(), 1)
    readonly property int firstDay: Qt.locale().firstDayOfWeek % 7
    readonly property string displayName: Config.options.profile.displayName || SystemInfo.username
    readonly property string accountLine: Config.options.profile.hideHostname || SystemInfo.hostname === ""
        ? SystemInfo.username
        : `${SystemInfo.username}@${SystemInfo.hostname}`
    readonly property bool typing: flip.showBack || tasksCard.adding
    readonly property int pendingTasks: Todo.list.filter(t => !t.done).length

    readonly property string greeting: Greetings.pick(root.displayName, DateTime.clock.date, "dashboard").title
    readonly property bool shellUpdateReady: SelfUpdate.updateAvailable || SelfUpdate.patchAvailable
    readonly property bool shellUpdating: SelfUpdate.downloading || SelfUpdate.patching

    property date now: new Date()
    property date selectedDate: new Date()
    readonly property int daysInViewMonth: new Date(viewMonth.getFullYear(), viewMonth.getMonth() + 1, 0).getDate()
    readonly property int viewOffset: (viewMonth.getDay() - firstDay + 7) % 7
    readonly property int calendarRows: Math.ceil((viewOffset + daysInViewMonth) / 7)
    readonly property bool viewingCurrentMonth: viewMonth.getFullYear() === now.getFullYear() && viewMonth.getMonth() === now.getMonth()

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    function expandPath(raw) {
        const path = String(raw ?? "").trim().replace(/\\/g, "/");
        if (path === "") return "";
        const home = FileUtils.trimFileProtocol(Directories.home).replace(/\/$/, "");
        const absolute = /^([A-Za-z]:|\/|~|%)/.test(path);
        return FileUtils.trimFileProtocol(FileUtils.folderUrl(absolute ? path : `${home}/${path}`));
    }

    readonly property string avatarFolder: expandPath(Config.options.profile.avatarPath)

    FolderListModel {
        id: avatarFolderModel
        folder: FileUtils.folderUrl(root.avatarFolder)
        showDirs: false
        caseSensitive: false
        nameFilters: ["*.png", "*.svg", "*.jpg", "*.jpeg", "*.webp"]
    }

    function shiftMonth(delta) {
        viewMonth = new Date(viewMonth.getFullYear(), viewMonth.getMonth() + delta, 1);
    }

    function sameDay(a, b) {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    function runSystemUpdate() {
        Quickshell.execDetached(Platform.isWindows
            ? ["powershell.exe", "-NoProfile", "-Command",
                "if (Get-Command wt.exe -ErrorAction SilentlyContinue) { Start-Process wt.exe -ArgumentList 'powershell','-NoExit','-Command','winget upgrade --all' } else { Start-Process powershell.exe -ArgumentList '-NoExit','-Command','winget upgrade --all' }"]
            : ["kitty", "--hold", "fish", "-i", "-l", "-c", "yay -Syu --combinedupgrade=false"]);
        updatesRefreshTimer.restart();
    }

    function runShellUpdate() {
        if (SelfUpdate.updateAvailable) SelfUpdate.startUpdate();
        else if (SelfUpdate.patchAvailable) SelfUpdate.applyPatch();
        else SelfUpdate.refresh();
    }

    Timer {
        id: updatesRefreshTimer
        interval: 60000
        onTriggered: Updates.refresh()
    }

    Component.onCompleted: {
        ResourceUsage.diskConsumers++;
        ResourceUsage.cpuTempConsumers++;
    }
    Component.onDestruction: {
        ResourceUsage.diskConsumers--;
        ResourceUsage.cpuTempConsumers--;
    }

    component InfoTile: RowLayout {
        id: tile
        property string icon: ""
        property string label: ""
        property string value: ""
        property color accent: Appearance.colors.colPrimaryContainer
        property color onAccent: Appearance.colors.colOnPrimaryContainer
        spacing: 8

        Rectangle {
            implicitWidth: 30
            implicitHeight: 30
            radius: DashboardLook.iconRadius(10, width)
            color: DashboardLook.iconFill(tile.accent)

            MaterialSymbol {
                anchors.centerIn: parent
                text: tile.icon
                iconSize: 18
                fill: 1
                color: DashboardLook.iconInk(tile.onAccent)
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            StyledText {
                text: tile.label
                font.pixelSize: 10
                color: DashboardLook.subtext(Appearance.colors.colSubtext)
            }
            StyledText {
                Layout.fillWidth: true
                text: tile.value || "–"
                font.pixelSize: Appearance.font.pixelSize.smaller
                font.weight: Font.Medium
                color: Appearance.colors.colOnLayer1
                elide: Text.ElideRight
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 24

            ColumnLayout {
                spacing: 0

                StyledText {
                    text: root.greeting
                    font.pixelSize: Appearance.font.pixelSize.larger
                    color: DashboardLook.subtext(Appearance.colors.colSubtext)
                }

                StyledText {
                    text: Translation.tr("Up since") + " • " + DateTime.uptime
                    font.pixelSize: 30
                    font.weight: Font.Light
                    color: Appearance.colors.colOnLayer0
                }
            }

            Item { Layout.fillWidth: true }

            Repeater {
                model: [
                    { ratio: ResourceUsage.cpuUsage, icon: "memory", accent: Appearance.colors.colPrimary, label: ResourceUsage.cpuTempAvailable && ResourceUsage.cpuTemp > 0 ? `CPU · ${Math.round(ResourceUsage.cpuTemp)}°C` : "CPU", show: true },
                    { ratio: ResourceUsage.memoryUsedPercentage, icon: "developer_board", accent: Appearance.colors.colTertiary, label: `RAM · ${ResourceUsage.kbToGbString(ResourceUsage.memoryUsed)}`, show: true },
                    { ratio: ResourceUsage.diskUsedPercentage, icon: "hard_drive", accent: Appearance.colors.colSecondary, label: `${Translation.tr("Disk")} · ${ResourceUsage.kbToGbString(ResourceUsage.diskUsed)}`, show: true },
                    { ratio: Battery.percentage, icon: Battery.isCharging ? "battery_charging_full" : "battery_full", accent: Battery.isLow && !Battery.isCharging ? Appearance.colors.colError : Appearance.colors.colPrimary, label: Battery.isCharging ? Translation.tr("Charging") : Translation.tr("Battery"), show: Battery.available }
                ]

                delegate: RowLayout {
                    required property var modelData
                    visible: modelData.show
                    spacing: 8

                    Item {
                        implicitWidth: 48
                        implicitHeight: 48

                        CircularProgress {
                            anchors.fill: parent
                            implicitSize: 48
                            lineWidth: 5
                            value: modelData.ratio
                            colPrimary: DashboardLook.ink(modelData.accent)
                            colSecondary: DashboardLook.veil(Appearance.colors.colSecondaryContainer, 0.2)
                        }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: modelData.icon
                            iconSize: 20
                            fill: 1
                            color: DashboardLook.ink(modelData.accent)
                        }
                    }

                    ColumnLayout {
                        spacing: 0

                        StyledText {
                            visible: !DashboardLook.device
                            text: Math.round(modelData.ratio * 100) + "%"
                            font.pixelSize: 30
                            font.weight: Font.Light
                            color: Appearance.colors.colOnLayer0
                        }
                        AparelhoLcd {
                            visible: DashboardLook.device
                            text: String(Math.round(modelData.ratio * 100))
                            minDigits: 3
                            pixelSize: 20
                        }
                        StyledText {
                            text: modelData.label
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: DashboardLook.subtext(Appearance.colors.colSubtext)
                        }
                    }
                }
            }
        }

        RowLayout {
            id: homeGrid
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: DashboardLook.gap(12)

            ColumnLayout {
                Layout.fillHeight: true
                Layout.preferredWidth: (homeGrid.width - homeGrid.spacing * 2) / 3
                spacing: homeGrid.spacing

                DashboardCard {
                    id: userCard
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 100
                    tint: Appearance.colors.colPrimaryContainer
                    outer: 1
                    pager: root.pager
                    staggerMs: root.staggerMs
                    animIndex: 0
                    travelX: -300
                    travelY: 0

                    Item {
                        anchors.fill: parent
                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: userCard.width
                                height: userCard.height
                                topLeftRadius: userCard.topLeftRadius
                                topRightRadius: userCard.topRightRadius
                                bottomLeftRadius: userCard.bottomLeftRadius
                                bottomRightRadius: userCard.bottomRightRadius
                            }
                        }

                        FlipCard {
                            id: flip
                            anchors.fill: parent
                            property bool showBack: false
                            onFlipped: showBack = !showBack

                            Item {
                                id: front
                                anchors.fill: parent
                                visible: !flip.showBack

                        UserAvatar {
                            id: avatarImage
                            anchors.fill: parent
                            radius: 0
                            iconSize: 120
                            iconColor: Appearance.colors.colOnPrimaryContainer
                            color: DashboardLook.styled && !imageReady ? "transparent" : imageReady ? Appearance.colors.colLayer1 : Appearance.colors.colPrimaryContainer
                        }

                        Item {
                            id: blurStrip
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: parent.height * 0.5
                            visible: avatarImage.imageReady
                            layer.enabled: true
                            layer.effect: OpacityMask {
                                maskSource: Rectangle {
                                    width: blurStrip.width
                                    height: blurStrip.height
                                    gradient: Gradient {
                                        GradientStop { position: 0; color: "transparent" }
                                        GradientStop { position: 0.6; color: "#ffffff" }
                                        GradientStop { position: 1; color: "#ffffff" }
                                    }
                                }
                            }

                            ShaderEffectSource {
                                id: blurStripSource
                                sourceItem: avatarImage
                                sourceRect: Qt.rect(0, avatarImage.height - blurStrip.height, blurStrip.width, blurStrip.height)
                                visible: false
                            }

                            FastBlur {
                                anchors.fill: parent
                                source: blurStripSource
                                radius: 40
                            }

                            Rectangle {
                                anchors.fill: parent
                                gradient: Gradient {
                                    GradientStop { position: 0; color: "transparent" }
                                    GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.4) }
                                }
                            }
                        }

                        ColumnLayout {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: 16
                            spacing: 4

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignBottom
                                spacing: 14

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignBottom
                                    spacing: 2

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        StyledText {
                                            Layout.fillWidth: false
                                            Layout.maximumWidth: parent.width - Appearance.font.pixelSize.huge - parent.spacing
                                            text: root.displayName
                                            font.pixelSize: Appearance.font.pixelSize.huge
                                            font.weight: Font.DemiBold
                                            color: DashboardLook.styled && !avatarImage.imageReady ? Appearance.colors.colOnPrimaryContainer : "white"
                                            elide: Text.ElideRight
                                        }
                                        MaterialSymbol {
                                            Layout.alignment: Qt.AlignVCenter
                                            text: "verified"
                                            fill: 1
                                            iconSize: Appearance.font.pixelSize.larger
                                            color: DashboardLook.styled && !avatarImage.imageReady ? DashboardLook.ink("white") : "white"
                                        }
                                        Item { Layout.fillWidth: true }
                                    }
                                    StyledText {
                                        Layout.fillWidth: true
                                        visible: userCard.height >= 150
                                        text: root.accountLine
                                        font.pixelSize: Appearance.font.pixelSize.small
                                        color: DashboardLook.styled && !avatarImage.imageReady ? Appearance.colors.colOnPrimaryContainer : Qt.rgba(1, 1, 1, 0.75)
                                        elide: Text.ElideRight
                                    }
                                }

                                RippleButton {
                                    implicitWidth: editRow.implicitWidth + 40
                                    implicitHeight: 38
                                    buttonRadius: DashboardLook.radius(19)
                                    colBackground: DashboardLook.selected(Appearance.colors.colPrimary)
                                    colBackgroundHover: DashboardLook.selected(Appearance.colors.colPrimaryHover)
                                    colRipple: Qt.rgba(0, 0, 0, 0.15)
                                    downAction: () => Qt.callLater(() => flip.flip())
                                    contentItem: Item {
                                        RowLayout {
                                            id: editRow
                                            anchors.centerIn: parent
                                            spacing: 6
                                            StyledText {
                                                text: Translation.tr("Edit")
                                                font.pixelSize: Appearance.font.pixelSize.normal
                                                font.weight: Font.Medium
                                                color: DashboardLook.onSelected(Appearance.colors.colOnPrimary)
                                            }
                                            MaterialSymbol {
                                                text: "edit"
                                                iconSize: Appearance.font.pixelSize.larger
                                                color: DashboardLook.onSelected(Appearance.colors.colOnPrimary)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                            }

                            Item {
                                id: back
                                anchors.fill: parent
                                visible: flip.showBack

                                Rectangle {
                                    anchors.fill: parent
                                    color: Appearance.colors.colSecondaryContainer
                                }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true

                                        StyledText {
                                            Layout.fillWidth: true
                                            text: Translation.tr("Profile")
                                            font.pixelSize: Appearance.font.pixelSize.larger
                                            font.weight: Font.DemiBold
                                            color: Appearance.colors.colOnSecondaryContainer
                                        }

                                        RippleButton {
                                            implicitWidth: 36
                                            implicitHeight: 36
                                            buttonRadius: DashboardLook.radius(18)
                                            colBackground: DashboardLook.action(Appearance.colors.colPrimary)
                                            colBackgroundHover: DashboardLook.action(Appearance.colors.colPrimaryHover)
                                            downAction: () => Qt.callLater(() => flip.flip())
                                            contentItem: Item {
                                                MaterialSymbol {
                                                    anchors.centerIn: parent
                                                    text: "check"
                                                    iconSize: 20
                                                    color: DashboardLook.onAction(Appearance.colors.colOnPrimary)
                                                }
                                            }
                                        }
                                    }

                                    Repeater {
                                        model: [
                                            { id: "name", icon: "badge", placeholder: SystemInfo.username },
                                            { id: "folder", icon: "folder_open", placeholder: Translation.tr("Avatar folder, e.g. ~/Pictures/avatars") }
                                        ]

                                        delegate: Rectangle {
                                            id: fieldBox
                                            required property var modelData

                                            Layout.fillWidth: true
                                            implicitHeight: 38
                                            radius: DashboardLook.radius(19)
                                            color: DashboardLook.veil(Qt.rgba(1, 1, 1, 0.1), 0.1)
                                            border.width: fieldInput.activeFocus ? 2 : 0
                                            border.color: Appearance.colors.colPrimary

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 12
                                                anchors.rightMargin: 12
                                                spacing: 8

                                                MaterialSymbol {
                                                    text: fieldBox.modelData.icon
                                                    iconSize: 18
                                                    color: Appearance.colors.colOnSecondaryContainer
                                                }

                                                TextInput {
                                                    id: fieldInput
                                                    Layout.fillWidth: true
                                                    Layout.fillHeight: true
                                                    verticalAlignment: TextInput.AlignVCenter
                                                    clip: true
                                                    font.pixelSize: Appearance.font.pixelSize.small
                                                    font.family: Appearance.font.family.main
                                                    color: Appearance.colors.colOnSecondaryContainer
                                                    selectionColor: Appearance.colors.colPrimary
                                                    text: fieldBox.modelData.id === "name" ? Config.options.profile.displayName : Config.options.profile.avatarPath
                                                    onTextEdited: {
                                                        if (fieldBox.modelData.id === "name")
                                                            saveTimer.restart();
                                                    }
                                                    onEditingFinished: {
                                                        if (fieldBox.modelData.id === "folder" && fieldInput.text !== Config.options.profile.avatarPath)
                                                            Config.options.profile.avatarPath = root.expandPath(fieldInput.text);
                                                    }
                                                    Keys.onEscapePressed: {
                                                        focus = false;
                                                        root.pager.forceActiveFocus();
                                                    }

                                                    Timer {
                                                        id: saveTimer
                                                        interval: 800
                                                        onTriggered: Config.options.profile.displayName = fieldInput.text
                                                    }

                                                    StyledText {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        visible: fieldInput.text === "" && !fieldInput.activeFocus
                                                        text: fieldBox.modelData.placeholder
                                                        font.pixelSize: Appearance.font.pixelSize.small
                                                        color: Appearance.colors.colOnSecondaryContainer
                                                        opacity: 0.5
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                    StyledFlickable {
                                        id: homeAvatars
                                        anchors.fill: parent
                                        clip: true
                                        contentWidth: width
                                        contentHeight: avatarFlow.implicitHeight
                                        boundsBehavior: Flickable.StopAtBounds

                                        Flow {
                                            id: avatarFlow
                                            width: parent.width
                                            spacing: 8

                                            Repeater {
                                                model: root.avatarFolder !== "" ? avatarFolderModel : 0

                                                delegate: Item {
                                                    id: avatarCell
                                                    required property string fileName
                                                    required property string filePath

                                                    readonly property string cleanPath: FileUtils.trimFileProtocol(filePath)
                                                    readonly property bool selected: cleanPath === Config.options.profile.avatarPicture

                                                    width: 58
                                                    height: 58

                                                    Rectangle {
                                                        anchors.fill: parent
                                                        radius: avatarCell.selected ? Appearance.rounding.normal : width / 2
                                                        color: "transparent"
                                                        border.width: avatarCell.selected ? 3 : 0
                                                        border.color: Appearance.colors.colPrimary

                                                        Behavior on radius {
                                                            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                                                        }
                                                    }

                                                    Image {
                                                        id: cellImage
                                                        anchors.centerIn: parent
                                                        width: 48
                                                        height: 48
                                                        source: FileUtils.folderUrl(avatarCell.filePath)
                                                        fillMode: Image.PreserveAspectCrop
                                                        asynchronous: true
                                                        cache: true
                                                        sourceSize: Qt.size(96, 96)
                                                        layer.enabled: true
                                                        layer.effect: OpacityMask {
                                                            maskSource: Rectangle {
                                                                width: cellImage.width
                                                                height: cellImage.height
                                                                radius: avatarCell.selected ? Appearance.rounding.normal - 3 : width / 2
                                                            }
                                                        }
                                                    }

                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            const path = avatarCell.cleanPath;
                                                            Qt.callLater(() => { Config.options.profile.avatarPicture = path; });
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                    }
                                        StyledText {
                                            anchors.centerIn: parent
                                            visible: root.avatarFolder === "" || avatarFolderModel.count === 0
                                            width: parent.width - 20
                                            horizontalAlignment: Text.AlignHCenter
                                            wrapMode: Text.WordWrap
                                            text: Translation.tr("Set a folder with images to pick your avatar")
                                            font.pixelSize: Appearance.font.pixelSize.small
                                            color: Appearance.colors.colOnSecondaryContainer
                                            opacity: 0.6
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                DashboardCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: false
                    Layout.preferredHeight: infoGrid.implicitHeight + 24
                    Layout.maximumHeight: infoGrid.implicitHeight + 24
                    tint: Appearance.colors.colLayer1
                    outer: 4
                    pager: root.pager
                    staggerMs: root.staggerMs
                    animIndex: 1
                    travelX: -300
                    travelY: 200

                    GridLayout {
                        id: infoGrid
                        anchors.fill: parent
                        anchors.margins: 12
                        columns: 2
                        rowSpacing: 6
                        columnSpacing: 10

                        InfoTile {
                            Layout.fillWidth: true
                            Layout.columnSpan: 2
                            icon: "memory"
                            label: "CPU"
                            value: ResourceUsage.maxAvailableCpuString
                            accent: Appearance.colors.colTertiaryContainer
                            onAccent: Appearance.colors.colOnTertiaryContainer
                        }
                        InfoTile {
                            Layout.fillWidth: true
                            Layout.columnSpan: 2
                            icon: "computer"
                            label: Translation.tr("System")
                            value: SystemInfo.distroName
                            accent: Appearance.colors.colTertiaryContainer
                            onAccent: Appearance.colors.colOnTertiaryContainer
                        }
                        InfoTile {
                            Layout.fillWidth: true
                            icon: "deployed_code"
                            label: Platform.isWindows ? Translation.tr("Build") : Translation.tr("Desktop")
                            value: Platform.isWindows ? SystemInfo.windowsBuild : SystemInfo.desktopEnvironment
                            accent: Appearance.colors.colSecondaryContainer
                            onAccent: Appearance.colors.colOnSecondaryContainer
                        }
                        InfoTile {
                            Layout.fillWidth: true
                            icon: "developer_board"
                            label: Translation.tr("Memory")
                            value: ResourceUsage.maxAvailableMemoryString
                            accent: Appearance.colors.colSecondaryContainer
                            onAccent: Appearance.colors.colOnSecondaryContainer
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillHeight: true
                Layout.preferredWidth: (homeGrid.width - homeGrid.spacing * 2) / 3
                spacing: homeGrid.spacing

                DashboardCard {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.max(128, (homeGrid.height - 12) * 0.3)
                    tint: Appearance.colors.colTertiaryContainer
                    outer: 0
                    pager: root.pager
                    staggerMs: root.staggerMs
                    animIndex: 2
                    travelX: 0
                    travelY: -260

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            RippleButton {
                                id: updatesRefresh
                                implicitWidth: 52
                                implicitHeight: 52
                                buttonRadius: DashboardLook.iconRadius(18, width)
                                colBackground: DashboardLook.iconFill(Appearance.colors.colTertiary)
                                colBackgroundHover: DashboardLook.iconFill(Appearance.colors.colTertiary)
                                colRipple: Qt.rgba(1, 1, 1, 0.3)
                                downAction: () => {
                                    Updates.refresh();
                                    if (Platform.isWindows) SelfUpdate.refresh();
                                }
                                contentItem: Item {
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: updatesRefresh.hovered || Updates.checking ? "refresh" : Updates.count > 0 ? "system_update_alt" : "check_circle"
                                        iconSize: 28
                                        fill: 1
                                        color: DashboardLook.iconInk(Appearance.colors.colOnTertiary)
                                    }
                                }
                                StyledToolTip {
                                    text: Translation.tr("Check for updates")
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                StyledText {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: !Updates.available ? Translation.tr("Updates") : Updates.count > 0 ? Updates.count + " " + Translation.tr("updates available") : Translation.tr("System up to date")
                                    font.pixelSize: Appearance.font.pixelSize.larger
                                    font.weight: Font.DemiBold
                                    color: Appearance.colors.colOnTertiaryContainer
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: !Updates.available ? Translation.tr("Update check unavailable") : Updates.checking ? Translation.tr("Checking...") : Platform.isWindows ? "winget" : Translation.tr("Pacman + AUR")
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    color: Appearance.colors.colOnTertiaryContainer
                                    opacity: 0.75
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            RippleButton {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                implicitHeight: 38
                                buttonRadius: DashboardLook.radius(19)
                                colBackground: DashboardLook.action(Appearance.colors.colTertiary)
                                colBackgroundHover: DashboardLook.action(Appearance.colors.colTertiary)
                                colRipple: Qt.rgba(1, 1, 1, 0.3)
                                downAction: () => root.runSystemUpdate()
                                contentItem: Item {
                                    RowLayout {
                                        anchors.centerIn: parent
                                        width: Math.min(implicitWidth, parent.width)
                                        spacing: 6
                                        MaterialSymbol {
                                            text: "system_update_alt"
                                            iconSize: 18
                                            color: DashboardLook.onAction(Appearance.colors.colOnTertiary)
                                        }
                                        StyledText {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: Translation.tr("Update system")
                                            font.weight: Font.Medium
                                            color: DashboardLook.onAction(Appearance.colors.colOnTertiary)
                                        }
                                    }
                                }
                            }

                            RippleButton {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                visible: Platform.isWindows && (root.shellUpdateReady || root.shellUpdating)
                                implicitHeight: 38
                                buttonRadius: DashboardLook.radius(19)
                                colBackground: DashboardLook.veil(Qt.rgba(1, 1, 1, 0.12), 0.12)
                                colBackgroundHover: DashboardLook.veil(Qt.rgba(1, 1, 1, 0.22), 0.22)
                                downAction: () => {
                                    if (!root.shellUpdating) root.runShellUpdate();
                                }
                                contentItem: Item {
                                    RowLayout {
                                        anchors.centerIn: parent
                                        width: Math.min(implicitWidth, parent.width)
                                        spacing: 6
                                        MaterialSymbol {
                                            text: "deployed_code_update"
                                            iconSize: 18
                                            color: Appearance.colors.colOnTertiaryContainer
                                        }
                                        StyledText {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: root.shellUpdating ? Translation.tr("Updating…")
                                                : root.shellUpdateReady ? Translation.tr("Update shell")
                                                : SelfUpdate.checking ? Translation.tr("Checking...")
                                                : Translation.tr("Shell up to date")
                                            font.weight: Font.Medium
                                            color: Appearance.colors.colOnTertiaryContainer
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                DashboardCard {
                    id: calendarCard
                    readonly property bool roomy: height >= 330
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    tint: Appearance.colors.colLayer1
                    outer: 0
                    pager: root.pager
                    staggerMs: root.staggerMs
                    animIndex: 4
                    travelX: 0
                    travelY: 260

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 18
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            ColumnLayout {
                                visible: calendarCard.roomy
                                spacing: 0

                                StyledText {
                                    text: Translation.tr("Selected date")
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    color: DashboardLook.subtext(Appearance.colors.colSubtext)
                                }
                                StyledText {
                                    text: Qt.locale().toString(root.selectedDate, "ddd, d MMM")
                                    font.pixelSize: 28
                                    font.weight: Font.Medium
                                    color: Appearance.colors.colOnLayer1
                                }
                            }

                            Item { Layout.fillWidth: true }

                            RippleButton {
                                visible: !root.viewingCurrentMonth || !root.sameDay(root.selectedDate, root.now)
                                implicitHeight: 34
                                horizontalPadding: 16
                                buttonRadius: DashboardLook.radius(17)
                                colBackground: Appearance.colors.colPrimaryContainer
                                colBackgroundHover: Appearance.colors.colPrimaryContainer
                                downAction: () => {
                                    root.viewMonth = new Date(root.now.getFullYear(), root.now.getMonth(), 1);
                                    root.selectedDate = new Date();
                                }
                                contentItem: RowLayout {
                                    spacing: 6
                                    MaterialSymbol {
                                        text: "today"
                                        iconSize: 18
                                        color: Appearance.colors.colOnPrimaryContainer
                                    }
                                    StyledText {
                                        text: Translation.tr("Today")
                                        color: Appearance.colors.colOnPrimaryContainer
                                    }
                                }
                            }
                        }

                        Rectangle {
                            visible: calendarCard.roomy
                            Layout.fillWidth: true
                            implicitHeight: 1
                            color: Appearance.colors.colOutlineVariant
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            StyledText {
                                Layout.fillWidth: true
                                text: Qt.locale().toString(root.viewMonth, "MMMM yyyy")
                                font.pixelSize: Appearance.font.pixelSize.larger
                                font.weight: Font.Medium
                                color: Appearance.colors.colOnLayer1
                            }

                            Repeater {
                                model: [{ icon: "chevron_left", delta: -1 }, { icon: "chevron_right", delta: 1 }]

                                delegate: RippleButton {
                                    required property var modelData

                                    implicitWidth: 36
                                    implicitHeight: 36
                                    buttonRadius: DashboardLook.radius(18)
                                    colBackground: "transparent"
                                    colBackgroundHover: Appearance.colors.colLayer1Hover
                                    colRipple: Appearance.colors.colLayer1Active
                                    downAction: () => root.shiftMonth(modelData.delta)
                                    contentItem: Item {
                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            text: modelData.icon
                                            iconSize: 22
                                            color: Appearance.colors.colOnLayer1
                                        }
                                    }
                                }
                            }
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.topMargin: 4
                            Layout.bottomMargin: 4
                            columns: 7
                            rowSpacing: 4
                            columnSpacing: 2

                            Repeater {
                                model: 7

                                delegate: StyledText {
                                    required property int index
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: Qt.locale().dayName((root.firstDay + index) % 7, Locale.ShortFormat).charAt(0).toUpperCase()
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    font.weight: Font.Medium
                                    color: DashboardLook.subtext(Appearance.colors.colSubtext)
                                }
                            }

                            Repeater {
                                model: root.calendarRows * 7

                                delegate: Item {
                                    id: dayCell
                                    required property int index

                                    readonly property date cellDate: new Date(root.viewMonth.getFullYear(), root.viewMonth.getMonth(), 1 - root.viewOffset + index)
                                    readonly property bool inMonth: cellDate.getMonth() === root.viewMonth.getMonth()
                                    readonly property bool isToday: root.sameDay(cellDate, root.now)
                                    readonly property bool isSelected: root.sameDay(cellDate, root.selectedDate)
                                    readonly property bool isWeekend: cellDate.getDay() === 0 || cellDate.getDay() === 6

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.preferredHeight: 1

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: Math.min(parent.width, parent.height, 38)
                                        height: width
                                        radius: DashboardLook.styled && WidgetTheme.iconShape !== "circle" ? WidgetTheme.tileRadius(0) : width / 2
                                        visible: dayCell.inMonth
                                        color: dayCell.isSelected ? DashboardLook.selected(Appearance.colors.colPrimary)
                                            : dayMouse.containsMouse ? Appearance.colors.colLayer1Hover
                                            : "transparent"
                                        border.width: dayCell.isToday && !dayCell.isSelected ? 1.5 : 0
                                        border.color: DashboardLook.ink(Appearance.colors.colPrimary)

                                        Behavior on color {
                                            ColorAnimation { duration: 150 }
                                        }

                                        StyledText {
                                            anchors.centerIn: parent
                                            text: dayCell.cellDate.getDate()
                                            font.family: DashboardLook.device ? Appearance.font.family.main : defaultFont
                                            font.pixelSize: Appearance.font.pixelSize.small
                                            font.weight: dayCell.isSelected || dayCell.isToday ? Font.Bold : Font.Normal
                                            color: dayCell.isSelected ? DashboardLook.onSelected(Appearance.colors.colOnPrimary)
                                                : dayCell.isToday ? DashboardLook.ink(Appearance.colors.colPrimary)
                                                : dayCell.isWeekend ? (DashboardLook.styled ? DashboardLook.subtext(Appearance.colors.colSubtext) : Appearance.colors.colTertiary)
                                                : Appearance.colors.colOnLayer1
                                        }
                                    }

                                    MouseArea {
                                        id: dayMouse
                                        anchors.fill: parent
                                        enabled: dayCell.inMonth
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.selectedDate = dayCell.cellDate
                                    }
                                }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillHeight: true
                Layout.preferredWidth: (homeGrid.width - homeGrid.spacing * 2) / 3
                spacing: homeGrid.spacing

                DashboardCard {
                    id: clockCard
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 180
                    tint: Appearance.colors.colPrimaryContainer
                    outer: 2
                    pager: root.pager
                    staggerMs: root.staggerMs
                    animIndex: 3
                    travelX: 300
                    travelY: -120

                    Item {
                        anchors.fill: parent
                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: clockCard.width
                                height: clockCard.height
                                topLeftRadius: clockCard.topLeftRadius
                                topRightRadius: clockCard.topRightRadius
                                bottomLeftRadius: clockCard.bottomLeftRadius
                                bottomRightRadius: clockCard.bottomRightRadius
                            }
                        }

                        MaterialShape {
                            id: sunShape
                            visible: !DashboardLook.styled
                            shape: MaterialShape.Shape.Sunny
                            implicitSize: Math.min(clockCard.height * 0.95, 210)
                            color: Appearance.colors.colPrimary
                            anchors.right: parent.right
                            anchors.rightMargin: -sunShape.implicitSize * 0.35
                            anchors.top: parent.top
                            anchors.topMargin: -sunShape.implicitSize * 0.15
                        }

                        Loader {
                            readonly property real size: sunShape.implicitSize * 0.62
                            active: DashboardLook.styled && WidgetTheme.iconShape !== "glyph" && !DashboardLook.device
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.rightMargin: -size * 0.3
                            anchors.topMargin: -size * 0.3
                            width: size
                            height: size
                            sourceComponent: WidgetTheme.tileDecor === "dither" ? ditherSun : WidgetTheme.tileDecor === "tone" ? toneSun : plainSun

                            Component {
                                id: plainSun
                                Rectangle {
                                    radius: WidgetTheme.iconShape === "circle" ? width / 2 : DashboardLook.paneOuter
                                    color: WidgetTheme.accent
                                    gradient: DashboardLook.panes ? MainelTheme.jadeGradient : null
                                }
                            }

                            Component {
                                id: ditherSun
                                TintaDitherTile {}
                            }

                            Component {
                                id: toneSun
                                QuadrinhoTone {
                                    density: 60
                                }
                            }
                        }

                        ColumnLayout {
                            anchors.left: parent.left
                            anchors.right: sunShape.left
                            anchors.top: parent.top
                            anchors.margins: 16
                            spacing: 0

                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: Qt.locale().toString(DateTime.clock.date, "dddd MMMM d")
                                font.pixelSize: Appearance.font.pixelSize.normal
                                font.weight: Font.Medium
                                color: DashboardLook.ink(Appearance.colors.colPrimary)
                            }

                            AparelhoLcd {
                                visible: DashboardLook.device
                                Layout.topMargin: 6
                                text: DateTime.use12HourFormat ? DateTime.time.replace(/\s*[ap]\.?\s?m\.?\s*$/i, "") : DateTime.time
                                pixelSize: 40
                            }

                            StyledText {
                                visible: !DashboardLook.device
                                text: DateTime.use12HourFormat ? DateTime.time.replace(/\s*[ap]\.?\s?m\.?\s*$/i, "") : DateTime.time
                                color: Appearance.colors.colOnPrimaryContainer
                                font {
                                    pixelSize: 56
                                    weight: Config.options.background.widgets.clock.digital.font.weight
                                    family: Config.options.background.widgets.clock.digital.font.family
                                    variableAxes: ({
                                        "wdth": Config.options.background.widgets.clock.digital.font.width,
                                        "ROND": Config.options.background.widgets.clock.digital.font.roundness
                                    })
                                }
                            }

                            StyledText {
                                Layout.topMargin: -10
                                visible: DateTime.use12HourFormat && !DashboardLook.device
                                text: Qt.locale().toString(DateTime.clock.date, "AP")
                                font.pixelSize: Appearance.font.pixelSize.normal
                                font.weight: Font.Medium
                                color: DashboardLook.ink(Appearance.colors.colPrimary)
                            }
                        }

                        ColumnLayout {
                            anchors.left: parent.left
                            anchors.bottom: parent.bottom
                            anchors.margins: 16
                            spacing: 0

                            StyledText {
                                text: Weather.data.city || ""
                                font.pixelSize: Appearance.font.pixelSize.normal
                                font.weight: Font.DemiBold
                                color: Appearance.colors.colOnPrimaryContainer
                            }
                            StyledText {
                                text: Weather.data.description
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colOnPrimaryContainer
                                opacity: 0.75
                            }

                            RowLayout {
                                Layout.topMargin: 2
                                spacing: 8

                                MaterialSymbol {
                                    text: Icons.getWeatherIcon(Weather.data.wCode) ?? "cloud"
                                    iconSize: 30
                                    fill: 1
                                    color: DashboardLook.ink(Appearance.colors.colPrimary)
                                }
                                StyledText {
                                    text: Weather.data.temp || "--"
                                    font.pixelSize: 28
                                    font.weight: Font.DemiBold
                                    color: DashboardLook.ink(Appearance.colors.colPrimary)
                                }
                            }
                        }
                    }
                }

                DashboardCard {
                    Layout.fillWidth: true
                    id: tasksCard
                    property bool adding: false
                    Layout.fillHeight: true
                    Layout.minimumHeight: 120
                    Layout.preferredHeight: tasksContent.implicitHeight + 28
                    Layout.maximumHeight: tasksContent.implicitHeight + 28
                    tint: Appearance.colors.colSecondaryContainer
                    outer: 8
                    pager: root.pager
                    staggerMs: root.staggerMs
                    animIndex: 4
                    travelX: 300
                    travelY: 200

                    ColumnLayout {
                        id: tasksContent
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            DashboardIcon {
                                shape: MaterialShape.Shape.Clover4Leaf
                                text: root.pendingTasks === 0 && Todo.list.length > 0 ? "celebration" : "checklist"
                                iconSize: 26
                                fill: 1
                                padding: 11
                                color: DashboardLook.styled ? WidgetTheme.icon : Appearance.colors.colSecondary
                                colSymbol: DashboardLook.styled ? WidgetTheme.iconContent : Appearance.colors.colOnSecondary
                            }

                            ColumnLayout {
                                spacing: 0

                                StyledText {
                                    text: Translation.tr("Tasks")
                                    font.pixelSize: Appearance.font.pixelSize.larger
                                    font.weight: Font.DemiBold
                                    color: Appearance.colors.colOnSecondaryContainer
                                }
                                StyledText {
                                    text: Todo.list.length === 0 ? Translation.tr("Nothing to do")
                                        : root.pendingTasks === 0 ? Translation.tr("All done")
                                        : root.pendingTasks + " " + Translation.tr("left")
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    color: Appearance.colors.colOnSecondaryContainer
                                    opacity: 0.75
                                }
                            }

                            Item { Layout.fillWidth: true }

                            StyledText {
                                text: `${Todo.list.length - root.pendingTasks}/${Todo.list.length}`
                                font.pixelSize: Appearance.font.pixelSize.larger
                                font.weight: Font.Light
                                color: Appearance.colors.colOnSecondaryContainer
                            }

                            RippleButton {
                                implicitWidth: 32
                                implicitHeight: 32
                                buttonRadius: DashboardLook.radius(16)
                                colBackground: DashboardLook.action(Appearance.colors.colPrimary)
                                colBackgroundHover: DashboardLook.action(Appearance.colors.colPrimaryHover)
                                colRipple: Appearance.colors.colPrimaryActive
                                downAction: () => Qt.callLater(() => tasksCard.adding = true)
                                contentItem: Item {
                                    MaterialSymbol {
                                        anchors.centerIn: parent
                                        text: "add"
                                        iconSize: 20
                                        color: DashboardLook.onAction(Appearance.colors.colOnPrimary)
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 8
                            radius: DashboardLook.radius(4)
                            color: DashboardLook.veil(Qt.rgba(1, 1, 1, 0.12), 0.15)

                            Rectangle {
                                height: parent.height
                                radius: DashboardLook.radius(4)
                                color: DashboardLook.ink(Appearance.colors.colSecondary)
                                width: Todo.list.length === 0 ? 0 : parent.width * (Todo.list.length - root.pendingTasks) / Todo.list.length

                                Behavior on width {
                                    NumberAnimation { duration: 350; easing.type: Easing.OutCubic }
                                }
                            }
                        }

                        StyledListView {
                            id: homeTodos
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 40
                            Layout.preferredHeight: 3 * 40 + 2 * 6
                            clip: true
                            spacing: 6
                            animateAppearance: false
                            model: Todo.list.map((t, i) => ({ content: t.content, done: t.done, origIndex: i }))

                            delegate: RippleButton {
                                required property var modelData

                                width: ListView.view.width
                                implicitHeight: 40
                                buttonRadius: DashboardLook.radius(20)
                                colBackground: DashboardLook.veil(Qt.rgba(1, 1, 1, modelData.done ? 0.05 : 0.1), modelData.done ? 0.05 : 0.1)
                                colBackgroundHover: DashboardLook.veil(Qt.rgba(1, 1, 1, 0.18), 0.18)
                                colRipple: Qt.rgba(1, 1, 1, 0.3)
                                downAction: () => {
                                    const index = modelData.origIndex;
                                    const done = modelData.done;
                                    Qt.callLater(() => {
                                        if (done) Todo.markUnfinished(index);
                                        else Todo.markDone(index);
                                    });
                                }
                                altAction: () => {
                                    const index = modelData.origIndex;
                                    Qt.callLater(() => Todo.deleteItem(index));
                                }
                                contentItem: RowLayout {
                                    spacing: 10

                                    Rectangle {
                                        Layout.leftMargin: 4
                                        implicitWidth: 24
                                        implicitHeight: 24
                                        radius: DashboardLook.iconRadius(12, width)
                                        color: modelData.done ? DashboardLook.iconFill(Appearance.colors.colSecondary) : "transparent"
                                        border.width: modelData.done ? 0 : 2
                                        border.color: Appearance.colors.colOnSecondaryContainer

                                        MaterialSymbol {
                                            anchors.centerIn: parent
                                            visible: modelData.done
                                            text: "check"
                                            iconSize: 16
                                            color: DashboardLook.iconInk(Appearance.colors.colOnSecondary)
                                        }
                                    }
                                    StyledText {
                                        Layout.fillWidth: true
                                        text: modelData.content
                                        font.pixelSize: Appearance.font.pixelSize.small
                                        font.strikeout: modelData.done
                                        color: Appearance.colors.colOnSecondaryContainer
                                        opacity: modelData.done ? 0.5 : 1
                                        elide: Text.ElideRight
                                    }
                                    RippleButton {
                                        implicitWidth: 28
                                        implicitHeight: 28
                                        buttonRadius: DashboardLook.radius(14)
                                        Layout.rightMargin: 6
                                        colBackground: "transparent"
                                        colBackgroundHover: Qt.rgba(1, 1, 1, 0.2)
                                        colRipple: Qt.rgba(1, 1, 1, 0.3)
                                        downAction: () => {
                                            const index = modelData.origIndex;
                                            Qt.callLater(() => Todo.deleteItem(index));
                                        }
                                        contentItem: Item {
                                            MaterialSymbol {
                                                anchors.centerIn: parent
                                                text: "close"
                                                iconSize: 18
                                                color: Appearance.colors.colOnSecondaryContainer
                                                opacity: 0.6
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Item {
                        id: addOverlay
                        anchors.fill: parent
                        visible: opacity > 0
                        opacity: tasksCard.adding ? 1 : 0

                        Behavior on opacity {
                            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                        }

                        onVisibleChanged: {
                            if (visible) todoInput.forceActiveFocus();
                            else todoInput.text = "";
                        }

                        function submit() {
                            if (todoInput.text.length === 0) return;
                            const text = todoInput.text;
                            tasksCard.adding = false;
                            Qt.callLater(() => Todo.addTask(text));
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: tasksCard.cardRadius
                            color: Appearance.colors.colScrim
                            MouseArea {
                                anchors.fill: parent
                                onClicked: tasksCard.adding = false
                            }
                        }

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.margins: 14
                            implicitHeight: addColumn.implicitHeight
                            height: implicitHeight
                            radius: DashboardLook.radius(Appearance.rounding.normal)
                            color: Appearance.m3colors.m3surfaceContainerHigh

                            ColumnLayout {
                                id: addColumn
                                anchors.left: parent.left
                                anchors.right: parent.right
                                spacing: 14

                                StyledText {
                                    Layout.topMargin: 16
                                    Layout.leftMargin: 16
                                    text: Translation.tr("Add task")
                                    font.pixelSize: Appearance.font.pixelSize.larger
                                    color: Appearance.m3colors.m3onSurface
                                }

                                TextField {
                                    id: todoInput
                                    ContextMenu.menu: StyledTextEditMenu { editor: todoInput }
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 16
                                    Layout.rightMargin: 16
                                    padding: 10
                                    color: Appearance.m3colors.m3onSurface
                                    renderType: Text.NativeRendering
                                    selectedTextColor: Appearance.m3colors.m3onSecondaryContainer
                                    selectionColor: Appearance.colors.colSecondaryContainer
                                    placeholderText: Translation.tr("Task description")
                                    placeholderTextColor: Appearance.m3colors.m3outline
                                    onAccepted: addOverlay.submit()
                                    Keys.onEscapePressed: event => {
                                        tasksCard.adding = false;
                                        event.accepted = true;
                                    }

                                    background: Rectangle {
                                        radius: Appearance.rounding.verysmall
                                        border.width: 2
                                        border.color: todoInput.activeFocus ? Appearance.colors.colPrimary : Appearance.m3colors.m3outline
                                        color: "transparent"
                                    }

                                    cursorDelegate: Rectangle {
                                        width: 1
                                        color: Appearance.colors.colPrimary
                                        radius: 1
                                    }
                                }

                                RowLayout {
                                    Layout.bottomMargin: 16
                                    Layout.leftMargin: 16
                                    Layout.rightMargin: 16
                                    Layout.alignment: Qt.AlignRight
                                    spacing: 5

                                    DialogButton {
                                        buttonText: Translation.tr("Cancel")
                                        onClicked: tasksCard.adding = false
                                    }
                                    DialogButton {
                                        buttonText: Translation.tr("Add")
                                        enabled: todoInput.text.length > 0
                                        onClicked: addOverlay.submit()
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
