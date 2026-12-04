import qs.modules.common
import QtQuick
import QtQuick.Controls

/**
 * Material 3 switch. See https://m3.material.io/components/switch/overview
 */
Switch {
    id: root
    property real scale: 0.75 // Default in m3 spec is huge af
    implicitHeight: 32 * root.scale
    implicitWidth: 52 * root.scale
    property color activeColor: Appearance?.colors.colPrimary ?? "#685496"
    property color inactiveColor: Appearance?.colors.colSurfaceContainerHighest ?? "#45464F"
    readonly property string kind: PanelTheme.switchKind
    readonly property real inset: root.kind === "slide" ? 2 : 4 * root.scale
    readonly property real thumbSize: root.height - root.inset * 2
    readonly property real thumbWidth: root.kind === "slide" ? root.width * 0.5 - root.inset : root.thumbSize

    PointingHandInteraction {}

    // Custom track styling
    background: Rectangle {
        width: parent.width
        height: parent.height
        radius: root.kind ? PanelTheme.controlRadius(height / 2) : Appearance?.rounding.full ?? 9999
        color: !root.kind ? (root.checked ? root.activeColor : root.inactiveColor) : switchDecor.fills ? "transparent" : root.checked && root.kind !== "slide" ? PanelTheme.selected : PanelTheme.track
        border.width: root.kind ? PanelTheme.controlBorderWidth : 2 * root.scale
        border.color: root.kind ? PanelTheme.controlBorderColor : root.checked ? root.activeColor : Appearance.m3colors.m3outline

        StyleDecor {
            id: switchDecor
            kind: root.kind === "slide" ? "engraved" : root.checked ? PanelTheme.selectedDecor : root.kind === "water" ? "glass" : ""
            radius: parent.radius
        }

        AparelhoLed {
            visible: root.kind === "slide"
            on: root.checked
            size: 5
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? root.width * 0.25 - width / 2 : root.width * 0.75 - width / 2
        }

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
        Behavior on border.color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
    }

    // Custom thumb styling
    indicator: Rectangle {
        width: root.kind ? root.thumbWidth : (root.pressed || root.down) ? (28 * root.scale) : root.checked ? (24 * root.scale) : (16 * root.scale)
        height: root.kind ? root.thumbSize : (root.pressed || root.down) ? (28 * root.scale) : root.checked ? (24 * root.scale) : (16 * root.scale)
        radius: root.kind ? PanelTheme.controlRadius(height / 2) : Appearance.rounding.full
        color: root.kind ? (root.checked && root.kind !== "slide" ? PanelTheme.selectedText : PanelTheme.thumb) : root.checked ? Appearance.m3colors.m3onPrimary : Appearance.m3colors.m3outline
        border.width: root.kind === "slide" ? 1 : 0
        border.color: StyleTheme.current.edgeDark ?? "transparent"
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: root.kind ? (root.checked ? root.width - root.thumbWidth - root.inset : root.inset) : root.checked ? ((root.pressed || root.down) ? (22 * root.scale) : 24 * root.scale) : ((root.pressed || root.down) ? (2 * root.scale) : 8 * root.scale)

        Behavior on anchors.leftMargin {
            NumberAnimation {
                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
            }
        }
        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
    }
}
