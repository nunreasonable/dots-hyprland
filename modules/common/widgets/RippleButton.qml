import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls

/**
 * A button with ripple effect similar to in Material Design.
 */
Button {
    id: root
    property bool toggled
    property string buttonText
    property bool pointingHandCursor: true
    property real buttonRadius: Appearance?.rounding?.small ?? 4
    property real buttonRadiusPressed: buttonRadius
    property real buttonEffectiveRadius: root.down ? root.buttonRadiusPressed : root.buttonRadius
    property int rippleDuration: 1200
    property bool rippleEnabled: !PanelTheme.styled || StyleTheme.smoothMotion
    property bool styleShape: true
    readonly property bool styleActive: PanelTheme.styled && root.styleShape
    readonly property bool styleFilled: root.styleActive && (root.toggled || root.colBackground.a > 0.4)
    property bool styleSelection: false
    readonly property bool styleSelected: root.styleFilled && root.styleSelection && root.toggled
    readonly property bool styleNeutral: root.styleFilled && !root.toggled && PanelTheme.neutral(root.colBackground)
    property var downAction // When left clicking (down)
    property var releaseAction // When left clicking (release)
    property var altAction // When right clicking
    property var middleClickAction // When middle clicking

    property color colBackground: ColorUtils.transparentize(Appearance?.colors.colLayer1Hover, 1) || "transparent"
    property color colBackgroundHover: Appearance?.colors.colLayer1Hover ?? "#E5DFED"
    property color colBackgroundToggled: Appearance?.colors.colPrimary ?? "#65558F"
    property color colBackgroundToggledHover: Appearance?.colors.colPrimaryHover ?? "#77699C"
    property color colRipple: Appearance?.colors.colLayer1Active ?? "#D6CEE2"
    property color colRippleToggled: Appearance?.colors.colPrimaryActive ?? "#D6CEE2"

    opacity: root.enabled ? 1 : 0.4
    property color buttonColor: ColorUtils.transparentize(root.toggled ? 
        (root.hovered ? colBackgroundToggledHover : 
            colBackgroundToggled) :
        (root.hovered ? colBackgroundHover : 
            colBackground), root.enabled ? 0 : 1)
    property color rippleColor: root.toggled ? colRippleToggled : colRipple

    function startRipple(x, y) {
        const stateY = buttonBackground.y;
        if (!ripple.animations)
            ripple.animations = rippleAnimations.createObject(ripple);
        const rippleAnim = ripple.animations;
        rippleAnim.x = x;
        rippleAnim.y = y - stateY;

        const dist = (ox,oy) => ox*ox + oy*oy
        const stateEndY = stateY + buttonBackground.height
        rippleAnim.radius = Math.sqrt(Math.max(dist(0, stateY), dist(0, stateEndY), dist(width, stateY), dist(width, stateEndY)))

        rippleAnim.fade.stop();
        rippleAnim.grow.restart();
    }

    component RippleAnim: NumberAnimation {
        duration: rippleDuration
        easing.type: Appearance?.animation.elementMoveEnter.type
        easing.bezierCurve: Appearance?.animationCurves.standardDecel
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: root.pointingHandCursor ? Qt.PointingHandCursor : Qt.ArrowCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: (event) => { 
            if(event.button === Qt.RightButton) {
                if (root.altAction) root.altAction(event);
                return;
            }
            if(event.button === Qt.MiddleButton) {
                if (root.middleClickAction) root.middleClickAction();
                return;
            }
            root.down = true
            if (root.downAction) root.downAction();
            if (!root.rippleEnabled) return;
            const {x,y} = event
            startRipple(x, y)
        }
        onReleased: (event) => {
            root.down = false
            if (event.button != Qt.LeftButton) return;
            if (root.releaseAction) root.releaseAction();
            root.click() // Because the MouseArea already consumed the event
            if (!root.rippleEnabled) return;
            ripple.animations?.fade.restart();
        }
        onCanceled: (event) => {
            root.down = false
            if (!root.rippleEnabled) return;
            ripple.animations?.fade.restart();
        }
    }

    QtObject {
        id: ripple
        property real x
        property real y
        property real opacity: 0
        property real implicitWidth: 0
        property real implicitHeight: 0
        property QtObject animations: null
    }

    Component {
        id: rippleAnimations

        QtObject {
            id: rippleAnim

            property real x
            property real y
            property real radius

            readonly property NumberAnimation fade: RippleAnim {
                duration: rippleDuration * 2
                target: ripple
                property: "opacity"
                to: 0
            }

            readonly property SequentialAnimation grow: SequentialAnimation {
                PropertyAction {
                    target: ripple
                    property: "x"
                    value: rippleAnim.x
                }
                PropertyAction {
                    target: ripple
                    property: "y"
                    value: rippleAnim.y
                }
                PropertyAction {
                    target: ripple
                    property: "opacity"
                    value: 1
                }
                ParallelAnimation {
                    RippleAnim {
                        target: ripple
                        properties: "implicitWidth,implicitHeight"
                        from: 0
                        to: rippleAnim.radius * 2
                    }
                }
            }
        }
    }

    background: Rectangle {
        id: buttonBackground
        radius: root.styleActive ? PanelTheme.controlRadius(root.buttonEffectiveRadius) : root.buttonEffectiveRadius
        implicitHeight: 30

        color: styleDecor.fills ? "transparent" : root.styleSelected ? (root.hovered ? ColorUtils.mix(PanelTheme.selected, PanelTheme.selectedText, 0.9) : PanelTheme.selected) : root.styleNeutral && PanelTheme.tokens.control !== undefined ? (root.hovered ? ColorUtils.mix(PanelTheme.control(root.buttonColor), PanelTheme.controlText, 0.9) : PanelTheme.control(root.buttonColor)) : root.buttonColor
        border.width: root.styleFilled ? PanelTheme.controlBorderWidth : 0
        border.color: PanelTheme.controlBorderColor

        StyleDecor {
            id: styleDecor
            kind: root.styleSelected ? PanelTheme.selectedDecor : root.styleFilled ? PanelTheme.controlDecor : ""
            radius: buttonBackground.radius
            borderWidth: buttonBackground.border.width
            pressed: root.down || root.toggled
            capColor: root.styleNeutral || root.styleSelected ? "transparent" : root.buttonColor
        }
        Behavior on color {
            animation: Appearance?.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        Loader {
            anchors.fill: parent
            active: ripple.opacity > 0
            sourceComponent: Item {
                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: buttonBackground.width
                        height: buttonBackground.height
                        radius: buttonBackground.radius
                    }
                }

                Item {
                    x: ripple.x
                    y: ripple.y
                    width: ripple.implicitWidth
                    height: ripple.implicitHeight
                    opacity: ripple.opacity
                    visible: width > 0 && height > 0

                    RadialGradient {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: root.rippleColor }
                            GradientStop { position: 0.3; color: root.rippleColor }
                            GradientStop { position: 0.5; color: Qt.rgba(root.rippleColor.r, root.rippleColor.g, root.rippleColor.b, 0) }
                        }
                    }

                    transform: Translate {
                        x: -ripple.implicitWidth / 2
                        y: -ripple.implicitHeight / 2
                    }
                }
            }
        }
    }

    contentItem: StyledText {
        text: root.buttonText
    }
}
