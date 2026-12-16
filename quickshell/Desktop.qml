pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.UPower

Singleton {
    id: state
    readonly property string home: Quickshell.env("HOME")
    readonly property string hypr: home + "/.config/hypr/"
    readonly property string dir: Quickshell.shellDir + "/"
    readonly property var wifi: Networking.devices.values.find(d => d instanceof WifiDevice) ?? null
    readonly property var wired: Networking.devices.values.find(d => d instanceof WiredDevice && d.connected) ?? null
    readonly property var connection: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property var battery: UPower.displayDevice
    readonly property int charge: Math.round((battery?.percentage ?? 0) * 100)
    readonly property bool plugged: !UPower.onBattery
    readonly property string batteryText: charge + "% · " + (plugged ? "Plugged in" : "On battery")
    property string page: ""
    property string output: ""
    property bool expanded: false
    property alias now: clock.date
    property bool arabic: false
    property int light: 0
    property var night: ({})
    property bool awake: false
    // Charge levels and icons, from hypr/battery.sh, which warns at them
    property var batteryScale: ({icons: []})
    readonly property string batteryLevel: plugged ? "plugged" : charge <= batteryScale.critical ? "critical"
                                         : charge <= batteryScale.low ? "low" : "ok"
    readonly property var batteryColors: ({plugged: Theme.green, critical: Theme.red, low: Theme.yellow})
    readonly property string batteryIcon: {
        const icons = batteryScale.icons
        const step = icons[Math.min(icons.length - 1, Math.floor(charge * icons.length / 100))] ?? ""
        return (plugged && batteryScale.bolt ? batteryScale.bolt + " " : "") + step
    }
    property bool quiet: false
    property var notices: []
    function run(args) { Quickshell.execDetached(args) }
    function script(name, ...args) { run([hypr + name + ".sh", ...args]) }
    function close() { page = "" }
    readonly property var pages: ["start", "wallpaper", "clipboard", "wifi", "bluetooth", "volume", "display",
                                  "power", "battery", "notifications", "tray", "calendar"]
    function toggle(name, monitor = "") {
        if (!pages.includes(name)) return
        const target = monitor || Hyprland.focusedMonitor?.name || Quickshell.screens[0].name
        if (name === "start") {
            close()
            launcher.running = !launcher.running
            return
        }
        launcher.running = false
        if (page === name && output === target) close()
        else {
            output = target
            page = name
        }
    }
    function refresh(name) {
        if (name === "display") { display.refresh(); nightlight.refresh() }
        if (name === "keepawake") coffee.refresh()
        if (name === "dnd") dnd.refresh()
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Process { id: launcher; command: ["fuzzel"] }
    Readout {
        id: layout
        command: ["hyprctl", "devices", "-j"]
        onResult: data => state.arabic = JSON.parse(data).keyboards
            .some(k => k.main && k.active_keymap.startsWith("Arabic"))
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout") layout.refresh()
        }
    }
    Readout {
        id: display
        command: [state.hypr + "brightness.sh", "get"]
        interval: 60000
        onResult: data => state.light = Number(data) || 0
    }
    Readout {
        id: nightlight
        command: [state.hypr + "nightlight.sh", "summary"]
        interval: 60000
        onResult: data => { if (data) state.night = JSON.parse(data) }
    }
    Readout {
        id: coffee
        command: [state.hypr + "keepawake.sh", "status"]
        onResult: data => state.awake = data === "on"
    }
    Readout {
        command: [state.hypr + "battery.sh", "scale"]
        onResult: data => { if (data) state.batteryScale = JSON.parse(data) }
    }
    Readout {
        id: dnd
        command: ["makoctl", "mode"]
        onResult: data => state.quiet = data.split("\n").includes("do-not-disturb")
    }
    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/notification-log.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: state.notices = JSON.parse(text() || "[]")
    }
    Timer {
        interval: 30000
        running: true
        triggeredOnStart: true
        repeat: true
        onTriggered: state.script("battery")
    }
    onPluggedChanged: batteryCheck.restart()
    onChargeChanged: batteryCheck.restart()
    Timer { id: batteryCheck; interval: 400; onTriggered: state.script("battery") }
}
