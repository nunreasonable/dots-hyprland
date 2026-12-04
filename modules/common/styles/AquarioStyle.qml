import QtQuick
import qs.modules.common
import qs.services

StyleValues {
    key: "aquario"
    displayName: "Aquário"
    icon: "water_drop"
    hint: Translation.tr("Aquário turns the shell into glossy glass where every level is water: volume, brightness, battery and workspaces fill up and ripple when they change. Turn on transparency for blurred glass")
    layout: "end4pc"
    selectable: true
    preset: ({
            "background.widgets.clock.style": ["digital", "cookie"]
        })

    surface.frame: true
    surface.borderWidth: 1
    surface.borderColor: AquarioTheme.rimOuter
    surface.ringWidth: 2
    surface.ringColor: AquarioTheme.rimInner
    surface.fill: AquarioTheme.card
    surface.fillHover: AquarioTheme.cardHover
    surface.radiusOuter: 28
    surface.radiusInner: Appearance.rounding.full

    type.ui: AquarioTheme.font
    type.display: AquarioTheme.font
    type.numbers: AquarioTheme.font
    type.uiAxes: ({})
    type.displayAxes: ({})
    type.numbersAxes: ({})

    palette.accent: AquarioTheme.waterDeep
    palette.onAccent: AquarioTheme.onWater
    palette.text: AquarioTheme.text
    palette.scheme: AquarioTheme.scheme

    widgets.styled: true
    widgets.card: AquarioTheme.glassSolid
    widgets.cardText: AquarioTheme.text
    widgets.tile: AquarioTheme.card
    widgets.tileText: AquarioTheme.text
    widgets.tileRadius: 18
    widgets.tileDecor: "glass"
    widgets.accent: AquarioTheme.waterDeep
    widgets.accentContent: AquarioTheme.onWater
    widgets.accentText: AquarioTheme.dark ? AquarioTheme.waterTop : AquarioTheme.waterDeep
    widgets.iconShape: "circle"
    widgets.levels: "water"

    panels.styled: true
    panels.text: AquarioTheme.text
    panels.textWeak: AquarioTheme.textWeak
    panels.card: AquarioTheme.card
    panels.cardRadius: 18
    panels.cardDecor: "glass"
    panels.controlText: AquarioTheme.text
    panels.controlDecor: "glass"
    panels.selected: AquarioTheme.cellTop
    panels.selectedText: AquarioTheme.onCell
    panels.selectedKind: "water"
    panels.headingColor: AquarioTheme.text
    panels.rule: AquarioTheme.rimOuter
    panels.switchKind: "water"
    panels.thumb: AquarioTheme.textWeak
    panels.field: AquarioTheme.card
}
