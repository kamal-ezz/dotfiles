import QtQuick
import Quickshell.Widgets

Action {
    id: root
    required property var item
    required property var window
    width: Theme.trayIconWidth
    tip: item.tooltipTitle || item.title || item.id
    IconImage {
        anchors.centerIn: parent
        implicitSize: 14
        source: root.item.icon
    }
    function menu() {
        const pos = mapToItem(window.contentItem, 0, height)
        if (item.hasMenu) item.display(window, pos.x, pos.y)
    }
    onClicked: item.onlyMenu ? menu() : item.activate()
    onSecondary: menu()
    onMiddle: item.secondaryActivate()
    wheelAction: direction => item.scroll(direction * 120, false)
}
