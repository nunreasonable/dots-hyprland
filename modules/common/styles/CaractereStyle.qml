import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions

StyleValues {
    id: root
    key: "caractere"
    displayName: "Caractere"
    icon: "terminal"
    hint: Translation.tr(
              "Caractere draws the whole shell on a character grid, TUI-style, in Departure Mono (JetBrains Mono NF at fractional scales) with the 16 terminal colors generated from your wallpaper")
    selectable: true
    settingsLayout: "end4pc"

    readonly property color termBg: Appearance.m3colors.term0
    readonly property color termFg: Appearance.m3colors.term7
    readonly property color termWeak: Appearance.m3colors.term8
    readonly property color termAccent: Appearance.m3colors.term6
    readonly property color termWorkspace: Appearance.m3colors.term4
    readonly property color termMatch: Appearance.m3colors.term3
    readonly property color termOk: Appearance.m3colors.term2
    readonly property color termError: Appearance.m3colors.term1
    readonly property color termApps: Appearance.m3colors.term5
    readonly property color termBg2: {
        const c = Qt.color(root.termBg);
        return Qt.hsla(c.hslHue, c.hslSaturation, Math.min(1, c.hslLightness + 0.06), c.a);
    }

    surface.frame: true
    surface.barStrip: true
    surface.borderWidth: 1
    surface.ringWidth: 0
    surface.borderColor: root.termWeak
    surface.fill: root.termBg2
    surface.fillHover: root.termAccent
    surface.radiusOuter: 0
    surface.radiusInner: 0
    surface.gap: 11

    elevation.kind: "none"

    readonly property real _scale: Quickshell.screens[0]?.devicePixelRatio ?? 1
    readonly property bool _departureCrisp: Math.abs(root._scale - Math.round(root._scale)) < 0.02
    readonly property string _resolvedFont: root._departureCrisp ? "Departure Mono" : "JetBrains Mono NF"

    type.ui: root._resolvedFont
    type.display: root._resolvedFont
    type.numbers: root._resolvedFont

    motion.profile: "stepped"

    palette.accent: root.termAccent
    palette.onAccent: root.termBg
    palette.text: root.termFg

    widgets.styled: true
    widgets.card: root.termBg
    widgets.cardText: root.termFg
    widgets.tile: root.termBg2
    widgets.tileText: root.termFg
    widgets.tileRadius: 0
    widgets.tileBorderWidth: 1
    widgets.tileBorderColor: root.termWeak
    widgets.accent: root.termAccent
    widgets.accentContent: root.termBg
    widgets.iconShape: "glyph"

    panels.styled: true
    panels.text: root.termFg
    panels.textWeak: root.weakInk
    panels.card: root.termBg
    panels.cardRadius: 0
    panels.cardBorderWidth: 1
    panels.cardBorderColor: root.termWeak
    panels.control: root.termBg
    panels.controlText: root.termFg
    panels.controlRadius: 0
    panels.controlBorderWidth: 1
    panels.controlBorderColor: root.termWeak
    panels.selected: root.termAccent
    panels.selectedText: root.termBg
    panels.selectedKind: "fill"
    panels.accent: root.termAccent
    panels.accentText: root.termBg
    panels.heading: "rule"
    panels.headingCase: "lower"
    panels.headingColor: root.termAccent
    panels.rule: root.termWeak
    panels.switchKind: "box"
    panels.track: root.termBg
    panels.thumb: root.termWeak
    panels.field: root.termBg
    readonly property color weakInk: ColorUtils.mix(Appearance.m3colors.m3onBackground, Appearance.m3colors.m3background, 0.68)
    readonly property var wallpaperTerm: {
        const c = Appearance.m3colors;
        const colors = [c.m3error, c.m3success, c.m3tertiary, c.m3secondary, c.m3tertiary, c.m3primary];
        const term = {
            "term0": c.m3background,
            "term7": c.m3onBackground,
            "term8": root.weakInk,
            "term15": c.m3onSurface
        };
        colors.forEach((color, i) => {
            term[`term${i + 1}`] = color;
            term[`term${i + 9}`] = color;
        });
        return term;
    }

    palette.scheme: Object.assign({}, Object.keys(WindowsTerminalTheme.generatedTermColors ?? {}).length > 0 ? WindowsTerminalTheme.generatedTermColors : root.wallpaperTerm, {
                                      "m3outline": root.weakInk
                                  })
}
