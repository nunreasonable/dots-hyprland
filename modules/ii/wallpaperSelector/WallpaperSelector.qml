import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root

    Loader {
        id: wallpaperSelectorLoader
        property bool kept: false
        active: GlobalStates.wallpaperSelectorOpen || (Platform.isWindows && wallpaperSelectorLoader.kept)
        onLoaded: wallpaperSelectorLoader.kept = true

        Connections {
            target: GlobalStates
            function onWallpaperSelectorOpenChanged() {
                if (GlobalStates.wallpaperSelectorOpen)
                    releaseTimer.stop();
                else if (Platform.isWindows && wallpaperSelectorLoader.kept)
                    releaseTimer.restart();
            }
        }

        Timer {
            id: releaseTimer
            interval: 120000
            onTriggered: {
                wallpaperSelectorLoader.kept = false;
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
            visible: GlobalStates.wallpaperSelectorOpen
            readonly property HyprlandMonitor monitor: Hyprland.monitorFor(panelWindow.screen)
            property bool monitorIsFocused: (Hyprland.focusedMonitor?.id == monitor?.id)

            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:wallpaperSelector"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            color: "transparent"

            readonly property bool fan: Config.options.wallpaperSelector.style === "fan"
            readonly property bool carousel: Config.options.wallpaperSelector.style === "carousel" || panelWindow.fan
            readonly property real screenHeight: panelWindow.screen?.height ?? Appearance.sizes.wallpaperSelectorHeight
            readonly property real carouselHeight: panelWindow.fan ? panelWindow.screenHeight : Math.round(Math.min(520, panelWindow.screenHeight * 0.45))

            anchors.top: true
            anchors.left: panelWindow.carousel
            anchors.right: panelWindow.carousel
            margins {
                top: panelWindow.carousel ? Math.round((panelWindow.screenHeight - panelWindow.carouselHeight) / 2)
                    : Config?.options.bar.vertical ? Appearance.sizes.hyprlandGapsOut : Appearance.sizes.barHeight + Appearance.sizes.hyprlandGapsOut
            }

            mask: Region {
                item: content
            }

            implicitHeight: panelWindow.carousel ? panelWindow.carouselHeight : Math.min(Appearance.sizes.wallpaperSelectorHeight, (panelWindow.screen?.height ?? Appearance.sizes.wallpaperSelectorHeight) - panelWindow.margins.top - Appearance.sizes.hyprlandGapsOut - BarLayouts.nativeTaskbarZone)
            implicitWidth: Math.min(Appearance.sizes.wallpaperSelectorWidth, (panelWindow.screen?.width ?? Appearance.sizes.wallpaperSelectorWidth) - 2 * Appearance.sizes.hyprlandGapsOut)

            Component.onCompleted: {
                if (panelWindow.visible)
                    GlobalFocusGrab.addDismissable(panelWindow);
            }
            Component.onDestruction: {
                GlobalFocusGrab.removeDismissable(panelWindow);
            }
            onVisibleChanged: {
                if (panelWindow.visible)
                    GlobalFocusGrab.addDismissable(panelWindow);
                else
                    GlobalFocusGrab.removeDismissable(panelWindow);
            }
            Connections {
                target: GlobalFocusGrab
                function onDismissed() {
                    GlobalStates.wallpaperSelectorOpen = false;
                }
            }

            Loader {
                id: content
                anchors.fill: parent
                focus: true
                sourceComponent: panelWindow.carousel ? carouselComponent : gridComponent
            }

            Component {
                id: gridComponent
                WallpaperSelectorContent {
                    shown: GlobalStates.wallpaperSelectorOpen
                }
            }

            Component {
                id: carouselComponent
                WallpaperCarousel {
                    shown: GlobalStates.wallpaperSelectorOpen
                    fan: panelWindow.fan
                }
            }
        }
    }

    function toggleWallpaperSelector() {
        if (Config.options.wallpaperSelector.useSystemFileDialog) {
            Wallpapers.openFallbackPicker(Appearance.m3colors.darkmode);
            return;
        }
        GlobalStates.wallpaperSelectorOpen = !GlobalStates.wallpaperSelectorOpen
    }

    IpcHandler {
        target: "wallpaperSelector"

        function toggle(): void {
            root.toggleWallpaperSelector();
        }

        function random(): void {
            Wallpapers.randomFromCurrentFolder();
        }

        function openFor(target: string): void {
            GlobalStates.wallpaperSelectorTarget = target === "lockWall" ? "lockWall" : "wallpaper";
            GlobalStates.wallpaperSelectorOpen = true;
        }
    }

    GlobalShortcut {
        name: "wallpaperSelectorToggle"
        description: "Toggle wallpaper selector"
        onPressed: {
            root.toggleWallpaperSelector();
        }
    }

    GlobalShortcut {
        name: "wallpaperSelectorRandom"
        description: "Select random wallpaper in current folder"
        onPressed: {
            Wallpapers.randomFromCurrentFolder();
        }
    }
}
