import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

DashboardCard {
    id: root

    property var control: null
    property string title: ""
    property string icon: "tune"
    property var tileShape: MaterialShape.Shape.Flower
    property bool showPercent: true

    readonly property real current: control ? control.get() : 0
    readonly property real fromValue: control?.from ?? 0
    readonly property real toValue: control?.to ?? 1

    tint: Appearance.colors.colSecondaryContainer

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            DashboardIcon {
                shape: root.tileShape
                text: root.icon
                iconSize: 24
                fill: 1
                padding: 10
                color: DashboardLook.iconFill(Appearance.colors.colSecondary)
                colSymbol: DashboardLook.iconInk(Appearance.colors.colOnSecondary)
            }

            StyledText {
                Layout.fillWidth: true
                text: root.title
                font.pixelSize: Appearance.font.pixelSize.larger
                font.weight: Font.DemiBold
                color: Appearance.colors.colOnSecondaryContainer
                elide: Text.ElideRight
            }

            RippleButton {
                visible: root.control?.reset !== undefined && Math.abs(root.current - (root.control?.defaultValue ?? root.current)) > 0.0001
                implicitWidth: 30
                implicitHeight: 30
                buttonRadius: DashboardLook.radius(15)
                colBackground: DashboardLook.veil(Qt.rgba(1, 1, 1, 0.12), 0.12)
                colBackgroundHover: DashboardLook.veil(Qt.rgba(1, 1, 1, 0.22), 0.22)
                colRipple: DashboardLook.veil(Qt.rgba(1, 1, 1, 0.3), 0.3)
                downAction: () => root.control.reset()

                contentItem: MaterialSymbol {
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "restart_alt"
                    iconSize: 18
                    color: Appearance.colors.colOnSecondaryContainer
                }

                StyledToolTip {
                    text: Translation.tr("Reset to default")
                }
            }

            StyledText {
                text: root.showPercent
                    ? Math.round((root.current - root.fromValue) / (root.toValue - root.fromValue) * 100) + "%"
                    : Math.round(root.current)
                font.pixelSize: 28
                font.weight: Font.Light
                color: Appearance.colors.colOnSecondaryContainer
            }
        }

        Item { Layout.fillHeight: true }

        StyledSlider {
            Layout.fillWidth: true
            configuration: StyledSlider.Configuration.Wavy
            from: root.fromValue
            to: root.toValue
            value: root.current
            usePercentTooltip: root.showPercent
            stopIndicatorValues: []
            highlightColor: Appearance.colors.colSecondary
            trackColor: Qt.rgba(1, 1, 1, 0.15)
            handleColor: Appearance.colors.colSecondary
            onMoved: {
                if (root.control) root.control.set(value);
            }
        }
    }
}
