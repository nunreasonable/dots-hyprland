import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

StyledFlickable {
    id: root
    property real baseWidth: 600
    property bool forceWidth: false
    property real bottomContentPadding: 100

    default property alias contentData: contentColumn.data

    function findItem(from, matches) {
        for (const child of from.children) {
            if (matches(child))
                return child;
        }
        for (const child of from.children) {
            const found = root.findItem(child, matches);
            if (found)
                return found;
        }
        return null;
    }

    function locate(label, section) {
        const named = text => item => (item.title ?? item.text ?? item.buttonText) === text && item.width !== undefined;
        const sectionItem = root.findItem(contentColumn, item => item.title === section);
        const labelItem = root.findItem(sectionItem ?? contentColumn, named(label));
        if (sectionItem)
            return { item: labelItem ?? sectionItem, score: labelItem ? 6 : 4 };
        return labelItem ? { item: labelItem, score: 2 } : null;
    }

    function show(item) {
        showTimer.item = item;
        showTimer.restart();
    }

    Timer {
        id: showTimer
        property Item item: null
        interval: 350
        onTriggered: {
            let shown = showTimer.item;
            while (shown && (!shown.visible || shown.height === 0))
                shown = shown.parent;
            if (!shown)
                return;
            const place = shown.mapToItem(contentColumn, 0, 0);
            flash.x = contentColumn.x + place.x - 6;
            flash.y = contentColumn.y + place.y - 4;
            flash.width = shown.width + 12;
            flash.height = shown.height + 8;
            root.contentY = Math.max(0, Math.min(flash.y - 40, root.contentHeight - root.height));
            flashAnimation.restart();
        }
    }

    Rectangle {
        id: flash
        z: 1
        radius: Appearance.rounding.small
        color: "transparent"
        border.width: 2
        border.color: Appearance.colors.colPrimary
        opacity: 0

        SequentialAnimation {
            id: flashAnimation
            NumberAnimation { target: flash; property: "opacity"; to: 1; duration: 150 }
            PauseAnimation { duration: 1600 }
            NumberAnimation { target: flash; property: "opacity"; to: 0; duration: 400 }
        }
    }

    clip: true
    contentHeight: contentColumn.implicitHeight + root.bottomContentPadding // Add some padding at the bottom
    implicitWidth: contentColumn.implicitWidth
    
    ColumnLayout {
        id: contentColumn
        width: {
            const desired = root.forceWidth ? root.baseWidth : Math.max(root.baseWidth, implicitWidth)
            return root.width > 0 ? Math.min(desired, root.width) : desired
        }
        anchors {
            top: parent.top
            horizontalCenter: parent.horizontalCenter
            margins: 20
        }
        spacing: 30
    }

}
