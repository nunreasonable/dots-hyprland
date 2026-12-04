import QtQuick
import qs.modules.common
import qs.modules.common.functions

Rectangle {
    id: root

    property real stockRadius: Appearance.rounding?.large ?? 14
    property bool accent: false
    property real level: -1
    property color stockColor: WidgetTheme.tile
    readonly property string decor: WidgetTheme.tileDecor
    readonly property color fg: root.accent ? WidgetTheme.accentContent : WidgetTheme.tileText
    readonly property color fgIcon: root.accent ? WidgetTheme.accentContent : WidgetTheme.accentText

    radius: WidgetTheme.tileRadius(root.stockRadius)
    color: root.decor === "key" ? "transparent" : root.accent ? WidgetTheme.accent : WidgetTheme.styled ? WidgetTheme.tile : root.stockColor
    border.width: root.decor === "key" ? 0 : WidgetTheme.tileBorderWidth
    border.color: WidgetTheme.tileBorderColor
    gradient: root.accent && WidgetTheme.panes ? MainelTheme.jadeGradient : null
    antialiasing: true

    Loader {
        anchors.fill: parent
        z: -1
        active: root.decor === "register" || root.decor === "dither" || root.decor === "tone"
        sourceComponent: root.decor === "register" ? registerDecor : root.decor === "tone" ? toneDecor : ditherDecor
    }

    Loader {
        anchors.fill: parent
        active: root.decor === "key" || root.decor === "glass"
        sourceComponent: root.decor === "key" ? keyDecor : glassDecor
    }

    Component {
        id: registerDecor
        Rectangle {
            x: 3
            y: 3
            radius: root.radius
            color: StyleTheme.current.inkBTint ?? "transparent"
            border.width: root.border.width
            border.color: StyleTheme.palette.accent ?? "transparent"
            antialiasing: true
        }
    }

    Component {
        id: ditherDecor
        Item {
            TintaDitherTile {
                x: 3
                y: 3
                width: parent.width
                height: parent.height
            }
        }
    }

    Component {
        id: toneDecor
        Item {
            QuadrinhoTone {
                x: 4
                y: 4
                width: parent.width
                height: parent.height
                density: 30
            }
        }
    }

    Component {
        id: keyDecor
        AparelhoKey {
            jade: root.accent
            radius: root.radius
        }
    }

    Component {
        id: glassDecor
        Item {
            AquarioWater {
                anchors.fill: parent
                anchors.margins: 1.5
                visible: root.level >= 0
                level: Math.max(0, root.level)
                radius: Math.max(0, root.radius - 1.5)
                topColor: ColorUtils.transparentize(AquarioTheme.waterTop, 0.55)
                bottomColor: ColorUtils.transparentize(AquarioTheme.waterBottom, 0.45)
            }
            AquarioGlass {
                radius: root.radius
                rim: true
                solid: false
                glossHeight: Math.min(root.height * 0.45, 24)
            }
        }
    }
}
