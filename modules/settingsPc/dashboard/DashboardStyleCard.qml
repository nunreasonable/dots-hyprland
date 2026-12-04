import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

DashboardCard {
    id: root

    readonly property var styleOptions: [
        { value: "default", name: Translation.tr("Default"), detail: Translation.tr("Full overlay panel"), icon: "settings_panorama", shape: MaterialShape.Shape.Cookie9Sided },
        { value: "minimal", name: Translation.tr("Minimal"), detail: Translation.tr("Compact overlay panel"), icon: "settings_heart", shape: MaterialShape.Shape.Clover4Leaf },
        { value: "dashboard", name: Translation.tr("Dashboard"), detail: Translation.tr("Floating window with cards"), icon: "dashboard", shape: MaterialShape.Shape.SoftBurst }
    ]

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
                text: "settings"
                iconSize: 26
                fill: 1
                padding: 11
                color: DashboardLook.iconFill(Appearance.colors.colPrimary)
                colSymbol: DashboardLook.iconInk(Appearance.colors.colOnPrimary)
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("Settings Panel")
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.larger
                    font.weight: Font.DemiBold
                    color: Appearance.colors.colOnLayer1
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    StyledText {
                        Layout.fillWidth: true
                        text: Config.options.settings.style === "dashboard" ? Translation.tr("Animation speed") : Translation.tr("Choose how settings open")
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        color: DashboardLook.subtext(Appearance.colors.colSubtext)
                    }

                    Row {
                        visible: Config.options.settings.style === "dashboard"
                        spacing: 4

                        Repeater {
                            model: [
                                { value: 1, label: "1x" },
                                { value: 1.5, label: "1.5x" },
                                { value: 2, label: "2x" },
                                { value: 3, label: "3x" }
                            ]

                            delegate: RippleButton {
                                required property var modelData
                                readonly property bool picked: (Config.options.settings.animationSpeed ?? 1) === modelData.value

                                implicitWidth: 36
                                implicitHeight: 24
                                buttonRadius: DashboardLook.radius(12)
                                colBackground: picked ? DashboardLook.selected(Appearance.colors.colPrimary) : DashboardLook.chip(Appearance.colors.colSecondaryContainer)
                                colBackgroundHover: picked ? DashboardLook.selected(Appearance.colors.colPrimaryHover) : DashboardLook.chip(Appearance.colors.colSecondaryContainerHover)
                                colRipple: picked ? DashboardLook.selected(Appearance.colors.colPrimaryActive) : DashboardLook.chip(Appearance.colors.colSecondaryContainerActive)
                                downAction: () => {
                                    const value = modelData.value;
                                    Qt.callLater(() => { Config.options.settings.animationSpeed = value; });
                                }
                                contentItem: StyledText {
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    text: modelData.label
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    color: picked ? DashboardLook.onSelected(Appearance.colors.colOnPrimary) : DashboardLook.chipInk(Appearance.colors.colOnSecondaryContainer)
                                }
                                StyledToolTip {
                                    text: Translation.tr("Animation speed")
                                }
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            Repeater {
                model: styleOptions

                delegate: RippleButton {
                    id: option
                    required property var modelData

                    readonly property bool selected: Config.options.settings.style === modelData.value

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    buttonRadius: DashboardLook.radius(Appearance.rounding.large)
                    colBackground: selected ? DashboardLook.selected(Appearance.colors.colPrimary) : DashboardLook.chip(Appearance.colors.colSecondaryContainer)
                    colBackgroundHover: selected ? DashboardLook.selected(Appearance.colors.colPrimaryHover) : DashboardLook.chip(Appearance.colors.colSecondaryContainerHover)
                    colRipple: selected ? DashboardLook.selected(Appearance.colors.colPrimaryActive) : DashboardLook.chip(Appearance.colors.colSecondaryContainerActive)
                    downAction: () => {
                        const value = modelData.value;
                        Qt.callLater(() => { Config.options.settings.style = value; });
                    }

                    contentItem: ColumnLayout {
                        spacing: 8

                        Item { Layout.fillHeight: true }

                        DashboardIcon {
                            Layout.alignment: Qt.AlignHCenter
                            shape: option.modelData.shape
                            text: option.modelData.icon
                            iconSize: 34
                            fill: 1
                            padding: 16
                            color: DashboardLook.iconFill(option.selected ? Appearance.colors.colOnPrimary : Appearance.colors.colPrimary)
                            colSymbol: DashboardLook.iconInk(option.selected ? Appearance.colors.colPrimary : Appearance.colors.colOnPrimary)
                        }

                        StyledText {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: option.modelData.name
                            font.pixelSize: Appearance.font.pixelSize.larger
                            font.weight: Font.DemiBold
                            color: option.selected ? DashboardLook.onSelected(Appearance.colors.colOnPrimary) : DashboardLook.chipInk(Appearance.colors.colOnSecondaryContainer)
                        }

                        StyledText {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            text: option.modelData.detail
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: option.selected ? DashboardLook.onSelected(Appearance.colors.colOnPrimary) : DashboardLook.chipInk(Appearance.colors.colOnSecondaryContainer)
                            opacity: 0.8
                        }

                        Item { Layout.fillHeight: true }

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.bottomMargin: 8
                            implicitWidth: 26
                            implicitHeight: 26
                            radius: DashboardLook.radius(13)
                            color: option.selected ? DashboardLook.onSelected(Appearance.colors.colOnPrimary) : "transparent"
                            border.width: option.selected ? 0 : 2
                            border.color: Appearance.colors.colOnSecondaryContainer

                            MaterialSymbol {
                                anchors.centerIn: parent
                                visible: option.selected
                                text: "check"
                                iconSize: 18
                                color: Appearance.colors.colPrimary
                            }
                        }
                    }
                }
            }
        }
    }
}
