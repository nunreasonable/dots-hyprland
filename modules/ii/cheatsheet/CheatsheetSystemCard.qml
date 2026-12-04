import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

StyleCard {
    id: root

    property string icon: ""
    property string label: ""
    property string title: "—"
    property string subtitle: ""
    default property alias contentData: contentColumn.data

    Layout.fillWidth: true
    implicitHeight: mainColumn.implicitHeight + mainColumn.anchors.margins * 2
    stockRadius: Appearance.rounding.normal
    stockColor: Appearance.colors.colLayer1
    stockBorderWidth: 1
    stockBorderColor: Appearance.colors.colLayer0Border

    ColumnLayout {
        id: mainColumn
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Rectangle {
                implicitWidth: 40
                implicitHeight: 40
                radius: Appearance.rounding.full
                color: Appearance.colors.colLayer2

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: root.icon
                    iconSize: Appearance.font.pixelSize.huge
                    color: Appearance.colors.colOnLayer2
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                RowLayout {
                    spacing: 8
                    StyledText {
                        visible: root.label.length > 0
                        text: root.label
                        font.pixelSize: Appearance.font.pixelSize.small
                        font.weight: Font.Medium
                        color: Appearance.colors.colSubtext
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: root.title
                        font.pixelSize: Appearance.font.pixelSize.larger
                        font.weight: Font.Medium
                        color: Appearance.colors.colOnLayer1
                        elide: Text.ElideRight
                    }
                }

                StyledText {
                    visible: root.subtitle.length > 0
                    Layout.fillWidth: true
                    text: root.subtitle
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                    elide: Text.ElideRight
                }
            }
        }

        ColumnLayout {
            id: contentColumn
            Layout.fillWidth: true
            spacing: 10
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
