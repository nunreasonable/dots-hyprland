import QtQuick
import qs.modules.common
import qs.modules.common.widgets

Rectangle {
    id: root

    property color tint: Appearance.colors.colLayer1
    property real tintOpacity: 0.35
    property real cardRadius: DashboardLook.styled ? DashboardLook.cardRadius : Appearance.rounding.large
    property Item blurSource: null
    property bool accent: false
    property int outer: parent && parent.shown ? (parent.shown.col === 0 ? 5 : 0) | (parent.shown.col + parent.shown.w === 4 ? 10 : 0) : 0
    readonly property bool styled: DashboardLook.styled && !root.blurSource
    readonly property bool accentFill: root.styled && root.accent && !DashboardLook.device && WidgetTheme.iconShape !== "glyph"
    readonly property color fg: root.accentFill ? WidgetTheme.accentContent : "transparent"

    property Item pager: null
    property int animIndex: 0
    readonly property real speed: Math.max(0.5, Config.options.settings.animationSpeed ?? 1)
    property int staggerMs: 45
    property real travelX: 0
    property real travelY: 0

    readonly property string motion: DashboardLook.motion
    readonly property real startScale: root.motion === "" ? 0.25 : root.motion === "slam" ? 1.04 : root.motion === "rise" ? 0.97 : 1
    readonly property real startX: root.motion === "" ? root.travelX : root.motion === "panes" ? Math.sign(root.travelX) * 10 : 0
    readonly property real startY: root.motion === "" ? root.travelY : root.motion === "panes" ? Math.sign(root.travelY) * 10 : root.motion === "rise" ? 12 : 0

    property real animScale: root.startScale
    property real animOpacity: root.motion === "still" ? 1 : 0
    property real offsetX: root.startX
    property real offsetY: root.startY

    function cornerRadius(bit) {
        return DashboardLook.panes && (root.outer & bit) ? DashboardLook.paneOuter : root.cardRadius;
    }

    color: blurSource ? "transparent" : root.accentFill ? WidgetTheme.accent : root.styled ? DashboardLook.fill(tint) : tint
    gradient: root.accentFill && DashboardLook.panes ? MainelTheme.jadeGradient : null
    radius: cardRadius
    topLeftRadius: root.cornerRadius(1)
    topRightRadius: root.cornerRadius(2)
    bottomLeftRadius: root.cornerRadius(4)
    bottomRightRadius: root.cornerRadius(8)

    transformOrigin: Item.Center
    scale: animScale
    opacity: animOpacity
    transform: Translate {
        x: root.offsetX
        y: root.offsetY
    }

    DashboardDecor {
        under: true
        visible: root.styled && kind !== ""
        radius: root.cardRadius
    }

    DashboardDecor {
        visible: root.styled && kind !== ""
        radius: root.cardRadius
    }

    Rectangle {
        anchors.fill: parent
        z: 100
        visible: root.styled && DashboardLook.borderWidth > 0
        color: "transparent"
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
        border.width: DashboardLook.borderWidth
        border.color: DashboardLook.borderColor
        antialiasing: true
    }

    Loader {
        anchors.fill: parent
        anchors.margins: -1
        active: root.blurSource !== null

        sourceComponent: FastBlurred {
            blurSource: root.blurSource
            cardRadius: root.cardRadius + 1
            tint: root.tint
            tintOpacity: root.tintOpacity
            trackX: root.x + root.offsetX + root.animScale
            trackY: root.y + root.offsetY
        }
    }

    SequentialAnimation {
        id: enterAnim
        PauseAnimation { duration: root.animIndex * root.staggerMs }
        ParallelAnimation {
            SpringAnimation { target: root; property: "animScale"; to: 1; spring: 2.6 * root.speed; damping: 0.32 }
            SpringAnimation { target: root; property: "offsetX"; to: 0; spring: 2.6 * root.speed; damping: 0.32 }
            SpringAnimation { target: root; property: "offsetY"; to: 0; spring: 2.6 * root.speed; damping: 0.32 }
            NumberAnimation { target: root; property: "animOpacity"; to: 1; duration: 220 / root.speed; easing.type: Easing.OutQuad }
        }
    }

    SequentialAnimation {
        id: exitAnim
        PauseAnimation { duration: root.animIndex * (root.staggerMs - 4) }
        ParallelAnimation {
            NumberAnimation { target: root; property: "animScale"; to: 0.25; duration: 260 / root.speed; easing.type: Easing.InBack }
            NumberAnimation { target: root; property: "offsetX"; to: root.travelX; duration: 280 / root.speed; easing.type: Easing.InQuad }
            NumberAnimation { target: root; property: "offsetY"; to: root.travelY; duration: 280 / root.speed; easing.type: Easing.InQuad }
            NumberAnimation { target: root; property: "animOpacity"; to: 0; duration: 220 / root.speed; easing.type: Easing.InQuad }
        }
    }

    SequentialAnimation {
        id: styledEnterAnim
        PauseAnimation { duration: root.animIndex * DashboardLook.staggerMs }
        ParallelAnimation {
            NumberAnimation { target: root; property: "animScale"; to: 1; duration: DashboardLook.motionMs; easing.type: root.motion === "rise" ? Easing.OutBack : Easing.OutCubic }
            NumberAnimation { target: root; property: "offsetX"; to: 0; duration: DashboardLook.motionMs; easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "offsetY"; to: 0; duration: DashboardLook.motionMs; easing.type: root.motion === "rise" ? Easing.OutBack : Easing.OutCubic }
            NumberAnimation { target: root; property: "animOpacity"; to: 1; duration: Math.min(120, DashboardLook.motionMs) }
        }
    }

    SequentialAnimation {
        id: styledExitAnim
        PauseAnimation { duration: root.animIndex * DashboardLook.staggerMs }
        ParallelAnimation {
            NumberAnimation { target: root; property: "offsetX"; to: root.startX; duration: 140; easing.type: Easing.InQuad }
            NumberAnimation { target: root; property: "offsetY"; to: root.startY; duration: 140; easing.type: Easing.InQuad }
            NumberAnimation { target: root; property: "animOpacity"; to: 0; duration: 140; easing.type: Easing.InQuad }
        }
    }

    Component.onCompleted: {
        if (root.motion === "")
            enterAnim.start();
        else if (root.motion !== "still")
            styledEnterAnim.start();
    }

    Connections {
        target: root.pager
        ignoreUnknownSignals: true
        function onPageExitRequested() {
            if (root.motion === "")
                exitAnim.restart();
            else if (root.motion !== "still")
                styledExitAnim.restart();
        }
    }
}
