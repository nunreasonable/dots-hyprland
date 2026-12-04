import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

DashboardCard {
    id: root

    readonly property var styles: VisualStyle.styles

    function styleInfo(id) {
        const entry = VisualStyle.entry(id);
        return { name: entry.displayName, icon: entry.icon };
    }

    readonly property var sekaiThemes: [
        { displayName: Translation.tr("Mint"), value: "mint" },
        { displayName: Translation.tr("Indigo"), value: "indigo" },
        { displayName: Translation.tr("Lime"), value: "lime" },
        { displayName: Translation.tr("Rose"), value: "rose" },
        { displayName: Translation.tr("Amber"), value: "amber" },
        { displayName: Translation.tr("Violet"), value: "violet" },
        { displayName: Translation.tr("Monochrome"), value: "mono" },
        { displayName: Translation.tr("Wallpaper"), value: "wallpaper" }
    ]

    readonly property bool sekaipopSelected: Config.options.appearance.visualStyle === "sekaipop"
    readonly property real sekaiRowTarget: sekaipopSelected ? 48 : 0
    property real sekaiRowHeight: sekaiRowTarget

    Behavior on sekaiRowHeight {
        SpringAnimation { spring: 3.2; damping: 0.28 }
    }

    tint: Appearance.colors.colLayer1

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            DashboardIcon {
                shape: MaterialShape.Shape.Gem
                text: "palette"
                iconSize: 26
                fill: 1
                padding: 11
                color: DashboardLook.iconFill(Appearance.colors.colPrimary)
                colSymbol: DashboardLook.iconInk(Appearance.colors.colOnPrimary)
            }

            ColumnLayout {
                spacing: 0

                StyledText {
                    text: Translation.tr("Visual style")
                    font.pixelSize: Appearance.font.pixelSize.larger
                    font.weight: Font.DemiBold
                    color: Appearance.colors.colOnLayer1
                }
                StyledText {
                    text: root.styleInfo(Config.options.appearance.visualStyle).name
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: DashboardLook.subtext(Appearance.colors.colSubtext)
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            StyledFlickable {
                id: stylesFlick
                anchors.fill: parent
                clip: true
                contentWidth: width
                contentHeight: stylesFlow.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height

                Flow {
                    id: stylesFlow
                    width: stylesFlick.width
                    spacing: 8

                    Repeater {
                        model: root.styles

                        delegate: RippleButton {
                            id: option
                            required property string modelData

                            readonly property var info: root.styleInfo(modelData)
                            readonly property bool selected: Config.options.appearance.visualStyle === modelData

                            width: Math.min(optionRow.implicitWidth + 28, stylesFlow.width)
                            implicitHeight: 40
                            buttonRadius: DashboardLook.radius(height / 2)
                            colBackground: selected ? DashboardLook.selected(Appearance.colors.colPrimary) : DashboardLook.chip(Appearance.colors.colSecondaryContainer)
                            colBackgroundHover: selected ? DashboardLook.selected(Appearance.colors.colPrimaryHover) : DashboardLook.chip(Appearance.colors.colSecondaryContainerHover)
                            colRipple: selected ? DashboardLook.selected(Appearance.colors.colPrimaryActive) : DashboardLook.chip(Appearance.colors.colSecondaryContainerActive)
                            downAction: () => {
                                const value = option.modelData;
                                Qt.callLater(() => { Config.options.appearance.visualStyle = value; });
                            }

                            contentItem: Item {
                                RowLayout {
                                    id: optionRow
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: Math.min(implicitWidth, parent.width)
                                    spacing: 8

                                    MaterialSymbol {
                                        text: option.selected ? "check" : option.info.icon
                                        iconSize: 20
                                        fill: 1
                                        color: option.selected ? DashboardLook.onSelected(Appearance.colors.colOnPrimary) : DashboardLook.chipInk(Appearance.colors.colOnSecondaryContainer)
                                    }

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: option.info.name
                                        elide: Text.ElideRight
                                        font.pixelSize: Appearance.font.pixelSize.normal
                                        font.weight: option.selected ? Font.DemiBold : Font.Medium
                                        color: option.selected ? DashboardLook.onSelected(Appearance.colors.colOnPrimary) : DashboardLook.chipInk(Appearance.colors.colOnSecondaryContainer)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            ScrollEdgeFade {
                target: stylesFlick
                fadeSize: 24
                color: Appearance.colors.colLayer1Base
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(0, root.sekaiRowHeight)
            clip: true

            ColumnLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                spacing: 4

                StyledText {
                    text: Translation.tr("SekaiPop theme")
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: DashboardLook.subtext(Appearance.colors.colSubtext)
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 4

                    Repeater {
                        model: root.sekaiThemes

                        delegate: RippleButton {
                            required property var modelData
                            readonly property bool picked: Config.options.appearance.sekaipop.theme === modelData.value

                            implicitWidth: label.implicitWidth + 24
                            implicitHeight: 28
                            buttonRadius: DashboardLook.radius(14)
                            colBackground: picked ? DashboardLook.selected(Appearance.colors.colPrimary) : DashboardLook.chip(Appearance.colors.colSecondaryContainer)
                            colBackgroundHover: picked ? DashboardLook.selected(Appearance.colors.colPrimaryHover) : DashboardLook.chip(Appearance.colors.colSecondaryContainerHover)
                            colRipple: picked ? DashboardLook.selected(Appearance.colors.colPrimaryActive) : DashboardLook.chip(Appearance.colors.colSecondaryContainerActive)
                            downAction: () => {
                                const value = modelData.value;
                                Qt.callLater(() => { Config.options.appearance.sekaipop.theme = value; });
                            }
                            contentItem: StyledText {
                                id: label
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: modelData.displayName
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: picked ? DashboardLook.onSelected(Appearance.colors.colOnPrimary) : DashboardLook.chipInk(Appearance.colors.colOnSecondaryContainer)
                            }
                        }
                    }
                }
            }
        }
    }
}
