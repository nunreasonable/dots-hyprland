import QtQuick
import Qt5Compat.GraphicalEffects
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: root

    property bool under: false
    property real radius: 0
    readonly property string kind: root.under ? DashboardLook.underDecor : DashboardLook.overDecor

    anchors.fill: parent
    z: root.under ? -1 : 0
    visible: root.kind !== ""

    Loader {
        x: root.under ? DashboardLook.decorShift : 0
        y: root.under ? DashboardLook.decorShift : 0
        width: root.width
        height: root.height
        active: root.kind !== ""
        sourceComponent: root.kind === "dither" ? ditherDecor : root.kind === "register" ? registerDecor : root.kind === "tone" ? toneDecor : root.kind === "glass" ? glassDecor : edgeDecor
    }

    Component {
        id: ditherDecor
        Item {
            layer.enabled: root.radius > 0
            layer.effect: OpacityMask {
                maskSource: Rectangle {
                    width: root.width
                    height: root.height
                    radius: root.radius
                }
            }

            TintaDitherTile {
                anchors.fill: parent
            }
        }
    }

    Component {
        id: registerDecor
        Rectangle {
            radius: root.radius
            color: StyleTheme.current.inkBTint ?? "transparent"
            border.width: DashboardLook.borderWidth
            border.color: StyleTheme.palette.accent ?? "transparent"
            antialiasing: true
        }
    }

    Component {
        id: toneDecor
        QuadrinhoTone {
            density: 30
        }
    }

    Component {
        id: glassDecor
        AquarioGlass {
            radius: root.radius
            rim: true
            solid: false
            glossHeight: Math.min(root.height * 0.45, 40)
        }
    }

    Component {
        id: edgeDecor
        Item {
            Rectangle {
                x: root.radius
                y: 1
                width: Math.max(0, root.width - root.radius * 2)
                height: 1
                color: StyleTheme.current.edgeLight ?? "transparent"
            }
            Rectangle {
                x: root.radius
                y: root.height - 2
                width: Math.max(0, root.width - root.radius * 2)
                height: 1
                color: StyleTheme.current.edgeDark ?? "transparent"
            }
        }
    }
}
