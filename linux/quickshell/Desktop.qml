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
    readonly property string distro: release.text().match(/^ID="?([^"\n]+)/m)?.[1] ?? ""
    readonly property string logoDir: home + "/.config/dotfiles/logos/"
    readonly property var logo: {
        const rows = logoList.text().split("\n").map(line => line.trim().split(/\s+/))
        const [, symbol, , ...image] = rows.find(row => row[0] === distro) ?? rows.find(row => row[0] === "other") ?? []
        return {symbol, image: image.join(" ")}
    }
    readonly property string logoImage: !logo.image ? "" : "file://" + (logo.image.startsWith("/") ? "" : logoDir) + logo.image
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
    function script(name, ...args) { run([hypr + name + ".py", ...args]) }
    function close() { page = "" }
    readonly property var pages: ["start", "wallpaper", "clipboard", "wifi", "bluetooth", "volume", "display",
                                  "power", "battery", "notifications", "tray", "calendar", "overview", "shortcuts", "switcher"]
    function toggle(name, monitor = "") {
        if (!pages.includes(name)) return
        if (privateMode && ["notifications", "clipboard"].includes(name)) return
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
        if (name === "privacy") privacy.refresh()
        if (name === "recording") recorder.refresh()
    }
    FileView { id: release; path: "/etc/os-release"; blockLoading: true }
    FileView {
        id: logoList
        path: state.logoDir + "logos.txt"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Process { id: launcher; command: ["fuzzel", "--placeholder=Search applications…", "--counter", "--show-actions"] }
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
        command: [state.hypr + "brightness.py", "get"]
        interval: 60000
        onResult: data => state.light = Number(data) || 0
    }
    Readout {
        id: nightlight
        command: [state.hypr + "nightlight.py", "summary"]
        interval: 60000
        onResult: data => { if (data) state.night = JSON.parse(data) }
    }
    Readout {
        id: coffee
        command: [state.hypr + "keepawake.py", "status"]
        onResult: data => state.awake = data === "on"
    }
    Readout {
        command: [state.hypr + "battery.py", "scale"]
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
    property bool privateMode: false
    onPrivateModeChanged: if (privateMode && ["notifications", "clipboard"].includes(page)) close()
    Readout {
        id: privacy
        command: ["python3", state.dir + "security.py", "privacy-status"]
        onResult: data => state.privateMode = data === "on"
    }
    property bool recording: false
    Readout {
        id: recorder
        command: [state.hypr + "capture.py", "status"]
        interval: state.recording ? 3000 : 0
        onResult: data => state.recording = data === "active"
    }

    property var recent: []
    property var choices: []
    property int choice: 0
    Connections {
        target: Hyprland
        function onActiveToplevelChanged() {
            const win = Hyprland.activeToplevel
            if (win) state.recent = [win.address, ...state.recent.filter(a => a !== win.address)].slice(0, 100)
        }
    }
    function cycle() {
        if (page !== "switcher") {
            const rank = w => {
                if (w.activated) return -1
                const index = recent.indexOf(w.address)
                return index >= 0 ? index : 100 + (w.lastIpcObject.focusHistoryID ?? 100)
            }
            choices = Hyprland.toplevels.values.filter(w => w.wayland && w.workspace?.id > 0)
                .sort((a,b) => rank(a) - rank(b))
            if (!choices.length) return
            choice = 0
            toggle("switcher")
        }
        choice = (choice + 1) % choices.length
    }
    function accept() {
        if (page !== "switcher") return
        const win = choices[choice]
        close()
        win?.wayland?.activate()
    }
    onPageChanged: if (page !== "switcher") choices = []
}
