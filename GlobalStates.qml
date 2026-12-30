import qs.modules.common
import qs.services
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
pragma Singleton
pragma ComponentBehavior: Bound

Singleton {
    id: root
    property bool barOpen: true
    property bool claudePanelOpen: false
    property bool colorPickerOpen: false
    property string colorPickerAction: "copy"
    property bool crosshairOpen: false
    property int dashboardPage: 0
    property string dashboardGroup: ""
    property bool desktopMenuOpen: false
    property var desktopMenuScreen: null
    property real desktopMenuX: 0
    property real desktopMenuY: 0
    property bool dropoverOpen: false
    property bool equalizerOpen: false
    property var dropoverScreen: null
    property real dropoverX: 0
    property real dropoverY: 0
    property bool sidebarLeftOpen: false
    readonly property bool sidebarLeftHasContent: Config.options.policies.ai !== 0
        || Config.options.policies.weeb !== 0
        || Config.options.sidebar.translator.enable
        || Config.options.sidebar.media.enable
    onSidebarLeftOpenChanged: if (sidebarLeftOpen && !sidebarLeftHasContent) sidebarLeftOpen = false
    property bool sidebarRightOpen: false
    property bool mediaControlsOpen: false
    property string mediaControlsAnchorScreen: ""
    property real mediaControlsAnchorX: -1
    property bool keybindsEditorOpen: false
    property bool nowPlayingShown: false
    property var nowPlayingSources: ({})
    signal nowPlayingSourceRequested()
    signal nowPlayingPositionRequested()
    property bool osdBrightnessOpen: false
    property bool osdVolumeOpen: false
    property bool oskOpen: false
    property bool overlayOpen: false
    property bool overviewOpen: false
    property bool regionSelectorOpen: false
    property bool searchOpen: false
    property bool screenLocked: false
    property bool screenLockContainsCharacters: false
    property bool screenUnlockFailed: false
    property bool screenTranslatorOpen: false
    property bool sessionOpen: false
    property bool superDown: false
    property bool superReleaseMightTrigger: true
    property bool spotlightOpen: false
    property string spotlightMode: ""
    property bool wallpaperSelectorOpen: false
    property string wallpaperSelectorTarget: "wallpaper"
    property bool welcomeScreenOpen: false
    property bool workspaceShowNumbers: false
    property bool barStyleEditorOpen: false
    property bool barCenterOnly: false
    property bool dockPinned: false
    property bool diSessionOpen: false
    property string osdIndicatorType: "volume"
    property var frameHover: ({})
    readonly property bool dynamicIslandEnabled: !Config.options.bar.vertical
        && Config.options.bar.layouts.middleLayout.includes("dynamicIsland")
    property var islandScreens: ({})
    readonly property bool islandsAllowed: root.dynamicIslandEnabled && root.barOpen && !root.screenLocked
        && !(Platform.isWindows && Config.options.windowsPort.nativeTaskbar)
    readonly property bool dynamicIslandActive: root.islandsAllowed && Object.keys(root.islandScreens).length > 0

    function setIslandShown(screenName, shown) {
        const next = Object.assign({}, root.islandScreens);
        const count = (next[screenName] ?? 0) + (shown ? 1 : -1);
        if (count > 0)
            next[screenName] = count;
        else
            delete next[screenName];
        root.islandScreens = next;
    }

    function islandShownOn(screenName) {
        return root.islandsAllowed && (root.islandScreens[screenName ?? ""] ?? 0) > 0;
    }

    property string nabyIslandScreen: ""
    property bool nabyIslandOsd: false
    property bool nabyIslandNotifications: false

    function nabyIslandTakes(kind, screenName) {
        if (root.nabyIslandScreen === "")
            return false;
        if (kind === "osd" ? !root.nabyIslandOsd : kind === "notifications" ? !root.nabyIslandNotifications : true)
            return false;
        return !screenName || screenName === root.nabyIslandScreen;
    }

    function setFrameHover(screenName, side, hovered) {
        const key = `${screenName}:${side}`;
        if ((root.frameHover[key] ?? false) === hovered)
            return;
        const next = Object.assign({}, root.frameHover);
        next[key] = hovered;
        root.frameHover = next;
    }

    function isFrameHovered(screenName, side) {
        return root.frameHover[`${screenName}:${side}`] ?? false;
    }

    property var barContentShown: ({})

    function setBarContentShown(screenName, shown) {
        const key = screenName ?? "";
        if ((root.barContentShown[key] ?? true) === shown)
            return;
        const next = Object.assign({}, root.barContentShown);
        next[key] = shown;
        root.barContentShown = next;
    }

    function isBarContentShown(screenName) {
        return root.barContentShown[screenName ?? ""] ?? true;
    }

    function toggleMediaControlsFrom(item) {
        if (!root.mediaControlsOpen) {
            const win = item?.QsWindow?.window ?? null;
            const scr = win?.screen ?? null;
            if (win && scr) {
                let x;
                if (Platform.isWindows) {
                    x = item.mapToGlobal(item.width / 2, 0).x - scr.x;
                } else {
                    const originX = win.anchors?.left ? (win.margins?.left ?? 0) : scr.width - win.width - (win.margins?.right ?? 0);
                    x = originX + item.mapToItem(null, item.width / 2, 0).x;
                }
                root.mediaControlsAnchorScreen = scr.name;
                root.mediaControlsAnchorX = x;
            }
        }
        root.mediaControlsOpen = !root.mediaControlsOpen;
    }
    property bool desktopWidgetKeyboardFocus: false

    readonly property var centeredShapeOptions: [
        "Circle", "Square", "Slanted", "Arch", "Arrow", "SemiCircle", "Oval", "Pill",
        "Triangle", "Diamond", "ClamShell", "Pentagon", "Gem", "Sunny", "VerySunny",
        "Cookie4Sided", "Cookie6Sided", "Cookie7Sided", "Cookie9Sided", "Cookie12Sided",
        "Ghostish", "Clover4Leaf", "Clover8Leaf", "Burst", "SoftBurst", "Flower",
        "Puffy", "PuffyDiamond", "PixelCircle", "Bun", "Heart"
    ]
    signal centeredWallpaperThumpRequested()
    property bool bluetoothDialogRequested: false

    readonly property var hotCornerOptions: [
        { displayName: Translation.tr("None"), value: "none" },
        { displayName: Translation.tr("Left Sidebar"), value: "sidebarLeftOpen" },
        { displayName: Translation.tr("Right Sidebar"), value: "sidebarRightOpen" },
        { displayName: Translation.tr("Overview"), value: "overviewOpen" },
        { displayName: Translation.tr("Spotlight search"), value: "spotlightOpen" },
        { displayName: Translation.tr("Wallpaper selector"), value: "wallpaperSelectorOpen" },
        { displayName: Translation.tr("Media Controls"), value: "mediaControlsOpen" },
        { displayName: Translation.tr("Overlay"), value: "overlayOpen" },
        { displayName: Translation.tr("Screenshot Region"), value: "regionSelectorOpen" },
        { displayName: Translation.tr("Screen Translator"), value: "screenTranslatorOpen" },
        { displayName: Translation.tr("On-screen keyboard"), value: "oskOpen" },
        { displayName: Translation.tr("Session Menu"), value: "sessionOpen" },
        { displayName: Translation.tr("Equalizer"), value: "equalizerOpen" }
    ]

    function toggleState(name) {
        if (!name || name === "none") return;
        root[name] = !root[name];
    }

    onSidebarRightOpenChanged: {
        if (GlobalStates.sidebarRightOpen) {
            Notifications.timeoutAll();
            Notifications.markAllRead();
        }
    }

    IpcHandler {
        target: "background"
        function toggleCenteredWallpaper(): void {
            Config.options.background.centeredWallpaper = !Config.options.background.centeredWallpaper;
        }
    }

    GlobalShortcut {
        name: "centeredWallpaperToggle"
        description: "Toggles centered wallpaper"
        onPressed: {
            Config.options.background.centeredWallpaper = !Config.options.background.centeredWallpaper;
        }
    }

    GlobalShortcut {
        name: "workspaceNumber"
        description: "Hold to show workspace numbers, release to show icons"

        onPressed: {
            root.superDown = true
        }
        onReleased: {
            root.superDown = false
        }
    }
}