import QtQuick
import QtQuick.Shapes
import qs.modules.common

Item {
    id: root

    property string kind: PanelTheme.heading
    property color color: PanelTheme.rule
    readonly property bool dashed: root.kind === "dotted" || root.kind === "dashed"

    visible: root.dashed || root.kind === "engraved"
    implicitHeight: root.kind === "engraved" ? 2 : 2

    Shape {
        visible: root.dashed
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.color
            strokeWidth: 2
            strokeStyle: ShapePath.DashLine
            dashPattern: root.kind === "dotted" ? [1, 2] : [3.5, 2.5]
            fillColor: "transparent"
            capStyle: ShapePath.FlatCap
            startX: 0
            startY: 1
            PathLine {
                x: root.width
                y: 1
            }
        }
    }

    Column {
        visible: root.kind === "engraved"
        width: parent.width
        Rectangle {
            width: parent.width
            height: 1
            color: StyleTheme.current.edgeDark ?? root.color
        }
        Rectangle {
            width: parent.width
            height: 1
            color: StyleTheme.current.edgeLight ?? root.color
        }
    }
}
