import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: popup
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.namespace: "menu-moonlight"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Normal
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: Desktop.close() }
    Rectangle {
        id: frame
        readonly property bool centered: ["wallpaper", "switcher", "overview", "shortcuts"].includes(Desktop.page)
        y: centered ? (parent.height - height) / 2 : 8
        width: Math.min(parent.width - 16, (content.width || 340) + 32)
        height: Math.min(parent.height - 16, content.implicitHeight + 28)
        x: centered || Desktop.page === "calendar" ? (parent.width - width) / 2 : parent.width - width - 8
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
