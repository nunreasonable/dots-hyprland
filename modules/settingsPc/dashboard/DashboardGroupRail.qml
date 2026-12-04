import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

ColumnLayout {
    id: root

    property var groups: []
    property string current: ""
    property var dimmed: ({})
    readonly property real speed: Math.max(0.5, Config.options.settings.animationSpeed ?? 1)
    readonly property int minGap: 6
    readonly property int maxGap: 14
    readonly property real boxSize: Math.max(44, Math.min(64, (height - minGap * (groups.length - 1)) / Math.max(1, groups.length)))

    signal picked(string id)

    spacing: groups.length > 1 ? Math.min(maxGap, Math.max(minGap, (height - boxSize * groups.length) / (groups.length - 1))) : 0

    Repeater {
        model: root.groups

        delegate: Item {
            id: box

            required property var modelData
            readonly property bool on: root.current === modelData.id
            readonly property bool dim: root.dimmed[modelData.id] ?? false
            readonly property color container: DashboardLook.chip(modelData.container)
            readonly property color ink: DashboardLook.chipInk(modelData.onContainer)
            readonly property color accent: DashboardLook.selected(modelData.accent)
            readonly property color accentInk: DashboardLook.onSelected(modelData.onAccent)

            Layout.alignment: Qt.AlignHCenter
            implicitWidth: root.boxSize
            implicitHeight: root.boxSize
            opacity: dim ? 0.35 : 1

            Behavior on opacity {
                NumberAnimation { duration: 150 }
            }

            Item {
                id: lift
                anchors.fill: parent

                StyledRectangularShadow {
                    target: plate
                    visible: !DashboardLook.styled || StyleTheme.softShadow
                    opacity: box.on ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation { duration: 200 }
                    }
                }

                Rectangle {
                    id: plate
                    anchors.fill: parent
                    radius: button.buttonRadius
                    color: "transparent"

                    DashboardDecor {
                        under: true
                        radius: plate.radius
                    }
                }

                RippleButton {
                    id: button
                    anchors.fill: parent
                    toggled: box.on
                    buttonRadius: DashboardLook.radius(box.on ? 22 : 14)
                    colBackground: box.container
                    colBackgroundHover: ColorUtils.mix(box.container, box.ink, 0.9)
                    colRipple: ColorUtils.mix(box.container, box.ink, 0.8)
                    colBackgroundToggled: box.accent
                    colBackgroundToggledHover: ColorUtils.mix(box.accent, box.accentInk, 0.9)
                    colRippleToggled: ColorUtils.mix(box.accent, box.accentInk, 0.8)
                    onClicked: root.picked(box.modelData.id)

                    DashboardFrame {
                        target: parent
                        x: 0
                        y: 0
                        radius: parent.buttonRadius
                    }

                    Behavior on buttonRadius {
                        SpringAnimation { spring: 4 * root.speed; damping: 0.22 }
                    }

                    topPadding: 2
                    bottomPadding: 2
                    contentItem: ColumnLayout {
                        spacing: 1

                        Item {
                            Layout.fillHeight: true
                        }

                        MaterialSymbol {
                            Layout.alignment: Qt.AlignHCenter
                            text: box.modelData.icon
                            iconSize: Appearance.font.pixelSize.huge
                            fill: box.on ? 1 : 0
                            rotation: box.modelData.rotation ?? 0
                            color: box.on ? box.accentInk : box.ink
                        }

                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: root.boxSize - 6
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            lineHeight: 0.85
                            text: box.modelData.name
                            font.pixelSize: Appearance.font.pixelSize.smallest
                            font.weight: Font.DemiBold
                            color: box.on ? box.accentInk : box.ink
                        }

                        Item {
                            Layout.fillHeight: true
                        }
                    }
                }

                Rectangle {
                    visible: box.modelData.count > 0
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: -5
                    anchors.rightMargin: -5
                    implicitHeight: 20
                    implicitWidth: Math.max(20, badgeText.implicitWidth + 10)
                    radius: DashboardLook.radius(10)
                    color: Appearance.m3colors.m3surfaceContainerHighest
                    border.width: DashboardLook.borderWidth
                    border.color: DashboardLook.borderColor

                    StyledText {
                        id: badgeText
                        anchors.centerIn: parent
                        font.family: DashboardLook.device ? Appearance.font.family.main : defaultFont
                        text: box.modelData.count
                        font.pixelSize: Appearance.font.pixelSize.smallest
                        font.weight: Font.Bold
                        color: Appearance.m3colors.m3onSurface
                    }
                }
            }
        }
    }

    Item {
        Layout.fillHeight: true
    }
}
