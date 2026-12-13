pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.modules.common

Singleton {
    id: root

    property var buckets: ({})
    property int revision: 0
    property int pending: 0
    property string thumbnailSize: "large"
    property var _queue: []

    readonly property var groups: [
        { name: "red", color: "#e5484d" },
        { name: "orange", color: "#f76b15" },
        { name: "yellow", color: "#ffc53d" },
        { name: "green", color: "#46a758" },
        { name: "cyan", color: "#12a594" },
        { name: "blue", color: "#3e63dd" },
        { name: "purple", color: "#8e4ec6" },
        { name: "pink", color: "#d6409f" },
        { name: "mono", color: "#8b8d98" }
    ]

    function bucketFor(color) {
        if (color.hslSaturation < 0.18 || color.hslLightness < 0.08 || color.hslLightness > 0.92)
            return "mono";
        const hue = color.hslHue * 360;
        if (hue < 15 || hue >= 340) return "red";
        if (hue < 40) return "orange";
        if (hue < 70) return "yellow";
        if (hue < 160) return "green";
        if (hue < 200) return "cyan";
        if (hue < 255) return "blue";
        if (hue < 290) return "purple";
        return "pink";
    }

    function scan(paths, sizeName) {
        root.thumbnailSize = sizeName;
        root._queue = paths.filter(path => root.buckets[path] === undefined);
        root._next();
    }

    function stop() {
        root._queue = [];
        root.pending = 0;
        timeout.stop();
        quantizer.current = "";
    }

    function _next() {
        timeout.stop();
        if (root._queue.length === 0) {
            root.pending = 0;
            quantizer.current = "";
            return;
        }
        root.pending = root._queue.length;
        quantizer.useOriginal = false;
        quantizer.current = root._queue.shift();
        timeout.restart();
    }

    ColorQuantizer {
        id: quantizer
        property string current: ""
        property bool useOriginal: false
        source: quantizer.current === "" ? ""
            : Qt.resolvedUrl(quantizer.useOriginal ? quantizer.current : Images.thumbnailPathFor(quantizer.current, root.thumbnailSize))
        depth: 0
        rescaleSize: 32
        onColorsChanged: {
            if (quantizer.current === "" || quantizer.colors.length === 0) return;
            root.buckets[quantizer.current] = root.bucketFor(quantizer.colors[0]);
            root.revision++;
            Qt.callLater(root._next);
        }
    }

    Timer {
        id: timeout
        interval: 1500
        onTriggered: {
            if (!quantizer.useOriginal && Images.isValidImageByName(quantizer.current)) {
                quantizer.useOriginal = true;
                timeout.restart();
                return;
            }
            root._next();
        }
    }
}
