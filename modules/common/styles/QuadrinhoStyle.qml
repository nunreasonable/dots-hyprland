import QtQuick
import qs.modules.common
import qs.services

StyleValues {
    key: "quadrinho"
    displayName: "Quadrinho"
    icon: "comic_bubble"
    hint: Translation.tr("Quadrinho turns the desktop into a manga page: inked panels, screentone and notifications in speech balloons. In dark mode the pages turn black, like a flashback")
    layout: "end4pc"
    preset: ({
            "bar.cornerStyle": [2, 0],
            "bar.frameColor": ["layer0", "black"],
            "background.widgets.clock.style": ["digital", "cookie"],
            "dock.radius": [0, 23],
            "dock.borderWidth": [3, 1],
            "dock.borderColor": ["onLayer0", "layer0Border"]
        })

    surface.frame: true
    surface.borderWidth: QuadrinhoTheme.line
    surface.borderColor: QuadrinhoTheme.ink
    surface.fill: QuadrinhoTheme.paper
    surface.fillHover: QuadrinhoTheme.scheme.m3surfaceContainer
    surface.radiusOuter: 0
    surface.radiusInner: 0
    surface.gap: QuadrinhoTheme.gutterWide + 10

    elevation.kind: "none"

    type.ui: QuadrinhoTheme.uiFont
    type.display: QuadrinhoTheme.sfxFont
    type.numbers: QuadrinhoTheme.uiFont
    type.uiAxes: ({})
    type.displayAxes: ({})
    type.numbersAxes: ({})

    motion.profile: "snappy"

    palette.accent: QuadrinhoTheme.ink
    palette.onAccent: QuadrinhoTheme.paper
    palette.text: QuadrinhoTheme.ink
    palette.scheme: QuadrinhoTheme.scheme

    widgets.styled: true
    widgets.card: QuadrinhoTheme.paper
    widgets.cardText: QuadrinhoTheme.ink
    widgets.tile: QuadrinhoTheme.paper
    widgets.tileText: QuadrinhoTheme.ink
    widgets.tileRadius: 0
    widgets.tileBorderWidth: 2
    widgets.tileBorderColor: QuadrinhoTheme.ink
    widgets.tileDecor: "tone"
    widgets.gap: QuadrinhoTheme.gutter
    widgets.accent: QuadrinhoTheme.spot
    widgets.accentContent: QuadrinhoTheme.spotText
    widgets.accentText: QuadrinhoTheme.ink
    widgets.icon: QuadrinhoTheme.ink
    widgets.iconContent: QuadrinhoTheme.paper
    widgets.iconShape: "square"

    panels.styled: true
    panels.text: QuadrinhoTheme.ink
    panels.textWeak: QuadrinhoTheme.ink
    panels.card: QuadrinhoTheme.paper
    panels.cardRadius: 0
    panels.cardBorderWidth: 2
    panels.cardBorderColor: QuadrinhoTheme.ink
    panels.cardDecor: "tone"
    panels.control: QuadrinhoTheme.paper
    panels.controlText: QuadrinhoTheme.ink
    panels.controlRadius: 0
    panels.controlBorderWidth: 2
    panels.controlBorderColor: QuadrinhoTheme.ink
    panels.selected: QuadrinhoTheme.ink
    panels.selectedText: QuadrinhoTheme.paper
    panels.selectedKind: "fill"
    panels.accent: QuadrinhoTheme.ink
    panels.accentText: QuadrinhoTheme.paper
    panels.heading: "caption"
    panels.headingColor: QuadrinhoTheme.ink
    panels.rule: QuadrinhoTheme.ink
    panels.switchKind: "box"
    panels.track: QuadrinhoTheme.paper
    panels.thumb: QuadrinhoTheme.ink
    panels.field: QuadrinhoTheme.paper
}
