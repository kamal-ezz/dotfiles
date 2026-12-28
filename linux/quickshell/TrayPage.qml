pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

Grid {
    id: grid
    columns: Math.max(1,Math.ceil(Math.sqrt(SystemTray.items.values.length)))
    spacing: 6
    Repeater {
        model: SystemTray.items
        delegate: TrayIcon {
            required property var modelData
            item: modelData
            window: grid.QsWindow.window
        }
    }
}
