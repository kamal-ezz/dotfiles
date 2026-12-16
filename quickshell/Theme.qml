pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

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

    // Catppuccin Mocha, named as in palette.txt
    readonly property color crust: "#11111b"
    readonly property color mantle: "#181825"
    readonly property color base: "#1e1e2e"
    readonly property color surface0: "#313244"
    readonly property color surface1: "#45475a"
    readonly property color surface2: "#585b70"
    readonly property color overlay0: "#6c7086"
    readonly property color overlay1: "#7f849c"
    readonly property color overlay2: "#9399b2"
    readonly property color subtext: "#bac2de"
    readonly property color text: "#cdd6f4"
    readonly property color accent: "#89b4fa"
    readonly property color lavender: "#b4befe"
    readonly property color pink: "#f5c2e7"
    readonly property color cyan: "#94e2d5"
    readonly property color green: "#a6e3a1"
    readonly property color yellow: "#f9e2af"
    readonly property color peach: "#fab387"
    readonly property color red: "#f38ba8"
    readonly property string font: "JetBrainsMono Nerd Font Propo"
    readonly property int trayIconWidth: 31
    function duration(seconds) {
        const minutes = Math.round(seconds / 60)
        return minutes >= 60 ? Math.floor(minutes/60) + " h " + minutes%60 + " min" : minutes + " min"
    }
}
