pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    FileView {
        id: current
        path: Quickshell.env("HOME") + "/.config/dotfiles/theme.json"
        blockLoading: true
        printErrors: false
    }
    readonly property var theme: {
        try {
            return JSON.parse(current.text())
        } catch (error) {
            return {}
        }
    }

    readonly property color base: theme.base ?? "#0a0420"
    readonly property color overlay1: theme.overlay1 ?? "#7f7dae"
    readonly property color subtext: theme.subtext ?? "#c8c6e8"
    readonly property color text: theme.text ?? "#e2e0fa"
    readonly property color accent: theme.accent ?? "#7c9bff"
    readonly property color pink: theme.pink ?? "#c77dff"
    readonly property color yellow: theme.yellow ?? "#ffcb6b"
    readonly property color peach: theme.peach ?? "#ff9e64"
    readonly property color red: theme.red ?? "#ff5c8d"
}
