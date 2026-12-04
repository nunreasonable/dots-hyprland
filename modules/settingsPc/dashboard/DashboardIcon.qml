import QtQuick
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: root

    property string text: ""
    property real iconSize: 18
    property real fill: 1
    property real padding: 6
    property var shape: MaterialShape.Shape.Clover4Leaf
    property color color: Appearance.colors.colSecondaryContainer
    property color colSymbol: Appearance.colors.colOnSecondaryContainer

    implicitWidth: loader.implicitWidth
    implicitHeight: loader.implicitHeight

    Loader {
        id: loader
        anchors.fill: parent
        sourceComponent: DashboardLook.styled ? styledIcon : stockIcon
    }

    Component {
        id: stockIcon
        MaterialShapeWrappedMaterialSymbol {
            shape: root.shape
            text: root.text
            iconSize: root.iconSize
            fill: root.fill
            padding: root.padding
            color: root.color
            colSymbol: root.colSymbol
        }
    }

    Component {
        id: styledIcon
        StyleIcon {
            text: root.text
            iconSize: root.iconSize
            fill: root.fill
            padding: root.padding
            color: root.color
            colSymbol: root.colSymbol
        }
    }
}
