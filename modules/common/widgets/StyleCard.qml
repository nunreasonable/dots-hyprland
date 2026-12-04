import QtQuick
import qs.modules.common

Rectangle {
    id: root

    property color stockColor: Appearance.colors.colLayer1
    property real stockRadius: Appearance.rounding.small
    property real stockBorderWidth: 0
    property color stockBorderColor: "transparent"
    property string decorKind: PanelTheme.cardDecor
    readonly property alias decor: cardDecor

    radius: PanelTheme.cardRadius(root.stockRadius)
    color: cardDecor.fills ? "transparent" : PanelTheme.card(root.stockColor)
    border.width: PanelTheme.styled ? PanelTheme.cardBorderWidth : root.stockBorderWidth
    border.color: PanelTheme.styled ? PanelTheme.cardBorderColor : root.stockBorderColor

    StyleDecor {
        id: cardDecor
        kind: root.decorKind
        radius: root.radius
        borderWidth: root.border.width
    }
}
