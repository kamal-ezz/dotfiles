//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    IpcHandler {
        target: "desktop"
        function toggle(name: string): void { Desktop.toggle(name) }
        function cycle(): void { Desktop.cycle() }
        function accept(): void { Desktop.accept() }
        function refresh(name: string): void { Desktop.refresh(name) }
        function close(): void { Desktop.close() }
        function tray(): void { Desktop.expanded = !Desktop.expanded }
        function status(): string {
            return JSON.stringify({page: Desktop.page, screen: Desktop.output, charge: Desktop.charge,
                arabic: Desktop.arabic, expanded: Desktop.expanded, notifications: Desktop.notices.length})
        }
    }
    Variants {
        model: Quickshell.screens
        delegate: Bar {
            required property var modelData
            screen: modelData
        }
    }
}
