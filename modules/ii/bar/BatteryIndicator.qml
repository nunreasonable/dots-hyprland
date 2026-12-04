import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

MouseArea {
    id: root
    property color contentColor: Appearance.colors.colOnSecondaryContainer
    property bool contentColorOverridden: false
    property bool vertical: false
    property bool borderless: Config.options.bar.borderless
    readonly property var chargeState: Battery.chargeState
    readonly property bool isCharging: Battery.isCharging
    readonly property bool isPluggedIn: Battery.isPluggedIn
    readonly property real percentage: Battery.percentage
    readonly property bool isLow: percentage <= Config.options.battery.low / 100
    readonly property bool hasContent: Battery.available

    implicitWidth: root.vertical ? Appearance.sizes.verticalBarWidth : batteryProgress.implicitWidth
    implicitHeight: root.vertical ? batteryProgress.valueBarWidth + 8 : Appearance.sizes.barHeight

    hoverEnabled: !Config.options.bar.tooltips.clickToShow

    ClippedProgressBar {
        id: batteryProgress
        anchors.centerIn: parent
        value: percentage
        rotation: root.vertical ? -90 : 0
        highlightColor: (isLow && !isCharging) ? Appearance.m3colors.m3error : root.contentColor
        valueBarWidth: StyleTheme.key === "aquario" ? 40 : 30
        visible: StyleTheme.key !== "aquario"

        Item {
            anchors.centerIn: parent
            width: batteryProgress.valueBarWidth
            height: batteryProgress.valueBarHeight

            RowLayout {
                rotation: root.vertical ? 90 : 0
                anchors {
                    horizontalCenter: parent.horizontalCenter
                    bottom: parent.bottom
                    bottomMargin: (parent.height - height) / 2
                }
                spacing: 0

                MaterialSymbol {
                    id: boltIcon
                    Layout.alignment: Qt.AlignVCenter
                    Layout.leftMargin: -2
                    Layout.rightMargin: -2
                    fill: 1
                    text: "bolt"
                    iconSize: Appearance.font.pixelSize.smaller
                    visible: isCharging && percentage < 1 // TODO: animation
                }
                StyledText {
                    id: percentText
                    Layout.alignment: Qt.AlignVCenter
                    font: batteryProgress.font
                    text: batteryProgress.text
                    transform: Translate {
                        y: Platform.isWindows ? Math.round(percentText.height / 2 - (percentText.baselineOffset + percentMetrics.tightBoundingRect.y + percentMetrics.tightBoundingRect.height / 2)) : 0
                    }

                    TextMetrics {
                        id: percentMetrics
                        font: percentText.font
                        text: percentText.text
                    }
                }
            }
        }
    }

    Loader {
        active: StyleTheme.key === "aquario"
        anchors.centerIn: parent
        rotation: root.vertical ? -90 : 0
        sourceComponent: AquarioBattery {
            width: batteryProgress.valueBarWidth
            height: batteryProgress.valueBarHeight
            percentage: root.percentage
            charging: root.isCharging
            low: root.isLow && !root.isCharging
            vertical: root.vertical
        }
    }

    BatteryPopup {
        id: batteryPopup
        hoverTarget: root
    }
}
