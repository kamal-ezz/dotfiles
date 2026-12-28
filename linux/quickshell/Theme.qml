pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    readonly property int windowRadius: rounding.value ? JSON.parse(rounding.value).int : 6
    Readout {
        id: rounding
        command: ["hyprctl", "getoption", "decoration:rounding", "-j"]
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded") rounding.refresh()
        }
    }

    FileView {
        id: current
        path: Quickshell.env("HOME") + "/.config/dotfiles/theme.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
    readonly property var theme: {
        try {
            return JSON.parse(current.text())
        } catch (error) {
            return {}
        }
    }

    readonly property color crust: theme.crust ?? "#04010f"
    readonly property color mantle: theme.mantle ?? "#070318"
    readonly property color base: theme.base ?? "#0a0420"
    readonly property color surface0: theme.surface0 ?? "#1a0e38"
    readonly property color surface1: theme.surface1 ?? "#32225f"
    readonly property color surface2: theme.surface2 ?? "#463876"
    readonly property color overlay0: theme.overlay0 ?? "#5c5a88"
    readonly property color overlay1: theme.overlay1 ?? "#7f7dae"
    readonly property color overlay2: theme.overlay2 ?? "#9896c4"
    readonly property color subtext: theme.subtext ?? "#c8c6e8"
    readonly property color text: theme.text ?? "#e2e0fa"
    readonly property color accent: theme.accent ?? "#7c9bff"
    readonly property color lavender: theme.lavender ?? "#d58bff"
    readonly property color pink: theme.pink ?? "#c77dff"
    readonly property color cyan: theme.cyan ?? "#57e6f0"
    readonly property color green: theme.green ?? "#66e6a8"
    readonly property color yellow: theme.yellow ?? "#ffcb6b"
    readonly property color peach: theme.peach ?? "#ff9e64"
    readonly property color red: theme.red ?? "#ff5c8d"
    readonly property string font: "JetBrainsMono Nerd Font Propo"
    readonly property int trayIconWidth: 31
    function duration(seconds) {
        const minutes = Math.round(seconds / 60)
        return minutes >= 60 ? Math.floor(minutes/60) + " h " + minutes%60 + " min" : minutes + " min"
    }
}
