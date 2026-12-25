import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

// Matches hypr/hyprlock.conf, which stays as the fallback in hypr/lock.sh.
ShellRoot {
    id: root
    property string battery: ""
    property string batteryColor: "#c8c6e8"
    property string today: ""
    // Monitor scales by name: Qt rounds fractional ones up here.
    property var scales: null
    settings.watchFiles: false

    Auth {
        id: session
        onUnlocked: leave.start()
    }
    SequentialAnimation {
        id: leave
        NumberAnimation { target: root; property: "shown"; to: 0; duration: 200 }
        ScriptAction {
            script: {
                lock.locked = false
                Qt.exit(42)
            }
        }
    }
    property real shown: 1

    // lock.sh starts hyprlock unless this exits with 42.
    Timer {
        interval: 5000
        running: true
        onTriggered: if (!lock.secure && !session.done) Qt.exit(1)
    }

    Process {
        id: scaleJob
        running: true
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {}
                try {
                    for (const monitor of JSON.parse(text)) found[monitor.name] = monitor.scale
                } catch (error) {
                    console.warn("Can't read the monitor scales:", error)
                }
                root.scales = found
            }
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["monitoraddedv2", "configreloaded"].includes(event.name)) scaleJob.running = true
        }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Process {
        id: batteryJob
        running: true
        command: [Quickshell.env("HOME") + "/.config/hypr/battery.sh", "label"]
        stdout: StdioCollector {
            onStreamFinished: {
                const label = text.match(/^<span foreground="(#\w+)">(.*)<\/span>/)
                root.batteryColor = label ? label[1] : "#c8c6e8"
                root.battery = label ? label[2] : ""
            }
        }
    }
    Timer { interval: 30000; running: true; repeat: true; onTriggered: batteryJob.running = true }
    Process {
        id: dateJob
        running: true
        command: ["date", "+%A, %d %B"]
        stdout: StdioCollector { onStreamFinished: root.today = text.trim() }
    }
    Connections {
        target: clock
        function onDateChanged() { dateJob.running = true }
    }

    WlSessionLock {
        id: lock
        locked: true
        WlSessionLockSurface {
            id: surface
            color: "#0a0420"

            Item {
                id: page
                // hyprlock measures in physical pixels, so undo the monitor's scale.
                readonly property real unit: 1 / (root.scales?.[surface.screen?.name] || Screen.devicePixelRatio)
                function snap(value) { return Math.round(value / unit) * unit }
                function middle(item) { return snap((width - item.width) / 2) }
                function above(percent, item) { return snap(height * (0.5 - percent / 100) - item.height / 2) }
                anchors.fill: parent
                focus: true
                Keys.onPressed: event => session.key(event)

                Image {
                    id: wallpaper
                    visible: false
                    source: "file://" + Quickshell.env("HOME") + "/.config/hypr/current-wallpaper"
                }
                ShaderEffect {
                    anchors.fill: parent
                    visible: wallpaper.status === Image.Ready
                    property var source: wallpaper
                    property real brightness: 0.58
                    property size view: Qt.size(Math.round(width / page.unit), Math.round(height / page.unit))
                    property size image: wallpaper.sourceSize
                    fragmentShader: "background.frag.qsb"
                    layer.enabled: true
                }

                MouseArea {
                    id: pointer
                    property point last: Qt.point(-1, -1)
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: still.running ? Qt.ArrowCursor : Qt.BlankCursor
                    onPositionChanged: mouse => {
                        if (last.x >= 0 && (last.x !== mouse.x || last.y !== mouse.y)) still.restart()
                        last = Qt.point(mouse.x, mouse.y)
                    }
                    Timer { id: still; interval: 2000 }
                }

                Item {
                    anchors.fill: parent
                    visible: root.scales !== null
                    opacity: root.shown

                    LockLabel {
                        unit: page.unit
                        points: 14
                        text: root.battery
                        color: root.batteryColor
                        x: page.snap(parent.width - width - 32 * unit)
                        y: 24 * unit
                    }
                    LockLabel {
                        unit: page.unit
                        points: 112
                        shadow: false
                        weight: Font.ExtraBold
                        text: Qt.formatDateTime(clock.date, "HH:mm")
                        x: page.middle(this)
                        y: page.above(31, this)
                    }
                    LockLabel {
                        unit: page.unit
                        points: 20
                        color: "#c77dff"
                        text: root.today
                        x: page.middle(this)
                        y: page.above(19.5, this)
                    }
                    PasswordField {
                        auth: session
                        unit: page.unit
                        x: page.middle(this)
                        y: page.above(-27, this)
                    }
                    LockLabel {
                        unit: page.unit
                        text: Quickshell.env("USER")
                        x: page.middle(this)
                        y: page.above(-35, this)
                    }
                    LockLabel {
                        unit: page.unit
                        text: ["EN", "AR"][session.layout] ?? ""
                        x: page.middle(this)
                        y: page.above(-38, this)
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"])
                        }
                    }
                }
            }
        }
    }
}
