pragma Singleton
import QtQuick
import Quickshell
import qs.modules.common.functions

Singleton {
    id: root

    readonly property var tokens: StyleTheme.current.widgets
    readonly property bool styled: root.tokens.styled

    readonly property color card: root.styled ? root.tokens.card : Appearance.colors.colPrimaryContainer
    readonly property color card2: root.styled ? root.card : Appearance.colors.colSecondaryContainer
    readonly property color card3: root.styled ? root.card : Appearance.colors.colTertiaryContainer
    readonly property color cardText: root.styled ? root.tokens.cardText : Appearance.colors.colOnPrimaryContainer
    readonly property color cardHover: root.styled ? ColorUtils.transparentize(root.cardText, 0.88) : Appearance.colors.colPrimaryContainerHover
    readonly property color cardActive: root.styled ? ColorUtils.transparentize(root.cardText, 0.78) : Appearance.colors.colPrimaryContainerActive

    readonly property color tile: root.styled ? root.tokens.tile : ColorUtils.transparentize(Appearance.colors.colLayer0, 0.8)
    readonly property color tileText: root.styled ? root.tokens.tileText : (Appearance.colors.colOnSurfaceVariant ?? Appearance.colors.colOnPrimaryContainer)
    readonly property color art: root.styled ? root.tokens.tile : Appearance.colors.colSurfaceContainerLow
    readonly property color artText: root.styled ? root.tokens.tileText : Appearance.colors.colOnSecondaryContainer
    readonly property real tileBorderWidth: root.styled ? root.tokens.tileBorderWidth : 0
    readonly property color tileBorderColor: root.styled && root.tokens.tileBorderColor ? root.tokens.tileBorderColor : "transparent"
    readonly property string tileDecor: root.styled ? root.tokens.tileDecor : ""

    readonly property color accent: root.styled ? root.tokens.accent : Appearance.colors.colPrimary
    readonly property color accentContent: root.styled ? root.tokens.accentContent : Appearance.colors.colOnPrimary
    readonly property color accentText: root.styled ? (root.tokens.accentText ?? root.tokens.accent) : Appearance.colors.colPrimary
    readonly property color icon: root.styled ? (root.tokens.icon ?? root.accent) : Appearance.colors.colPrimary
    readonly property color icon2: root.styled ? root.icon : Appearance.colors.colSecondary
    readonly property color icon3: root.styled ? root.icon : Appearance.colors.colTertiary
    readonly property color iconContent: root.styled ? (root.tokens.iconContent ?? root.accentContent) : Appearance.colors.colOnPrimary
    readonly property string iconShape: root.styled ? root.tokens.iconShape : "cookie"

    readonly property bool panes: root.styled && root.tokens.panes
    readonly property string levels: root.styled ? root.tokens.levels : ""
    readonly property bool lcd: root.styled && root.tokens.lcd

    function tileRadius(stock) {
        return root.styled ? root.tokens.tileRadius : stock;
    }

    function shapeRadius(stock) {
        return root.styled && root.iconShape !== "circle" ? root.tokens.tileRadius : stock;
    }

    function weak(stock) {
        return root.styled ? Math.max(stock, 0.8) : stock;
    }

    function gap(stock) {
        return root.styled && root.tokens.gap !== undefined ? root.tokens.gap : stock;
    }
}
