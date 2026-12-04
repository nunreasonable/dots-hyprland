pragma ComponentBehavior: Bound

import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick

Item {
    id: root
    property bool isMonth: false
    property real targetSize: 0
    property alias text: bubbleText.text

    text: Qt.locale().toString(DateTime.clock.date, root.isMonth ? "MM" : "d")

    MaterialShape {
        id: bubble
        visible: !WidgetTheme.styled
        z: 5
        // sides: root.isMonth ? 1 : 4
        shape: root.isMonth ? MaterialShape.Shape.Pill : MaterialShape.Shape.Pentagon
        anchors.centerIn: parent
        color: root.isMonth ? Appearance.colors.colSecondaryContainer : Appearance.colors.colTertiaryContainer
        implicitSize: targetSize
    }

    Rectangle {
        visible: WidgetTheme.styled
        z: 5
        anchors.centerIn: parent
        width: root.targetSize
        height: root.isMonth ? root.targetSize * 0.7 : root.targetSize
        radius: WidgetTheme.shapeRadius(height / 2)
        color: root.isMonth ? WidgetTheme.tile : WidgetTheme.accent
        border.width: WidgetTheme.tileBorderWidth
        border.color: WidgetTheme.tileBorderColor
    }

    StyledText {
        id: bubbleText
        z: 6
        anchors.centerIn: parent
        color: WidgetTheme.styled ? (root.isMonth ? WidgetTheme.tileText : WidgetTheme.accentContent) : root.isMonth ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnTertiaryContainer
        font {
            family: Appearance.font.family.expressive
            pixelSize: 30
            weight: Font.Black
        }
    }
}