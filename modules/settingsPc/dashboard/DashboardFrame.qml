import QtQuick
import qs.modules.common

Rectangle {
    id: root

    required property Item target
    property bool under: false

    x: root.target.x
    y: root.target.y
    width: root.target.width
    height: root.target.height
    visible: DashboardLook.styled && root.target.visible
    color: "transparent"
    border.width: root.under ? 0 : DashboardLook.borderWidth
    border.color: DashboardLook.borderColor
    antialiasing: true

    DashboardDecor {
        under: root.under
        radius: root.radius
    }
}
