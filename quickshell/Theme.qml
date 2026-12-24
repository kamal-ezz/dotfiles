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

    readonly property color crust: "#04010f"
    readonly property color mantle: "#070318"
    readonly property color base: "#0a0420"
    readonly property color surface0: "#1a0e38"
    readonly property color surface1: "#32225f"
    readonly property color surface2: "#463876"
    readonly property color overlay0: "#5c5a88"
    readonly property color overlay1: "#7f7dae"
    readonly property color overlay2: "#9896c4"
    readonly property color subtext: "#c8c6e8"
    readonly property color text: "#e2e0fa"
    readonly property color accent: "#7c9bff"
    readonly property color lavender: "#d58bff"
    readonly property color pink: "#c77dff"
    readonly property color cyan: "#57e6f0"
    readonly property color green: "#66e6a8"
    readonly property color yellow: "#ffcb6b"
    readonly property color peach: "#ff9e64"
    readonly property color red: "#ff5c8d"
    readonly property string font: "JetBrainsMono Nerd Font Propo"
    readonly property int trayIconWidth: 31
    function duration(seconds) {
        const minutes = Math.round(seconds / 60)
        return minutes >= 60 ? Math.floor(minutes/60) + " h " + minutes%60 + " min" : minutes + " min"
    }
}
