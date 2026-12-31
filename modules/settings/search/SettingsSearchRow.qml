import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.settingsPc.dashboard

Rectangle {
    id: root

    required property var modelData
    required property int index
    property QtObject catalog: null
    property string page: ""
    property color rowColor
    property color rowColorHover

    readonly property bool selected: ListView.isCurrentItem
    readonly property var control: root.catalog.controlFor(root.modelData)
    readonly property var blocker: root.catalog.blockerOf(root.modelData)
    readonly property var blockerControl: root.blocker ? root.catalog.controlFor(root.blocker.entry) : null
    readonly property bool blockerIsSwitch: typeof root.blocker?.value === "boolean" && root.blockerControl?.type === "switch"
    readonly property string kind: {
        if (root.blocker)
            return "blocked";
        const type = root.control?.type ?? "";
        if (["switch", "spin", "slider", "text", "action"].includes(type))
            return type;
        const listed = root.modelData.type === "select" || root.modelData.type === "combo" || root.modelData.type === "palette";
        return listed && root.control?.options?.[0]?.displayName !== undefined ? "combo" : "open";
    }
    readonly property string reason: {
        if (!root.blocker)
            return "";
        const name = [root.blocker.entry.section, root.blocker.entry.title].filter(part => part).join(" › ");
        if (root.blocker.widget)
            return Translation.tr("Needs “%1” in the bar").arg(root.blocker.widget);
        if (root.blocker.value === undefined)
            return Translation.tr("Depends on “%1”").arg(name);
        if (root.blockerIsSwitch)
            return (root.blocker.value ? Translation.tr("Needs “%1” turned on") : Translation.tr("Needs “%1” turned off")).arg(name);
        const option = (root.blockerControl?.options ?? []).find(option => option.value === root.blocker.value);
        return Translation.tr("Needs “%1” set to “%2”").arg(name).arg(option?.displayName ?? root.blocker.value);
    }

    signal opened(var entry)

    function activate() {
        if (root.kind === "switch")
            Qt.callLater(root.control.set, !root.control.get());
        else
            root.opened(root.blocker ? root.blocker.entry : root.modelData);
    }

    implicitHeight: 64
    radius: DashboardLook.styled ? DashboardLook.cardRadius : Appearance.rounding.normal
    color: rowArea.containsMouse ? DashboardLook.fill(root.rowColorHover) : DashboardLook.fill(root.rowColor)
    border.width: root.selected ? 2 : DashboardLook.borderWidth
    border.color: root.selected ? DashboardLook.selected(Appearance.colors.colPrimary) : DashboardLook.borderColor

    MouseArea {
        id: rowArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.opened(root.blocker ? root.blocker.entry : root.modelData)
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 14
        spacing: 12

        Rectangle {
            implicitWidth: 40
            implicitHeight: 40
            radius: DashboardLook.radius(20)
            color: DashboardLook.iconFill(Appearance.colors.colSecondaryContainer)
            opacity: root.blocker ? 0.5 : 1

            MaterialSymbol {
                anchors.centerIn: parent
                text: root.modelData.icon ?? "tune"
                iconSize: 22
                fill: 1
                color: DashboardLook.iconInk(Appearance.colors.colOnSecondaryContainer)
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            StyledText {
                Layout.fillWidth: true
                text: root.modelData.title
                elide: Text.ElideRight
                font.pixelSize: Appearance.font.pixelSize.normal
                font.weight: Font.DemiBold
                color: Appearance.colors.colOnLayer1
                opacity: root.blocker ? 0.6 : 1
            }

            StyledText {
                Layout.fillWidth: true
                text: root.blocker ? (root.reason.includes(root.modelData.section) ? "" : root.modelData.section + " · ") + root.reason : [root.page, root.modelData.section].filter((part, i, parts) => part && parts.indexOf(part) === i).join(" › ")
                elide: Text.ElideRight
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: root.blocker ? DashboardLook.ink(Appearance.colors.colPrimary) : DashboardLook.subtext(Appearance.colors.colSubtext)
            }
        }

        Loader {
            Layout.preferredWidth: root.kind === "switch" || root.kind === "open" || root.kind === "action" || root.kind === "blocked" ? implicitWidth : Math.min(220, root.width * 0.4)
            sourceComponent: root.kind === "switch" ? switchControl
                : root.kind === "spin" ? spinControl
                : root.kind === "slider" ? sliderControl
                : root.kind === "combo" ? comboControl
                : root.kind === "text" ? textControl
                : root.kind === "action" ? actionControl
                : root.kind === "blocked" && root.blockerIsSwitch ? unlockControl
                : openControl
        }
    }

    component PillButton: RippleButton {
        id: pill
        property string label: ""
        focusPolicy: Qt.NoFocus
        implicitHeight: 36
        implicitWidth: pillText.implicitWidth + 32
        buttonRadius: DashboardLook.radius(18)
        colBackground: DashboardLook.action(Appearance.colors.colSecondaryContainer)
        colBackgroundHover: DashboardLook.action(Appearance.colors.colSecondaryContainerHover)
        contentItem: Item {
            StyledText {
                id: pillText
                anchors.centerIn: parent
                text: pill.label
                font.pixelSize: Appearance.font.pixelSize.small
                font.weight: Font.Medium
                color: DashboardLook.onAction(Appearance.colors.colOnSecondaryContainer)
            }
        }
    }

    Component {
        id: switchControl
        StyledSwitch {
            readonly property bool current: Boolean(root.control.get())
            focusPolicy: Qt.NoFocus
            checked: current
            onCurrentChanged: checked = current
            onClicked: Qt.callLater(root.control.set, checked)
        }
    }

    Component {
        id: spinControl
        Item {
            implicitHeight: spin.implicitHeight

            StyledSpinBox {
                id: spin
                readonly property int current: root.control.get()
                property bool ready: false
                anchors.right: parent.right
                from: root.control.from ?? 0
                to: root.control.to ?? 100
                stepSize: root.control.stepSize ?? 1
                onCurrentChanged: {
                    if (ready)
                        value = current;
                }
                onValueChanged: {
                    if (ready && value !== current)
                        Qt.callLater(root.control.set, value);
                }
                Component.onCompleted: {
                    value = current;
                    ready = true;
                }
            }
        }
    }

    Component {
        id: sliderControl
        StyledSlider {
            configuration: StyledSlider.Configuration.S
            from: root.control.from
            to: root.control.to
            value: root.control.get()
            stopIndicatorValues: root.control.stopIndicatorValues ?? []
            usePercentTooltip: root.control.usePercentTooltip ?? true
            onMoved: root.control.set(value)
        }
    }

    Component {
        id: comboControl
        StyledComboBox {
            readonly property var choices: root.control.options ?? []
            readonly property var current: root.control.get()
            model: choices
            textRole: "displayName"
            currentIndex: choices.findIndex(choice => choice.value === current)
            onActivated: index => Qt.callLater(root.control.set, choices[index].value)
        }
    }

    Component {
        id: textControl
        Rectangle {
            readonly property bool isList: root.control.list === true
            readonly property string current: isList ? (root.control.get() ?? []).join(", ") : String(root.control.get() ?? "")

            function commit() {
                if (input.text !== current)
                    root.control.set(isList ? input.text.split(",").map(part => part.trim()).filter(part => part.length > 0) : input.text);
            }

            implicitHeight: 36
            radius: DashboardLook.radius(18)
            color: DashboardLook.chip(Appearance.colors.colLayer3)
            border.width: input.activeFocus ? 2 : 0
            border.color: DashboardLook.selected(Appearance.colors.colPrimary)
            onCurrentChanged: {
                if (!input.activeFocus)
                    input.text = current;
            }

            StyledTextInput {
                id: input
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                text: parent.current
                color: DashboardLook.chipInk(Appearance.colors.colOnLayer3)
                echoMode: root.control.secret ? TextInput.Password : TextInput.Normal
                onEditingFinished: parent.commit()
                Keys.onEscapePressed: {
                    text = parent.current;
                    focus = false;
                }

                StyledText {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: input.text === ""
                    text: root.modelData.placeholder ?? ""
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: DashboardLook.chipInk(Appearance.colors.colOnLayer3)
                    opacity: 0.5
                }
            }
        }
    }

    Component {
        id: actionControl
        PillButton {
            label: root.control.label ?? Translation.tr("Run")
            enabled: !(root.control.busy?.() ?? false)
            onClicked: Qt.callLater(root.control.run)
        }
    }

    Component {
        id: unlockControl
        PillButton {
            label: root.blocker?.value ? Translation.tr("Turn on") : Translation.tr("Turn off")
            onClicked: Qt.callLater(root.blockerControl.set, root.blocker.value)
        }
    }

    Component {
        id: openControl
        PillButton {
            label: Translation.tr("Open")
            onClicked: root.activate()
        }
    }
}
