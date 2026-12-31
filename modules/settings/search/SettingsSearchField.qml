import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.settingsPc.dashboard

Rectangle {
    id: root

    property alias text: input.text
    readonly property bool typing: input.activeFocus
    readonly property Item inputItem: input
    property string placeholder: Translation.tr("Search settings")
    property color ink: Appearance.colors.colOnLayer1
    property color inkWeak: DashboardLook.subtext(Appearance.colors.colSubtext)
    property color accent: DashboardLook.selected(Appearance.colors.colPrimary)

    signal shortcutUsed
    signal moved(int step)
    signal accepted
    signal dismissed

    function focusInput() {
        input.forceActiveFocus();
    }

    function type(character) {
        input.text += character;
        input.cursorPosition = input.text.length;
        Qt.callLater(root.focusInput);
    }

    implicitHeight: 44
    implicitWidth: 360
    radius: DashboardLook.radius(height / 2)
    color: DashboardLook.fill(Appearance.colors.colLayer1)
    border.width: root.typing ? 2 : DashboardLook.borderWidth
    border.color: root.typing ? root.accent : DashboardLook.borderColor

    Shortcut {
        sequences: ["Ctrl+K", "Ctrl+F"]
        onActivated: {
            root.shortcutUsed();
            input.selectAll();
            root.focusInput();
        }
    }

    DashboardDecor {
        radius: root.radius
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onClicked: root.focusInput()
    }

    MaterialSymbol {
        id: searchIcon
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        text: "search"
        iconSize: Appearance.font.pixelSize.larger
        color: root.typing ? DashboardLook.ink(root.accent) : root.inkWeak
    }

    TextInput {
        id: input
        anchors.left: searchIcon.right
        anchors.leftMargin: 10
        anchors.right: clearButton.visible ? clearButton.left : hint.visible ? hint.left : parent.right
        anchors.rightMargin: clearButton.visible ? 4 : 14
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        selectByMouse: true
        font.pixelSize: Appearance.font.pixelSize.normal
        font.family: Appearance.font.family.main
        color: root.ink
        selectionColor: root.accent
        selectedTextColor: DashboardLook.onSelected(Appearance.colors.colOnPrimary)

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                if (input.text !== "")
                    input.text = "";
                else
                    root.dismissed();
            } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
                root.moved(event.key === Qt.Key_Down ? 1 : -1);
            } else if (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp) {
                root.moved(event.key === Qt.Key_PageDown ? 6 : -6);
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.accepted();
            } else {
                return;
            }
            event.accepted = true;
        }

        StyledText {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            visible: input.text === ""
            text: root.placeholder
            elide: Text.ElideRight
            font.pixelSize: Appearance.font.pixelSize.normal
            color: root.inkWeak
        }
    }

    StyledText {
        id: hint
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text === "" && !root.typing && root.width >= 220
        text: "Ctrl+K"
        font.pixelSize: Appearance.font.pixelSize.smaller
        color: root.inkWeak
        opacity: 0.8
    }

    RippleButton {
        id: clearButton
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text !== ""
        focusPolicy: Qt.NoFocus
        implicitWidth: 32
        implicitHeight: 32
        buttonRadius: DashboardLook.radius(16)
        colBackground: "transparent"
        onClicked: {
            input.text = "";
            root.focusInput();
        }
        contentItem: Item {
            MaterialSymbol {
                anchors.centerIn: parent
                text: "close"
                iconSize: Appearance.font.pixelSize.larger
                color: root.ink
            }
        }
    }
}
