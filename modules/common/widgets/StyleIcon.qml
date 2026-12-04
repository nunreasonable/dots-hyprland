import QtQuick
import qs.modules.common

Item {
    id: root

    property string text: ""
    property real iconSize: 18
    property real fill: 1
    property real padding: 6
    property int shape: MaterialShape.Shape.Cookie12Sided
    property color color: WidgetTheme.icon
    property color colSymbol: WidgetTheme.iconContent
    readonly property string form: WidgetTheme.iconShape

    implicitWidth: Math.max(probe.implicitWidth, probe.implicitHeight) + root.padding * 2
    implicitHeight: root.implicitWidth

    MaterialSymbol {
        id: probe
        visible: false
        text: root.text
        iconSize: root.iconSize
        fill: root.fill
    }

    Loader {
        anchors.fill: parent
        sourceComponent: root.form === "cookie" ? cookieIcon : root.form === "glyph" ? glyphIcon : boxIcon
    }

    Component {
        id: cookieIcon
        MaterialShapeWrappedMaterialSymbol {
            shape: root.shape
            color: root.color
            colSymbol: root.colSymbol
            text: root.text
            iconSize: root.iconSize
            fill: root.fill
            padding: root.padding
        }
    }

    Component {
        id: boxIcon
        Rectangle {
            radius: root.form === "circle" ? width / 2 : WidgetTheme.tileRadius(0)
            color: root.color
            antialiasing: true

            MaterialSymbol {
                anchors.centerIn: parent
                text: root.text
                iconSize: root.iconSize
                fill: root.fill
                color: root.colSymbol
            }
        }
    }

    Component {
        id: glyphIcon
        Item {
            MaterialSymbol {
                anchors.centerIn: parent
                text: root.text
                iconSize: root.iconSize + root.padding
                fill: root.fill
                color: WidgetTheme.accentText
            }
        }
    }
}
