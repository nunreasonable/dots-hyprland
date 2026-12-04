import QtQuick

QtObject {
    property string key: "ii"
    property string displayName: key
    property string reportName: displayName
    property string icon: "palette"
    property string hint: ""
    property bool selectable: true
    property string layout: "ii"
    property string settingsLayout: "end4pc"
    property bool island: false
    property bool dark: true
    property bool light: true
    property var preset: ({})

    component SurfaceTokens: QtObject {
        property bool frame: false
        property bool barStrip: true
        property int borderWidth: 0
        property var borderColor
        property int ringWidth: 0
        property var ringColor
        property var fill
        property var fillHover
        property var radiusOuter
        property var radiusInner
        property var gap
    }

    component ElevationTokens: QtObject {
        property string kind: "soft"
        property int x: 0
        property int y: 0
        property var color
    }

    component TypeTokens: QtObject {
        property string ui: ""
        property string display: ""
        property string numbers: ""
        property var uiAxes
        property var displayAxes
        property var numbersAxes
    }

    component MotionTokens: QtObject {
        property string profile: "expressive"
        property var wallpaperTransitions
    }

    component TextureTokens: QtObject {
        property string source: ""
        property real opacity: 1
    }

    component PaletteTokens: QtObject {
        property var accent
        property var onAccent
        property var text
        property var scheme
    }

    component WidgetTokens: QtObject {
        property bool styled: false
        property var card
        property var cardText
        property var tile
        property var tileText
        property var tileRadius
        property int tileBorderWidth: 0
        property var tileBorderColor
        property string tileDecor: ""
        property var gap
        property var accent
        property var accentContent
        property var accentText
        property var icon
        property var iconContent
        property string iconShape: "cookie"
        property bool panes: false
        property string levels: ""
        property bool lcd: false
    }

    component PanelTokens: QtObject {
        property bool styled: false
        property var text
        property var textWeak
        property var card
        property var cardRadius
        property int cardBorderWidth: 0
        property var cardBorderColor
        property string cardDecor: ""
        property var control
        property var controlText
        property var controlRadius
        property int controlBorderWidth: 0
        property var controlBorderColor
        property string controlDecor: ""
        property var selected
        property var selectedText
        property string selectedKind: ""
        property var accent
        property var accentText
        property string heading: ""
        property string headingCase: ""
        property var headingColor
        property var rule
        property string switchKind: ""
        property var track
        property var thumb
        property string fieldKind: ""
        property var field
    }

    property SurfaceTokens surface: SurfaceTokens {}
    property ElevationTokens elevation: ElevationTokens {}
    property TypeTokens type: TypeTokens {}
    property MotionTokens motion: MotionTokens {}
    property TextureTokens texture: TextureTokens {}
    property PaletteTokens palette: PaletteTokens {}
    property WidgetTokens widgets: WidgetTokens {}
    property PanelTokens panels: PanelTokens {}
}
