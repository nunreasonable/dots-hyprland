import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.common.widgets.widgetCanvas
import qs.modules.ii.background.widgets

AbstractBackgroundWidget {
    id: root
    property bool networkRegistered: false
    function syncNetworkConsumer(alive) {
        const want = alive && root.isCaractere;
        if (want !== root.networkRegistered) {
            ResourceUsage.networkConsumers += want ? 1 : -1;
            root.networkRegistered = want;
        }
    }
    onIsCaractereChanged: root.syncNetworkConsumer(true)
    Component.onCompleted: {
        ResourceUsage.diskConsumers++;
        root.syncNetworkConsumer(true);
    }
    Component.onDestruction: {
        ResourceUsage.diskConsumers--;
        root.syncNetworkConsumer(false);
    }

    configEntryName: "resources"
    hoverEnabled: true

    property real cardSpacing: 12
    property real cardHeight: 120
    property real widgetWidth: 420
    property real cardWidth: (widgetWidth - cardSpacing * 2) / 3
    property bool isVertical: root.configEntry.vertical ?? false
    property bool hasBattery: Battery.available
    readonly property bool isCaractere: StyleTheme.key === "caractere"

    function formatBytesPerSec(bytesPerSec) {
        if (!bytesPerSec || bytesPerSec <= 0)
            return "0 KB/s";
        const kb = bytesPerSec / 1024;
        if (kb < 1024)
            return kb.toFixed(kb < 10 ? 1 : 0) + " KB/s";
        return (kb / 1024).toFixed(1) + " MB/s";
    }

    implicitWidth: root.isCaractere ? (caractereLoader.item?.implicitWidth ?? root.widgetWidth) : row.implicitWidth
    implicitHeight: root.isCaractere ? (caractereLoader.item?.implicitHeight ?? 0) : row.implicitHeight

    component StatCard: WidgetCard {
        id: statCard
        property string icon: ""
        property string value: ""
        property string label: ""
        property real level: 0
        property int shape: MaterialShape.Shape.Cookie12Sided
        property color bgColor: WidgetTheme.card
        property color shapeColor: WidgetTheme.icon

        implicitWidth: root.cardWidth
        implicitHeight: root.cardHeight
        widget: root
        color: WidgetTheme.panes ? "transparent" : statCard.bgColor

        Loader {
            anchors.fill: parent
            anchors.margins: 2
            active: WidgetTheme.levels === "water"
            sourceComponent: AquarioWater {
                level: statCard.level
                radius: Math.max(0, statCard.radius - 2)
                topColor: ColorUtils.transparentize(AquarioTheme.waterTop, 0.55)
                bottomColor: ColorUtils.transparentize(AquarioTheme.waterBottom, 0.45)
            }
        }

        AparelhoLed {
            x: 16
            y: 16
            visible: WidgetTheme.lcd
            on: statCard.level > 0.8
        }

        ColumnLayout {
            anchors {
                fill: parent
                margins: 14
            }
            spacing: -4

            StyleIcon {
                Layout.alignment: Qt.AlignRight
                shape: statCard.shape
                color: statCard.shapeColor
                text: statCard.icon
                iconSize: 18
                fill: 1
                padding: 6
                implicitWidth: 34
                implicitHeight: 34
            }

            Item { Layout.fillHeight: true }

            StyledText {
                visible: !WidgetTheme.lcd
                text: statCard.value
                font.pixelSize: Appearance.font.pixelSize.hugeass
                font.weight: Font.Bold
                color: WidgetTheme.cardText
            }

            AparelhoLcd {
                visible: WidgetTheme.lcd
                Layout.bottomMargin: 6
                text: statCard.value.replace(/[^0-9]/g, "")
                minDigits: 3
                pixelSize: 20
            }

            StyledText {
                text: WidgetTheme.lcd ? statCard.label + " %" : statCard.label
                font.pixelSize: Appearance.font.pixelSize.small
                color: WidgetTheme.cardText
                opacity: WidgetTheme.weak(0.6)
            }
        }
    }

    Loader {
        id: caractereLoader
        active: root.isCaractere
        visible: active

        sourceComponent: CaractereCellFrame {
            id: sysFrame
            title: "system"
            implicitWidth: root.widgetWidth
            implicitHeight: sysColumn.implicitHeight + 28
            background: WidgetTheme.card

            Column {
                id: sysColumn
                x: 16
                y: 16
                width: parent.width - 32
                spacing: 6

                CaractereCellMetrics {
                    id: sysMetrics
                }
                readonly property int meterCells: Math.max(6, sysMetrics.cols(sysColumn.width) - 14)

                StyledText {
                    color: StyleTheme.current.termFg ?? Appearance.colors.colOnLayer0
                    font.pixelSize: 11
                    text: "cpu  " + CaractereGlyphs.meterText(ResourceUsage.cpuUsage, sysColumn.meterCells) + "  " + Math.round(ResourceUsage.cpuUsage * 100) + "%"
                }
                StyledText {
                    color: StyleTheme.current.termAccent ?? Appearance.colors.colPrimary
                    font.pixelSize: 11
                    text: CaractereGlyphs.brailleGraph(ResourceUsage.cpuUsageHistory, sysColumn.meterCells + 7)
                }
                StyledText {
                    color: StyleTheme.current.termFg ?? Appearance.colors.colOnLayer0
                    font.pixelSize: 11
                    text: "mem  " + CaractereGlyphs.meterText(ResourceUsage.memoryUsedPercentage, sysColumn.meterCells) + "  " + (ResourceUsage.memoryUsed / (1024 * 1024)).toFixed(1) + "/" + Math.round(ResourceUsage.memoryTotal / (1024 * 1024)) + "G"
                }
                StyledText {
                    visible: !root.hasBattery
                    color: StyleTheme.current.termFg ?? Appearance.colors.colOnLayer0
                    font.pixelSize: 11
                    text: "dsk  " + CaractereGlyphs.meterText(ResourceUsage.diskUsedPercentage, sysColumn.meterCells) + "  " + Math.round(ResourceUsage.diskUsedPercentage * 100) + "%"
                }
                StyledText {
                    visible: root.hasBattery
                    color: StyleTheme.current.termFg ?? Appearance.colors.colOnLayer0
                    font.pixelSize: 11
                    text: "bat  " + CaractereGlyphs.meterText(Battery.percentage, sysColumn.meterCells) + "  " + Math.round(Battery.percentage * 100) + "%"
                }
                StyledText {
                    color: StyleTheme.current.termWeak ?? Appearance.colors.colSubtext
                    font.pixelSize: 11
                    text: "net  ↓ " + root.formatBytesPerSec(ResourceUsage.networkDownloadBytesPerSecond) + "  ↑ " + root.formatBytesPerSec(ResourceUsage.networkUploadBytesPerSecond)
                }
            }
        }
    }

    Loader {
        active: WidgetTheme.panes
        sourceComponent: MainelPaneGroup {
            target: row
            columns: row.columns
            rows: row.rows
        }
    }

    Grid {
        id: row
        visible: !root.isCaractere
        columns: root.isVertical ? 1 : 3
        rows: root.isVertical ? 3 : 1
        spacing: WidgetTheme.panes ? WidgetTheme.gap(root.cardSpacing) : root.cardSpacing

        Behavior on columns {
            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
        }

        StatCard {
            icon: "planner_review"
            value: Math.round(ResourceUsage.cpuUsage * 100) + "%"
            label: Translation.tr("CPU")
            level: ResourceUsage.cpuUsage
            shape: MaterialShape.Shape.Gem
        }
        StatCard {
            icon: "memory"
            value: Math.round(ResourceUsage.memoryUsedPercentage * 100) + "%"
            label: Translation.tr("RAM")
            level: ResourceUsage.memoryUsedPercentage
            shape: MaterialShape.Shape.Cookie4Sided
            bgColor: WidgetTheme.card2
            shapeColor: WidgetTheme.icon2
        }
        StatCard {
            icon: root.hasBattery ? "battery_full" : "storage"
            value: root.hasBattery
                ? Math.round(Battery.percentage * 100) + "%"
                : Math.round(ResourceUsage.diskUsedPercentage * 100) + "%"
            label: root.hasBattery ? Translation.tr("Battery") : Translation.tr("Disk")
            level: root.hasBattery ? Battery.percentage : ResourceUsage.diskUsedPercentage
            shape: MaterialShape.Shape.Cookie12Sided
            bgColor: WidgetTheme.card3
            shapeColor: WidgetTheme.icon3
        }
    }
    WidgetFlipHandle {
        anchorItem: root
        hoverActive: root.containsMouse
        locked: Config.options.background.widgetsLocked
        onClicked: {
            root.isVertical = !root.isVertical
            root.configEntry.vertical = root.isVertical
        }
    }
}
