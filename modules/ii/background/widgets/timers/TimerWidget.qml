import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.utils
import qs.modules.common.widgets
import qs.modules.ii.background.widgets

AbstractBackgroundWidget {
    id: root
    configEntryName: "timers"
    hoverEnabled: true

    StopwatchConsumer {
        active: root.visible && (root.Window.window?.visible ?? false)
    }

    property real widgetWidth: 420
    property real cardSpacing: 12
    property real cardHeight: 120
    property real cardWidth: (widgetWidth - cardSpacing * 2) / 3
    property bool isVertical: root.configEntry.vertical ?? false

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    onClicked: mouse => {
        if (mouse.button !== Qt.LeftButton || (mouse.modifiers & Qt.ControlModifier))
            return;
        const point = root.mapToItem(row, mouse.x, mouse.y);
        const card = row.childAt(point.x, point.y);
        if (card && card.onToggle)
            card.onToggle();
    }

    component TimerCard: WidgetCard {
        id: timerCard
        property string icon: ""
        property string value: ""
        property string label: ""
        property bool running: false
        property int shape: MaterialShape.Shape.Cookie12Sided
        property color bgColor: WidgetTheme.card
        property color shapeColor: WidgetTheme.icon
        property var onToggle: () => {}
        property var onReset: () => {}
        default property alias extraContent: extraSlot.data

        implicitWidth: root.cardWidth
        implicitHeight: root.cardHeight
        widget: root
        color: WidgetTheme.panes ? "transparent" : timerCard.bgColor

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: timerCard.onReset()
        }

        ColumnLayout {
            anchors {
                fill: parent
                margins: 14
            }
            spacing: -4

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Item {
                    Layout.fillWidth: true
                }

                StyleIcon {
                    shape: timerCard.shape
                    color: timerCard.shapeColor
                    colSymbol: WidgetTheme.iconContent
                    text: timerCard.running ? "pause" : timerCard.icon
                    iconSize: 18
                    fill: 1
                    padding: 6
                    implicitWidth: 34
                    implicitHeight: 34

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: timerCard.onToggle()
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }

            ColumnLayout {
                Layout.leftMargin: 2
                Layout.topMargin: -40
                spacing: -4
                StyledText {
                    text: timerCard.value
                    font.pixelSize: Appearance.font.pixelSize.large
                    font.weight: Font.Bold
                    font.features: ({
                            "tnum": 1
                        })
                    color: WidgetTheme.cardText
                }

                StyledText {
                    text: timerCard.label
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: WidgetTheme.cardText
                    opacity: WidgetTheme.weak(0.6)
                }
            }

            Item {
                id: extraSlot
                Layout.fillWidth: true
                Layout.preferredHeight: children.length > 0 ? 22 : 0
                Layout.topMargin: children.length > 0 ? 6 : 0
            }
        }
    }

    Loader {
        active: WidgetTheme.panes
        sourceComponent: MainelPaneGroup {
            target: row
            columns: row.columns
            rows: row.rows
        }
    }

    Grid {
        id: row
        columns: root.isVertical ? 1 : 3
        rows: root.isVertical ? 3 : 1
        spacing: WidgetTheme.panes ? WidgetTheme.gap(root.cardSpacing) : root.cardSpacing

        Behavior on columns {
            NumberAnimation {
                duration: 300
                easing.type: Easing.OutCubic
            }
        }

        TimerCard {
            icon: TimerService.pomodoroBreak ? "coffee" : "visibility"
            value: TimerService.formatSeconds(TimerService.pomodoroSecondsLeft)
            label: TimerService.pomodoroBreak ? Translation.tr("Break") : Translation.tr("Focus")
            running: TimerService.pomodoroRunning
            bgColor: WidgetTheme.card3
            shapeColor: WidgetTheme.icon3
            shape: MaterialShape.Shape.Flower
            onToggle: () => TimerService.togglePomodoro()
            onReset: () => TimerService.resetPomodoro()
        }

        TimerCard {
            icon: "timer"
            value: TimerService.formatSeconds(TimerService.stopwatchTime / 100)
            label: Translation.tr("Stopwatch")
            running: TimerService.stopwatchRunning
            shape: MaterialShape.Shape.Sunny
            bgColor: WidgetTheme.card2
            shapeColor: WidgetTheme.icon2
            onToggle: () => TimerService.toggleStopwatch()
            onReset: () => TimerService.stopwatchReset()
        }

        TimerCard {
            icon: "hourglass_top"
            value: TimerService.formatSeconds(TimerService.countdownSecondsLeft)
            label: Translation.tr("Countdown")
            running: TimerService.countdownRunning
            shape: MaterialShape.Shape.Bun
            onToggle: () => TimerService.toggleCountdown()
            onReset: () => TimerService.resetCountdown()

            RowLayout {
                anchors.fill: parent
                spacing: 4

                Repeater {
                    model: [1, 5]
                    delegate: StyleTile {
                        required property int modelData
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        stockRadius: Appearance.rounding.full
                        stockColor: ColorUtils.transparentize(Appearance.colors.colOnTertiaryContainer, 0.85)

                        StyledText {
                            anchors.centerIn: parent
                            text: "+" + modelData + "m"
                            font.pixelSize: Appearance.font.pixelSize.smallest
                            font.weight: Font.DemiBold
                            color: WidgetTheme.cardText
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: TimerService.addCountdownMinutes(modelData)
                        }
                    }
                }
            }
        }
    }

    WidgetFlipHandle {
        anchorItem: root
        hoverActive: root.containsMouse
        locked: Config.options.background.widgetsLocked
        onClicked: {
            root.isVertical = !root.isVertical;
            root.configEntry.vertical = root.isVertical;
        }
    }
}
