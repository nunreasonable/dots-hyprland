pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    property bool visible: false
    readonly property MprisPlayer activePlayer: MprisController.activePlayer
    readonly property var realPlayers: MprisController.players
    readonly property var meaningfulPlayers: {
        const preferred = (Config.options.bar.media.preferredPlayer ?? "").trim().toLowerCase();
        if (preferred.length === 0)
            return filterDuplicatePlayers(realPlayers);
        const filtered = realPlayers.filter(p => (p.identity ?? "").toLowerCase().includes(preferred) || (p.desktopEntry ?? "").toLowerCase().includes(preferred));
        return filterDuplicatePlayers(filtered.length > 0 ? filtered : realPlayers);
    }
    readonly property bool pinned: Config.options.bar.media.alwaysVisible
    readonly property real osdWidth: Appearance.sizes.osdWidth
    readonly property real widgetWidth: Appearance.sizes.mediaControlsWidth
    readonly property real widgetHeight: Appearance.sizes.mediaControlsHeight
    property real popupRounding: Appearance.rounding.screenRounding - Appearance.sizes.hyprlandGapsOut + 1

    function filterDuplicatePlayers(players) {
        let filtered = [];
        let used = new Set();

        for (let i = 0; i < players.length; ++i) {
            if (used.has(i))
                continue;
            let p1 = players[i];
            let group = [i];

            // Find duplicates by trackTitle prefix
            for (let j = i + 1; j < players.length; ++j) {
                let p2 = players[j];
                if (p1.trackTitle && p2.trackTitle && (p1.trackTitle.includes(p2.trackTitle) || p2.trackTitle.includes(p1.trackTitle)) || (p1.position - p2.position <= 2 && p1.length - p2.length <= 2)) {
                    group.push(j);
                }
            }

            // Pick the one with non-empty trackArtUrl, or fallback to the first
            let chosenIdx = group.find(idx => players[idx].trackArtUrl && players[idx].trackArtUrl.length > 0);
            if (chosenIdx === undefined)
                chosenIdx = group[0];

            filtered.push(players[chosenIdx]);
            group.forEach(idx => used.add(idx));
        }
        return filtered;
    }

    Loader {
        id: mediaControlsLoader
        property bool kept: false
        active: GlobalStates.mediaControlsOpen || (Platform.isWindows && mediaControlsLoader.kept)
        onLoaded: mediaControlsLoader.kept = true

        Connections {
            target: GlobalStates
            function onMediaControlsOpenChanged() {
                if (GlobalStates.mediaControlsOpen)
                    releaseTimer.stop();
                else if (Platform.isWindows && mediaControlsLoader.kept)
                    releaseTimer.restart();
            }
        }

        Timer {
            id: releaseTimer
            interval: 120000
            onTriggered: {
                mediaControlsLoader.kept = false;
                gcTimer.restart();
            }
        }

        Timer {
            id: gcTimer
            interval: 2000
            onTriggered: gc()
        }

        sourceComponent: PanelWindow {
            id: panelWindow
            visible: GlobalStates.mediaControlsOpen

            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            implicitWidth: root.widgetWidth
            implicitHeight: playerColumnLayout.implicitHeight
            color: "transparent"
            readonly property bool followsWidget: !Config.options.bar.vertical
                && GlobalStates.mediaControlsAnchorX >= 0
                && GlobalStates.mediaControlsAnchorScreen === (panelWindow.screen?.name ?? "")
            WlrLayershell.namespace: "quickshell:mediaControls"
            WlrLayershell.keyboardFocus: GlobalStates.mediaControlsOpen && !root.pinned ? (Platform.isWindows ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand) : WlrKeyboardFocus.None

            anchors {
                top: !Config.options.bar.bottom || Config.options.bar.vertical
                bottom: Config.options.bar.bottom && !Config.options.bar.vertical
                left: !(Config.options.bar.vertical && Config.options.bar.bottom)
                right: Config.options.bar.vertical && Config.options.bar.bottom
            }
            margins {
                top: Config.options.bar.vertical ? ((panelWindow.screen.height / 2) - widgetHeight * 1.5) : Appearance.sizes.barHeight
                bottom: Appearance.sizes.barHeight
                left: {
                    if (Config.options.bar.vertical)
                        return Appearance.sizes.barHeight;
                    const screenWidth = panelWindow.screen?.width ?? 0;
                    if (!panelWindow.followsWidget)
                        return (screenWidth / 2) - (osdWidth / 2) - widgetWidth;
                    return Math.round(Math.max(0, Math.min(screenWidth - widgetWidth, GlobalStates.mediaControlsAnchorX - widgetWidth / 2)));
                }
                right: Appearance.sizes.barHeight
            }

            mask: Region {
                item: playerColumnLayout
            }

            function updateDismissable() {
                if (panelWindow.visible && !root.pinned)
                    GlobalFocusGrab.addDismissable(panelWindow);
                else
                    GlobalFocusGrab.removeDismissable(panelWindow);
            }
            Component.onCompleted: panelWindow.updateDismissable()
            Component.onDestruction: {
                GlobalFocusGrab.removeDismissable(panelWindow);
            }
            onVisibleChanged: panelWindow.updateDismissable()
            Connections {
                target: root
                function onPinnedChanged() {
                    panelWindow.updateDismissable();
                }
            }
            Connections {
                target: GlobalFocusGrab
                function onDismissed() {
                    if (!root.pinned)
                        GlobalStates.mediaControlsOpen = false;
                }
            }

            ColumnLayout {
                id: playerColumnLayout
                anchors.fill: parent
                spacing: -Appearance.sizes.elevationMargin // Shadow overlap okay
                focus: true
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        GlobalStates.mediaControlsOpen = false;
                        event.accepted = true;
                    }
                }

                Repeater {
                    model: ScriptModel {
                        values: root.meaningfulPlayers
                    }
                    delegate: PlayerControl {
                        required property MprisPlayer modelData
                        player: modelData
                        shown: GlobalStates.mediaControlsOpen
                        visualizerPoints: AudioSpectrum.points
                        implicitWidth: root.widgetWidth
                        implicitHeight: root.widgetHeight + (lyricsShown ? lyricsHeight : 0)
                        radius: root.popupRounding
                    }
                }

                Item {
                    // No player placeholder
                    Layout.alignment: {
                        if (panelWindow.followsWidget)
                            return Qt.AlignHCenter;
                        if (panelWindow.anchors.left)
                            return Qt.AlignLeft;
                        if (panelWindow.anchors.right)
                            return Qt.AlignRight;
                        return Qt.AlignHCenter;
                    }
                    Layout.leftMargin: Appearance.sizes.hyprlandGapsOut
                    Layout.rightMargin: Appearance.sizes.hyprlandGapsOut
                    visible: root.meaningfulPlayers.length === 0
                    implicitWidth: placeholderBackground.implicitWidth + Appearance.sizes.elevationMargin
                    implicitHeight: placeholderBackground.implicitHeight + Appearance.sizes.elevationMargin

                    StyledRectangularShadow {
                        target: placeholderBackground
                    }

                    Rectangle {
                        id: placeholderBackground
                        anchors.centerIn: parent
                        color: Appearance.colors.colLayer0
                        radius: root.popupRounding
                        property real padding: 20
                        implicitWidth: placeholderLayout.implicitWidth + padding * 2
                        implicitHeight: placeholderLayout.implicitHeight + padding * 2

                        ColumnLayout {
                            id: placeholderLayout
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, root.widgetWidth - placeholderBackground.padding * 2)

                            StyledText {
                                text: Translation.tr("No active player")
                                font.pixelSize: Appearance.font.pixelSize.large
                            }
                            StyledText {
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap
                                color: Appearance.colors.colSubtext
                                text: Translation.tr("Make sure your player has MPRIS support\nor try turning off duplicate player filtering")
                                font.pixelSize: Appearance.font.pixelSize.small
                            }
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "mediaControls"

        function toggle(): void {
            GlobalStates.mediaControlsOpen = !GlobalStates.mediaControlsOpen;
            if (GlobalStates.mediaControlsOpen)
                Notifications.timeoutAll();
        }

        function close(): void {
            GlobalStates.mediaControlsOpen = false;
        }

        function open(): void {
            GlobalStates.mediaControlsOpen = true;
            Notifications.timeoutAll();
        }
    }

    GlobalShortcut {
        name: "mediaControlsToggle"
        description: "Toggles media controls on press"

        onPressed: {
            GlobalStates.mediaControlsOpen = !GlobalStates.mediaControlsOpen;
        }
    }
    GlobalShortcut {
        name: "mediaControlsOpen"
        description: "Opens media controls on press"

        onPressed: {
            GlobalStates.mediaControlsOpen = true;
        }
    }
    GlobalShortcut {
        name: "mediaControlsClose"
        description: "Closes media controls on press"

        onPressed: {
            GlobalStates.mediaControlsOpen = false;
        }
    }
}
