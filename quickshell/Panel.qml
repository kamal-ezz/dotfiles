import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: popup
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "menu-moonlight"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Normal
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: Desktop.close() }
    Rectangle {
        id: frame
        y: 8
        width: Math.min(parent.width - 16, (content.width || 340) + 32)
        height: Math.min(parent.height - 16, content.implicitHeight + 28)
        // Under what opened it: wallpapers on the left, the calendar in the
        // middle, the rest on the right
        x: ({wallpaper: 8, calendar: (parent.width - width) / 2})[Desktop.page] ?? parent.width - width - 8
        radius: Theme.windowRadius
        color: Qt.alpha(Theme.base, .94)
        border.width: 2; border.color: Theme.accent
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        Loader {
            id: content
            x: 16; y: 14
            focus: true
            source: Desktop.page ? Desktop.page[0].toUpperCase() + Desktop.page.slice(1) + "Page.qml" : ""
            Keys.onEscapePressed: Desktop.close()
        }
    }
}
