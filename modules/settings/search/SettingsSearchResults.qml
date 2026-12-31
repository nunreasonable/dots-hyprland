import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.settingsPc.dashboard

Item {
    id: root

    required property QtObject catalog
    property string query: ""
    property string group: ""
    property bool showGroups: true
    property var groupNames: ({})
    property color rowColor: Appearance.colors.colLayer2
    property color rowColorHover: Appearance.colors.colLayer2Hover

    readonly property var items: root.catalog.searchEntries.filter(entry => root.catalog.osAllowed(entry.os)).map(entry => SettingsSearch.prepare(entry))
    property var matches: []
    readonly property var counts: {
        const counts = {};
        root.matches.forEach(entry => {
            counts[entry.group] = (counts[entry.group] ?? 0) + 1;
        });
        return counts;
    }
    readonly property var shown: root.group === "" ? root.matches : root.matches.filter(entry => entry.group === root.group)

    signal opened(var entry)

    function refresh() {
        const usable = [];
        root.items.forEach(item => {
            if (root.catalog.isVisibleEntry(item.entry))
                usable.push(item);
            else if (root.catalog.blockerOf(item.entry))
                usable.push(Object.assign({ blocked: true }, item));
        });
        root.matches = SettingsSearch.search(usable, root.query);
        if (root.group !== "" && !root.counts[root.group] && root.showGroups)
            root.group = "";
        list.currentIndex = 0;
        list.positionViewAtBeginning();
    }

    function moveSelection(step) {
        list.currentIndex = Math.max(0, Math.min(list.count - 1, list.currentIndex + step));
    }

    function activate() {
        list.currentItem?.activate();
    }

    function groupName(name) {
        return root.groupNames[name] ?? name;
    }

    onQueryChanged: root.refresh()
    Component.onCompleted: root.refresh()

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        Flow {
            Layout.fillWidth: true
            visible: root.showGroups && root.matches.length > 0
            spacing: 6

            Repeater {
                model: root.showGroups ? [""].concat(Object.keys(root.counts)) : []

                delegate: RippleButton {
                    id: chip
                    required property string modelData
                    readonly property bool selected: root.group === chip.modelData
                    implicitHeight: 32
                    implicitWidth: chipText.implicitWidth + 26
                    focusPolicy: Qt.NoFocus
                    buttonRadius: DashboardLook.radius(16)
                    colBackground: chip.selected ? DashboardLook.selected(Appearance.colors.colPrimary) : root.rowColor
                    colBackgroundHover: chip.selected ? DashboardLook.selected(Appearance.colors.colPrimaryHover) : root.rowColorHover
                    onClicked: root.group = chip.modelData
                    contentItem: Item {
                        StyledText {
                            id: chipText
                            anchors.centerIn: parent
                            text: (chip.modelData === "" ? Translation.tr("All") : root.groupName(chip.modelData)) + "  " + (chip.modelData === "" ? root.matches.length : root.counts[chip.modelData])
                            font.pixelSize: Appearance.font.pixelSize.small
                            font.weight: Font.Medium
                            color: chip.selected ? DashboardLook.onSelected(Appearance.colors.colOnPrimary) : Appearance.colors.colOnLayer2
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            StyledListView {
                id: list
                anchors.fill: parent
                clip: true
                spacing: 6
                bottomMargin: 12
                popin: false
                animateAppearance: false
                model: root.shown
                highlightMoveDuration: 120
                delegate: SettingsSearchRow {
                    catalog: root.catalog
                    page: root.groupName(modelData.group)
                    rowColor: root.rowColor
                    rowColorHover: root.rowColorHover
                    width: ListView.view.width
                    onOpened: entry => root.opened(entry)
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                width: Math.min(parent.width - 40, 420)
                visible: root.shown.length === 0
                spacing: 6

                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: "search_off"
                    iconSize: 48
                    color: DashboardLook.subtext(Appearance.colors.colSubtext)
                }

                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Translation.tr("No results")
                    font.pixelSize: Appearance.font.pixelSize.larger
                    font.weight: Font.DemiBold
                    color: Appearance.colors.colOnLayer1
                }

                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    text: Translation.tr("No setting matches “%1”").arg(root.query.trim())
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: DashboardLook.subtext(Appearance.colors.colSubtext)
                }
            }
        }
    }
}
