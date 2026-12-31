import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions as CF
import qs.modules.settings.search
import qs.modules.settingsPc.dashboard

Item {
    id: root
    property real contentPadding: 8
    property bool asynchronousFirstPage: true
    property int currentPage: 0
    readonly property bool lookReady: Config.ready && MaterialThemeLoader.ready && Translation.ready
    property bool ready: false
    readonly property bool pageShown: pageArea.shownPage !== -1
    readonly property list<url> pageSources: root.pageList.map(page => Qt.resolvedUrl(page.file))
    readonly property var pages: root.pageList
    readonly property var pageList: [
        {
            name: Translation.tr("Quick"),
            file: "QuickConfig.qml",
            icon: "instant_mix"
        },
        {
            name: Translation.tr("General"),
            file: "GeneralConfig.qml",
            icon: "browse"
        },
        {
            name: Translation.tr("Bar"),
            file: "BarConfig.qml",
            icon: "toast",
            iconRotation: 180
        },
        {
            name: Translation.tr("Background"),
            file: "BackgroundConfig.qml",
            icon: "texture"
        },
        {
            name: Translation.tr("Interface"),
            file: "InterfaceConfig.qml",
            icon: "bottom_app_bar"
        },
        {
            name: Translation.tr("Services"),
            file: "ServicesConfig.qml",
            icon: "settings"
        },
        ...(Platform.isWindows ? [{
            name: Translation.tr("System"),
            file: "SystemConfig.qml",
            icon: "computer"
        }] : []),
        {
            name: Translation.tr("Advanced"),
            file: "AdvancedConfig.qml",
            icon: "construction"
        },
        {
            name: Translation.tr("About"),
            file: "About.qml",
            icon: "info"
        }
    ]

    signal closeRequested
    property bool windowControls: false
    readonly property bool searching: searchField.text.trim() !== ""
    readonly property var groupNames: ({ [Translation.tr("Desktop")]: Translation.tr("Background") })

    function openEntry(entry) {
        const group = root.groupNames[entry.group] ?? entry.group;
        const places = [];
        for (let i = 0; i < pageRepeater.count; i++) {
            const place = pageRepeater.itemAt(i)?.item?.locate?.(entry.title, entry.section);
            const samePage = root.pages[i].name === group;
            if (place && (place.score >= 4 || samePage))
                places.push({ index: i, item: place.item, score: place.score + (samePage ? 1 : 0) });
        }
        places.sort((a, b) => b.score - a.score);
        const fallback = root.pages.findIndex(page => page.name === group);
        const target = places[0] ?? { index: fallback >= 0 ? fallback : 0, item: null };
        searchField.text = "";
        navRail.forceActiveFocus();
        root.currentPage = target.index;
        if (target.item)
            pageRepeater.itemAt(target.index).item.show(target.item);
    }

    Binding on ready {
        when: root.lookReady
        value: true
        restoreMode: Binding.RestoreNone
    }

    Timer {
        interval: 1500
        running: Config.ready && !root.ready
        onTriggered: root.ready = true
    }

    onCurrentPageChanged: pageArea.switchPage()

    ColumnLayout {
        anchors {
            fill: parent
            margins: root.contentPadding
        }

        Keys.onPressed: event => {
            if (event.modifiers === Qt.ControlModifier) {
                if (event.key === Qt.Key_PageDown) {
                    root.currentPage = Math.min(root.currentPage + 1, root.pageSources.length - 1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_PageUp) {
                    root.currentPage = Math.max(root.currentPage - 1, 0);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Tab) {
                    root.currentPage = (root.currentPage + 1) % root.pageSources.length;
                    event.accepted = true;
                } else if (event.key === Qt.Key_Backtab) {
                    root.currentPage = (root.currentPage - 1 + root.pageSources.length) % root.pageSources.length;
                    event.accepted = true;
                }
            }
        }

        Item {
            visible: Config.options?.windows.showTitlebar
            Layout.fillWidth: true
            Layout.fillHeight: false
            implicitHeight: Math.max(titleText.implicitHeight, windowControlsRow.implicitHeight)
            StyledText {
                id: titleText
                anchors {
                    left: Config.options.windows.centerTitle ? undefined : parent.left
                    horizontalCenter: Config.options.windows.centerTitle ? parent.horizontalCenter : undefined
                    verticalCenter: parent.verticalCenter
                    leftMargin: 12
                }
                color: Appearance.colors.colOnLayer0
                text: Translation.tr("Settings")
                font {
                    family: Appearance.font.family.title
                    pixelSize: Appearance.font.pixelSize.title
                    variableAxes: Appearance.font.variableAxes.title
                }
            }
            MouseArea {
                anchors.fill: parent
                visible: root.windowControls
                acceptedButtons: Qt.LeftButton
                onPressed: root.Window.window?.startSystemMove()
                onDoubleClicked: {
                    const backingWindow = root.Window.window;
                    if (!backingWindow) return;
                    if (backingWindow.visibility === Window.Maximized) backingWindow.showNormal();
                    else backingWindow.showMaximized();
                }
            }
            RowLayout {
                id: windowControlsRow
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                RippleButton {
                    visible: root.windowControls
                    buttonRadius: Appearance.rounding.full
                    implicitWidth: 35
                    implicitHeight: 35
                    onClicked: root.Window.window?.showMinimized()
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        horizontalAlignment: Text.AlignHCenter
                        text: "minimize"
                        iconSize: 20
                    }
                }
                RippleButton {
                    visible: root.windowControls
                    buttonRadius: Appearance.rounding.full
                    implicitWidth: 35
                    implicitHeight: 35
                    onClicked: {
                        const backingWindow = root.Window.window;
                        if (!backingWindow) return;
                        if (backingWindow.visibility === Window.Maximized) backingWindow.showNormal();
                        else backingWindow.showMaximized();
                    }
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        horizontalAlignment: Text.AlignHCenter
                        text: root.Window.window?.visibility === Window.Maximized ? "filter_none" : "crop_square"
                        iconSize: 20
                    }
                }
                RippleButton {
                    buttonRadius: Appearance.rounding.full
                    implicitWidth: 35
                    implicitHeight: 35
                    onClicked: root.closeRequested()
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        horizontalAlignment: Text.AlignHCenter
                        text: "close"
                        iconSize: 20
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: root.contentPadding
            Item {
                id: navRailWrapper
                Layout.fillHeight: true
                Layout.margins: 5
                implicitWidth: navRail.expanded ? 150 : fab.baseSize
                Behavior on implicitWidth {
                    NumberAnimation {
                        alwaysRunToEnd: true
                        duration: Appearance.animation.elementMoveFast.duration
                        easing.type: Appearance.animation.elementMoveFast.type
                        easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
                    }
                }
                NavigationRail {
                    id: navRail
                    anchors {
                        left: parent.left
                        top: parent.top
                        bottom: parent.bottom
                    }
                    spacing: 10
                    expanded: root.width > 900

                    NavigationRailExpandButton {
                        focus: root.visible
                    }

                    FloatingActionButton {
                        id: fab
                        property bool justCopied: false
                        iconText: justCopied ? "check" : "edit"
                        buttonText: justCopied ? Translation.tr("Path copied") : Translation.tr("Config file")
                        expanded: navRail.expanded
                        downAction: () => {
                            Qt.openUrlExternally(`${Directories.config}/illogical-impulse/config.json`);
                        }
                        altAction: () => {
                            Quickshell.clipboardText = CF.FileUtils.trimFileProtocol(`${Directories.config}/illogical-impulse/config.json`);
                            fab.justCopied = true;
                            revertTextTimer.restart();
                        }

                        Timer {
                            id: revertTextTimer
                            interval: 1500
                            onTriggered: {
                                fab.justCopied = false;
                            }
                        }

                        StyledToolTip {
                            text: Translation.tr("Open the shell config file\nAlternatively right-click to copy path")
                        }
                    }

                    NavigationRailTabArray {
                        currentIndex: root.currentPage
                        expanded: navRail.expanded
                        Repeater {
                            model: root.ready ? root.pages : []
                            NavigationRailButton {
                                required property var index
                                required property var modelData
                                toggled: root.currentPage === index
                                onPressed: {
                                    searchField.text = "";
                                    root.currentPage = index;
                                }
                                expanded: navRail.expanded
                                buttonIcon: modelData.icon
                                buttonIconRotation: modelData.iconRotation || 0
                                buttonText: modelData.name
                                showToggledHighlight: false
                            }
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: root.contentPadding

                SettingsSearchField {
                    id: searchField
                    Layout.fillWidth: true
                    Layout.maximumWidth: 640
                    Layout.alignment: Qt.AlignHCenter
                    onMoved: step => searchResults.item?.moveSelection(step)
                    onAccepted: searchResults.item?.activate()
                    onDismissed: navRail.forceActiveFocus()
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: Appearance.m3colors.m3surfaceContainerLow
                    radius: PanelTheme.cardRadius(Appearance.rounding.windowRounding - root.contentPadding)
                    border.width: PanelTheme.cardBorderWidth
                    border.color: PanelTheme.cardBorderColor

                    Loader {
                        id: searchResults
                        anchors.fill: parent
                        anchors.margins: 12
                        active: root.searching
                        sourceComponent: SettingsSearchResults {
                            catalog: DashboardSettingsCatalog {}
                            query: searchField.text
                            groupNames: root.groupNames
                            onOpened: entry => root.openEntry(entry)
                        }
                    }

                    Item {
                        id: pageArea
                        visible: !root.searching
                        property int shownPage: -1
                        property bool pageHidden: true

                        function showPending() {
                            if (fadeOut.running || !pageArea.pageHidden)
                                return;
                            const loader = pageRepeater.itemAt(root.currentPage);
                            if (!loader || loader.status !== Loader.Ready)
                                return;
                            const first = pageArea.shownPage === -1;
                            pageArea.shownPage = root.currentPage;
                            pageArea.pageHidden = false;
                            if (first) {
                                pageArea.opacity = 1;
                                pageArea.anchors.topMargin = 0;
                                preloadTimer.start();
                            } else {
                                fadeIn.restart();
                            }
                        }

                        function switchPage() {
                            if (pageArea.shownPage === root.currentPage && !pageArea.pageHidden)
                                return;
                            fadeIn.stop();
                            pageArea.pageHidden = true;
                            if (pageArea.shownPage === -1) {
                                pageArea.showPending();
                                return;
                            }
                            fadeOut.restart();
                        }

                        anchors.fill: parent
                        opacity: 0

                        Repeater {
                            id: pageRepeater
                            model: root.pageSources.length
                            delegate: Loader {
                                id: pageLoader
                                required property int index
                                property bool visited: false
                                anchors.fill: parent
                                visible: index === pageArea.shownPage
                                asynchronous: index !== 0 || root.asynchronousFirstPage
                                active: root.ready && visited
                                source: root.pageSources[index]
                                onLoaded: pageArea.showPending()

                                Binding on visited {
                                    when: pageLoader.index === root.currentPage
                                    value: true
                                    restoreMode: Binding.RestoreNone
                                }
                            }
                        }

                        Timer {
                            id: preloadTimer
                            interval: 300
                            onTriggered: {
                                for (let i = 0; i < pageRepeater.count; i++) {
                                    const loader = pageRepeater.itemAt(i);
                                    if (!loader)
                                        continue;
                                    if (loader.status === Loader.Loading) {
                                        preloadTimer.restart();
                                        return;
                                    }
                                    if (!loader.visited) {
                                        loader.visited = true;
                                        preloadTimer.restart();
                                        return;
                                    }
                                }
                            }
                        }

                        NumberAnimation {
                            id: fadeOut
                            target: pageArea
                            property: "opacity"
                            to: 0
                            duration: 100
                            easing.type: Appearance.animation.elementMoveExit.type
                            easing.bezierCurve: Appearance.animationCurves.emphasizedFirstHalf
                            onFinished: pageArea.showPending()
                        }

                        ParallelAnimation {
                            id: fadeIn
                            NumberAnimation {
                                target: pageArea
                                property: "opacity"
                                from: 0
                                to: 1
                                duration: 200
                                easing.type: Appearance.animation.elementMoveEnter.type
                                easing.bezierCurve: Appearance.animationCurves.emphasizedLastHalf
                            }
                            NumberAnimation {
                                target: pageArea
                                property: "anchors.topMargin"
                                from: 20
                                to: 0
                                duration: 200
                                easing.type: Appearance.animation.elementMoveEnter.type
                                easing.bezierCurve: Appearance.animationCurves.emphasizedLastHalf
                            }
                        }
                    }
                }
            }
        }
    }
}
