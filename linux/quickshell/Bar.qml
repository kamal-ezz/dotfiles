pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Widgets

PanelWindow {
    id: bar
    anchors { left: true; right: true; top: true }
    implicitHeight: 42
    color: "transparent"
    WlrLayershell.namespace: "moonlight-bar"
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink?.audio ?? null
    readonly property int volume: Math.round((audio?.volume ?? 0) * 100)
    readonly property var tray: SystemTray.items.values
    readonly property bool fits: tray.length <= 7 && (width - center.width) / 2
        > rightPill.width - trayRow.width + tray.length * Theme.trayIconWidth + 8 + 24
    function open(name) { Desktop.toggle(name, screen.name) }
    PwObjectTracker { objects: bar.sink ? [bar.sink] : [] }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: Desktop.close()
    }
    Pill {
        id: leftPill
        x: 8; y: 8
        Action {
            width: 34
            text: !Desktop.logoImage || logo.status === Image.Error ? Desktop.logo.symbol ?? "" : ""
            size: 19
            ink: Theme.accent
            tip: "Applications"
            onClicked: bar.open("start")
            IconImage {
                id: logo
                anchors.centerIn: parent
                implicitSize: 20
                source: Desktop.logoImage
            }
        }
        Repeater {
            model: [1,2,3,4,5].concat(Hyprland.workspaces.values.map(w => w.id).filter(n => n > 5).sort((a,b) => a-b))
            delegate: Action {
                required property int modelData
                readonly property var ws: Hyprland.workspaces.values.find(w => w.id === modelData)
                readonly property bool current: bar.monitor?.activeWorkspace?.id === modelData
                readonly property bool highlighted: current || !!ws?.urgent
                readonly property bool occupied: (ws?.toplevels.values.length ?? 0) > 0
                width: Math.max(28, implicitWidth)
                height: 24
                anchors.verticalCenter: parent.verticalCenter
                radius: 7
                compact: true
                text: String(modelData)
                bold: highlighted || occupied
                ink: highlighted ? Theme.crust : hovered || occupied ? Theme.text : Theme.overlay2
                color: ws?.urgent ? Theme.red : current ? Theme.accent
                     : hovered ? Theme.surface1 : "transparent"
                Behavior on color { ColorAnimation { duration: 140 } }
                onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + modelData + " })")
            }
        }
    }
    Pill {
        id: center
        Action {
            visible: Desktop.recording
            text: "● REC"; ink: Theme.red; bold: true
            tip: "Stop screen recording"
            onClicked: Desktop.script("capture", "record")
        }
        y: 8; anchors.horizontalCenter: parent.horizontalCenter
        Action {
            text: "󰃭 " + Qt.formatDateTime(Desktop.now, "dd MMM · HH:mm")
            bold: true
            onClicked: bar.open("calendar")
        }
        Action {
            text: Desktop.awake ? "󰅶" : "󰛊"
            tip: Desktop.awake ? "Automatic sleep blocked · Screen still locks" : "Allow automatic locking and prevent sleep"
            ink: Desktop.awake ? Theme.peach : Theme.overlay0
            compact: true
            onClicked: Desktop.script("keepawake", "toggle")
        }
    }
    Pill {
        id: rightPill
        y: 8; anchors.right: parent.right; anchors.rightMargin: 8
        Action {
            visible: bar.tray.length > 0
            text: !bar.fits ? "󰅀" : Desktop.expanded ? "󰅂" : "󰅁"
            tip: bar.tray.length + " tray apps"
            onClicked: {
                if (!bar.fits) bar.open("tray")
                else { Desktop.close(); Desktop.expanded = !Desktop.expanded }
            }
        }
        Row {
            id: trayRow
            Repeater {
                model: Desktop.expanded && bar.fits ? bar.tray : []
                delegate: TrayIcon {
                    required property var modelData
                    item: modelData
                    window: bar
                }
            }
        }
        Action {
            visible: Desktop.arabic
            text: "ar"
            tip: "Arabic · Alt+Shift"
            onClicked: Desktop.run(["hyprctl", "switchxkblayout", "all", "next"])
        }
        Action {
            readonly property var devices: Bluetooth.devices.values.filter(d => d.connected)
            text: !Bluetooth.defaultAdapter?.enabled ? "󰂲" : devices.length ? "󰂱" : "󰂯"
            tip: devices.map(d => d.name + (d.batteryAvailable ? " · " + Math.round(d.battery*100) + "%" : ""))
                     .join("\n") || "Bluetooth"
            onClicked: bar.open("bluetooth")
        }
        Action {
            text: Desktop.wired ? "󰈀" : Desktop.connection ? "" : "󰖪"
            ink: Desktop.wired || Desktop.connection ? Theme.text : Theme.red
            tip: Desktop.wired?.name || (Desktop.connection
                 ? Desktop.connection.name + " · " + Math.round(Desktop.connection.signalStrength*100) + "%"
                 : "Disconnected")
            onClicked: bar.open("wifi")
        }
        Action {
            text: !bar.audio || bar.audio.muted ? "󰝟" : bar.volume < 34 ? "󰕿" : bar.volume < 67 ? "󰖀" : "󰕾"
            tip: "Volume " + bar.volume + "% · " + (bar.sink?.description || "No output")
            onClicked: bar.open("volume")
            onSecondary: Desktop.script("volume", "mute")
            wheelAction: d => Desktop.script("volume", d > 0 ? "up" : "down")
        }
        Action {
            readonly property var night: Desktop.night
            text: night.on ? "󰖔" : Desktop.light < 34 ? "󰃞" : Desktop.light < 67 ? "󰃟" : "󰃠"
            ink: night.on ? Theme.yellow : Theme.text
            tip: "Brightness " + Desktop.light + "% · Right-click for night light\nNight light "
                 + (!night.available ? "unavailable" : night.on ? night.kelvin + " K" : "off")
                 + (night.manual ? ", until the next scheduled change" : "")
            onClicked: bar.open("display")
            onSecondary: Desktop.script("nightlight", "toggle")
            wheelAction: d => Desktop.script("brightness", d > 0 ? "up" : "down")
        }
        Action {
            id: batteryButton
            visible: !!Desktop.battery?.isPresent
            text: Desktop.batteryIcon
            size: 16
            tip: Desktop.batteryText
                 + (Desktop.battery?.timeToEmpty ? " · " + Theme.duration(Desktop.battery.timeToEmpty) + " left" : "")
            ink: Desktop.batteryColors[Desktop.batteryLevel] ?? Theme.text
            fill: ["low", "critical"].includes(Desktop.batteryLevel) ? Qt.alpha(ink, .16) : "transparent"
            SequentialAnimation on opacity {
                running: Desktop.batteryLevel === "critical"
                loops: Animation.Infinite
                NumberAnimation { to: .45; duration: 700 }
                NumberAnimation { to: 1; duration: 700 }
                onRunningChanged: if (!running) batteryButton.opacity = 1
            }
            onClicked: bar.open("battery")
        }
        Action {
            text: Desktop.quiet ? "󰂛" : Desktop.notices.length ? "󱅫" : "󰂚"
            ink: Desktop.quiet ? Theme.red : Desktop.notices.length ? Theme.accent : Theme.text
            tip: Desktop.privateMode ? "Privacy mode on · Super+Shift+U to disable"
                                     : Desktop.notices.length + " notifications · Right-click for do not disturb"
            onClicked: bar.open("notifications")
            onSecondary: Desktop.script("dnd", "toggle")
        }
        Action {
            height: 26; y: 3
            fill: Theme.surface0; ink: Theme.accent; text: ""
            onClicked: bar.open("power")
        }
    }
    PanelWindow {
        screen: bar.screen
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "moonlight-desktop"
        color: "transparent"
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onClicked: bar.open("wallpaper")
        }
    }
    Loader {
        active: !!Desktop.page && Desktop.output === bar.screen.name
        sourceComponent: Panel { screen: bar.screen }
    }
}
