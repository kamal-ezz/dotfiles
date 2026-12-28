pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Hyprland

Column {
    id: page
    width: Math.min(1260, Screen.width - 90)
    spacing: 12
    function visit(n) {
        Desktop.close()
        Hyprland.dispatch("hl.dsp.focus({ workspace = " + n + " })")
    }
    function moveClient(client, n) {
        if (!client || client.workspace?.id === n) return
        const addr = client.address.replace(/^0x/, "")
        if (/^[a-f0-9]+$/i.test(addr))
            Hyprland.dispatch('hl.dsp.window.move({ window = "address:0x' + addr + '", workspace = ' + n + ', follow = false })')
    }
    Component.onCompleted: forceActiveFocus()
    Keys.onPressed: event => {
        if (event.key >= Qt.Key_0 && event.key <= Qt.Key_9) {
            page.visit(event.key === Qt.Key_0 ? 10 : event.key - Qt.Key_0)
            event.accepted = true
        }
    }
    Label { text: "Workspaces"; color: Theme.accent; font.pixelSize: 17; font.bold: true }
    Grid {
        columns: 5; spacing: 10
        Repeater {
            model: 10
            delegate: Rectangle {
                id: tile
                required property int index
                readonly property int number: index + 1
                readonly property bool current: Hyprland.focusedMonitor?.activeWorkspace?.id === number
                readonly property var windows: Hyprland.toplevels.values.filter(w => w.workspace?.id === number)
                width: (page.width - 40) / 5
                height: Math.min(250, (Screen.height - 205) / 2)
                radius: Theme.windowRadius
                color: drop.containsDrag ? Theme.surface2 : Theme.mantle
                border.color: current || drop.containsDrag ? Theme.accent : Theme.surface1
                border.width: 2
                MouseArea { anchors.fill: parent; onClicked: page.visit(tile.number) }
                Label {
                    x: 12; y: 9; font.bold: true
                    text: "Workspace " + tile.number
                    color: tile.current ? Theme.accent : Theme.subtext
                }
                Label {
                    anchors.centerIn: parent; visible: !tile.windows.length
                    text: "Empty"; color: Theme.overlay1
                }
                ListView {
                    id: stack
                    x: 8; y: 34; width: tile.width - 16; height: tile.height - 42
                    clip: true; spacing: 6; model: tile.windows
                    interactive: contentHeight > height
                    delegate: WindowPreview {
                        id: thumb
                        required property var modelData
                        client: modelData
                        width: stack.width
                        height: stack.count > 1 ? Math.max(72, (stack.height - 6) / 2) : stack.height
                        selected: pointer.containsMouse
                        MouseArea {
                            id: pointer
                            anchors.fill: parent
                            hoverEnabled: true
                            preventStealing: true
                            drag.target: ghost
                            onPressed: mouse => {
                                const p = mapToItem(ghost.parent, mouse.x, mouse.y)
                                ghost.x = p.x - 60
                                ghost.y = p.y - 16
                                ghost.client = thumb.client
                            }
                            onReleased: if (ghost.Drag.active) ghost.Drag.drop()
                            onClicked: {
                                Desktop.close()
                                thumb.client?.wayland?.activate()
                            }
                            drag.onActiveChanged: ghost.Drag.active = drag.active
                        }
                    }
                }
                DropArea {
                    id: drop
                    anchors.fill: parent
                    onDropped: page.moveClient(ghost.client, tile.number)
                }
            }
        }
    }
    Label { text: "1–9 or 0 to switch   ·   Click a window to focus   ·   Drag it to move   ·   Esc to close"; color: Theme.subtext }
    Item {
        width: 0; height: 0; z: 2
        Rectangle {
            id: ghost
            property var client
            visible: Drag.active
            width: 120; height: 32; z: 2
            color: Theme.accent; radius: Theme.windowRadius
            Drag.hotSpot.x: 60; Drag.hotSpot.y: 16
            Label { anchors.centerIn: parent; width: 106; color: Theme.base; text: ghost.client?.title ?? "" }
        }
    }
}
