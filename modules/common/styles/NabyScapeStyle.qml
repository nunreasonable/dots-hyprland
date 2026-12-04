import QtQuick
import qs.services

StyleValues {
    key: "nabyscape"
    displayName: "NabyScape"
    icon: "toolbar"
    hint: Translation.tr("NabyScape puts a black island at the top of the screen, inspired by NabyScape by BillyNabil. On Windows it also swaps ii's bar for the Windows taskbar until you switch to another style")
    island: true

    widgets.styled: true
    widgets.card: "#000000"
    widgets.cardText: "#ffffff"
    widgets.tile: Qt.rgba(1, 1, 1, 0.09)
    widgets.tileText: "#ffffff"
    widgets.tileRadius: 16
    widgets.accent: "#ffffff"
    widgets.accentContent: "#000000"
    widgets.iconShape: "circle"
}
