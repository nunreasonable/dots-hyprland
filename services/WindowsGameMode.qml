pragma Singleton
import qs.modules.common
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property bool enabled: Config.options.windowsPort.gameMode.enable

    function toggle() {
        const gameMode = Config.options.windowsPort.gameMode;
        if (!gameMode.enable) {
            gameMode.prevTransparencyEnable = Config.options.appearance.transparency.enable;
            gameMode.prevTilingGapsIn = Config.options.windowsPort.tiling.gapsIn;
            gameMode.prevTilingGapsOut = Config.options.windowsPort.tiling.gapsOut;

            Config.options.appearance.transparency.enable = false;
            gameMode.enable = true;
        } else {
            Config.options.appearance.transparency.enable = gameMode.prevTransparencyEnable;
            const tiling = Config.options.windowsPort.tiling;
            if (tiling.gapsIn === 0 && tiling.gapsOut === 0) {
                tiling.gapsIn = gameMode.prevTilingGapsIn;
                tiling.gapsOut = gameMode.prevTilingGapsOut;
            }
            gameMode.enable = false;
        }
    }
}
