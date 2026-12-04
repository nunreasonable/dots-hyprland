pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var tokens: StyleTheme.current.panels
    readonly property bool styled: root.tokens.styled

    readonly property color text: root.styled ? root.tokens.text : Appearance.colors.colOnLayer1
    readonly property color textWeak: root.styled ? root.tokens.textWeak : Appearance.colors.colSubtext

    readonly property real cardBorderWidth: root.styled ? root.tokens.cardBorderWidth : 0
    readonly property color cardBorderColor: root.styled && root.tokens.cardBorderColor ? root.tokens.cardBorderColor : "transparent"
    readonly property string cardDecor: root.styled ? root.tokens.cardDecor : ""

    readonly property color controlText: root.styled && root.tokens.controlText ? root.tokens.controlText : root.text
    readonly property real controlBorderWidth: root.styled ? root.tokens.controlBorderWidth : 0
    readonly property color controlBorderColor: root.styled && root.tokens.controlBorderColor ? root.tokens.controlBorderColor : "transparent"
    readonly property string controlDecor: root.styled ? root.tokens.controlDecor : ""

    readonly property string selectedKind: root.styled ? root.tokens.selectedKind : ""
    readonly property string selectedDecor: root.selectedKind === "key" ? "keyDark" : root.selectedKind === "jade" || root.selectedKind === "water" ? root.selectedKind : ""
    readonly property color selected: root.styled && root.tokens.selected ? root.tokens.selected : Appearance.colors.colPrimary
    readonly property color selectedText: root.styled && root.tokens.selectedText ? root.tokens.selectedText : Appearance.colors.colOnPrimary
    readonly property color accent: root.styled && root.tokens.accent ? root.tokens.accent : Appearance.colors.colPrimary
    readonly property color accentText: root.styled && root.tokens.accentText ? root.tokens.accentText : Appearance.colors.colOnPrimary
    readonly property color icon: root.styled ? WidgetTheme.accentText : Appearance.colors.colPrimary

    readonly property string heading: root.styled ? root.tokens.heading : ""
    readonly property color headingColor: root.styled && root.tokens.headingColor ? root.tokens.headingColor : Appearance.colors.colOnSecondaryContainer
    readonly property color rule: root.styled && root.tokens.rule ? root.tokens.rule : Appearance.colors.colOutlineVariant

    readonly property string switchKind: root.styled ? root.tokens.switchKind : ""
    readonly property color track: root.styled && root.tokens.track ? root.tokens.track : Appearance.colors.colSecondaryContainer
    readonly property color thumb: root.styled && root.tokens.thumb ? root.tokens.thumb : Appearance.colors.colPrimary
    readonly property string fieldKind: root.styled ? root.tokens.fieldKind : ""

    function card(stock) {
        return root.styled && root.tokens.card !== undefined ? root.tokens.card : stock;
    }

    function cardRadius(stock) {
        return root.styled && root.tokens.cardRadius !== undefined ? Math.min(stock, root.tokens.cardRadius) : stock;
    }

    function control(stock) {
        return root.styled && root.tokens.control !== undefined ? root.tokens.control : stock;
    }

    function controlRadius(stock) {
        return root.styled && root.tokens.controlRadius !== undefined ? Math.min(stock, root.tokens.controlRadius) : stock;
    }

    function neutral(c) {
        const A = Appearance.colors;
        const list = [A.colLayer1, A.colLayer2, A.colLayer3, A.colLayer4, A.colSecondaryContainer, A.colSurfaceContainerLow, A.colSurfaceContainer, A.colSurfaceContainerHigh, A.colSurfaceContainerHighest];
        for (let i = 0; i < list.length; ++i) {
            if (Qt.colorEqual(c, list[i]))
                return true;
        }
        return false;
    }

    function field(stock) {
        return root.styled && root.tokens.field !== undefined ? root.tokens.field : stock;
    }

    function pick(stock, styledValue) {
        return root.styled ? styledValue : stock;
    }

    function headingText(text) {
        if (!root.styled || !text)
            return text;
        if (root.tokens.headingCase === "upper")
            return text.toUpperCase();
        if (root.tokens.headingCase === "lower")
            return text.toLowerCase();
        return text;
    }
}
