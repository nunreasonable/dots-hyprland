pragma Singleton
import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.common.functions

Singleton {
    id: root

    readonly property bool styled: WidgetTheme.styled && StyleTheme.key !== "nabyscape"
    readonly property string key: StyleTheme.key
    readonly property bool panes: WidgetTheme.panes
    readonly property bool device: WidgetTheme.lcd
    readonly property bool glass: WidgetTheme.tileDecor === "glass"
    readonly property bool glyphs: root.styled && WidgetTheme.iconShape === "glyph"
    readonly property bool round: root.key === "riso" || root.key === "aquario"
    readonly property bool still: root.styled && !StyleTheme.smoothMotion

    readonly property real paneOuter: StyleTheme.surface.radiusOuter ?? 18
    readonly property real paneInner: StyleTheme.surface.radiusInner ?? 3
    readonly property real cardRadius: root.panes ? root.paneInner : (StyleTheme.surface.radiusOuter ?? 0)
    readonly property real borderWidth: root.styled ? WidgetTheme.tileBorderWidth : 0
    readonly property color borderColor: WidgetTheme.tileBorderColor

    readonly property string underDecor: !root.styled ? "" : WidgetTheme.tileDecor === "dither" || WidgetTheme.tileDecor === "register" || WidgetTheme.tileDecor === "tone" ? WidgetTheme.tileDecor : ""
    readonly property string overDecor: !root.styled ? "" : root.glass ? "glass" : root.device ? "edge" : ""
    readonly property real decorShift: root.underDecor === "dither" ? 4 : 5

    readonly property string motion: !root.styled ? "" : root.still ? "still" : root.panes ? "panes" : root.glass ? "rise" : "slam"
    readonly property int motionMs: root.motion === "panes" ? 220 : root.motion === "rise" ? 300 : 90
    readonly property int staggerMs: 20
    readonly property int exitMs: root.still ? 0 : 140 + 6 * root.staggerMs

    readonly property color selectedFill: WidgetTheme.icon
    readonly property color selectedInk: WidgetTheme.iconContent

    function radius(stock) {
        return root.styled && !root.round ? WidgetTheme.tileRadius(stock) : stock;
    }

    function gap(stock) {
        return WidgetTheme.gap(stock);
    }

    function fill(stock) {
        if (root.panes)
            return MainelTheme.fill;
        if (root.glyphs)
            return WidgetTheme.card;
        return root.underDecor !== "" ? Qt.tint(Appearance.colors.colLayer0Base, stock) : stock;
    }

    function iconFill(stock) {
        return !root.styled ? stock : WidgetTheme.iconShape === "glyph" ? "transparent" : WidgetTheme.icon;
    }

    function iconInk(stock) {
        return !root.styled ? stock : WidgetTheme.iconShape === "glyph" ? WidgetTheme.accentText : WidgetTheme.iconContent;
    }

    function iconRadius(stock, size) {
        return !root.styled ? stock : WidgetTheme.iconShape === "circle" ? size / 2 : WidgetTheme.tileRadius(0);
    }

    function subtext(stock) {
        return root.panes ? MainelTheme.textWeak : root.glyphs ? ColorUtils.mix(WidgetTheme.cardText, WidgetTheme.card, 0.8) : stock;
    }

    function chip(stock) {
        return !root.styled ? stock : root.glass ? ColorUtils.transparentize(Appearance.colors.colOnLayer1, 0.85) : root.fill(WidgetTheme.tile);
    }

    function chipInk(stock) {
        return !root.styled ? stock : root.glass ? Appearance.colors.colOnLayer1 : WidgetTheme.tileText;
    }

    function veil(stock, alpha) {
        return root.styled ? ColorUtils.transparentize(WidgetTheme.cardText, 1 - alpha) : stock;
    }

    function ink(stock) {
        return !root.styled ? stock : root.round ? Appearance.colors.colOnLayer1 : WidgetTheme.accentText;
    }

    function action(stock) {
        return root.styled ? WidgetTheme.accent : stock;
    }

    function onAction(stock) {
        return root.styled ? WidgetTheme.accentContent : stock;
    }

    function selected(stock) {
        return root.styled ? root.selectedFill : stock;
    }

    function onSelected(stock) {
        return root.styled ? root.selectedInk : stock;
    }
}
