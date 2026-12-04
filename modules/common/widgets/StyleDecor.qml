import QtQuick
import qs.modules.common
import qs.modules.common.functions

Item {
    id: root

    property string kind: ""
    property real radius: 0
    property real borderWidth: 0
    property bool pressed: false
    property color capColor: "transparent"
    property bool led: false
    property bool ledOn: false
    readonly property bool behind: root.kind === "register" || root.kind === "dither" || root.kind === "tone"
    readonly property bool fills: root.kind === "key" || root.kind === "keyDark" || root.kind === "water" || root.kind === "jade"

    anchors.fill: parent
    z: root.behind ? -1 : 0
    visible: root.kind !== ""

    Loader {
        anchors.fill: parent
        active: root.kind !== ""
        sourceComponent: {
            switch (root.kind) {
            case "register":
                return registerDecor;
            case "dither":
                return ditherDecor;
            case "tone":
                return toneDecor;
            case "key":
            case "keyDark":
                return keyDecor;
            case "glass":
                return glassDecor;
            case "water":
                return waterDecor;
            case "jade":
                return jadeDecor;
            case "engraved":
                return engravedDecor;
            default:
                return null;
            }
        }
    }

    Component {
        id: registerDecor
        Item {
            Rectangle {
                x: 3
                y: 3
                width: parent.width
                height: parent.height
                radius: root.radius
                color: StyleTheme.current.inkBTint ?? "transparent"
                border.width: Math.max(1, root.borderWidth)
                border.color: StyleTheme.palette.accent ?? "transparent"
                antialiasing: true
            }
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
                x: 3
                y: 3
                width: parent.width
                height: parent.height
                density: 30
            }
        }
    }

    Component {
        id: keyDecor
        AparelhoKey {
            dark: root.kind === "keyDark"
            pressed: root.pressed
            capColor: root.capColor
            radius: root.radius
            showLed: root.led
            ledOn: root.ledOn
        }
    }

    Component {
        id: glassDecor
        AquarioGlass {
            radius: root.radius
            rim: true
            solid: false
            glossHeight: Math.min(root.height * 0.5, 20)
        }
    }

    Component {
        id: waterDecor
        Item {
            Rectangle {
                anchors.fill: parent
                radius: root.radius
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: AquarioTheme.cellTop
                    }
                    GradientStop {
                        position: 1
                        color: AquarioTheme.cellBottom
                    }
                }
            }
            AquarioGlass {
                radius: root.radius
                rim: true
                solid: false
                glossHeight: Math.min(root.height * 0.5, 20)
            }
        }
    }

    Component {
        id: jadeDecor
        Rectangle {
            radius: root.radius
            gradient: MainelTheme.jadeGradient
            antialiasing: true
        }
    }

    Component {
        id: engravedDecor
        Item {
            Rectangle {
                anchors.fill: parent
                radius: root.radius
                color: "transparent"
                border.width: 1
                border.color: StyleTheme.current.edgeDark ?? "transparent"
                antialiasing: true
            }
            Rectangle {
                x: root.radius
                y: parent.height - 1
                width: parent.width - root.radius * 2
                height: 1
                color: StyleTheme.current.edgeLight ?? "transparent"
            }
        }
    }
}
