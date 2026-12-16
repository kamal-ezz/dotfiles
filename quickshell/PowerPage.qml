pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

Column {
    id: page
    width: 336; spacing: 8
    // The actions that confirm count down first, so a stray click can be
    // cancelled.
    readonly property var actions: [
        {label: "Lock", icon: "", command: ["loginctl", "lock-session"]},
        {label: "Suspend", icon: "󰒲", command: [Desktop.hypr + "session.sh", "suspend"]},
        {label: "Log out", icon: "󰍃", command: [Desktop.hypr + "session.sh", "logout"], confirm: true},
        {label: "Restart", icon: "󰜉", command: ["systemctl", "reboot"], confirm: true},
        {label: "Shut down", icon: "", command: ["systemctl", "poweroff"], confirm: true}
    ]
    property var pending: null
    property int seconds: 10
    function execute(action) {
        if (!command.running) command.exec(action.command)
    }
    Process {
        id: command
        stderr: StdioCollector { id: errors }
        onExited: code => {
            if (!code) Desktop.close()
            else { page.pending = null; warning.text = errors.text || "Action failed" }
        }
    }
    Readout { id: up; command: ["cat","/proc/uptime"] }
    Readout {
        id: inhibitors
        command: ["bash", "-c", "systemd-inhibit --list --json=short | jq -r '.[] | select(.mode == \"block\""
                  + " and (.what | test(\"sleep|shutdown\"))) | .who + \" · \" + .why'"]
    }
    Readout {
        id: avatar
        command: ["bash", "-c", 'for f in "$HOME/.face" "/var/lib/AccountsService/icons/$USER"; do '
                  + 'if [[ -f $f ]]; then echo "$f"; break; fi; done']
    }
    Readout { id: user; command: ["getent","passwd",Quickshell.env("USER")] }
    Row {
        spacing: 12
        ClippingRectangle {
            width: 44; height: 44; radius: height / 2; color: Theme.surface0
            Label {
                anchors.centerIn: parent
                visible: !avatar.value
                text: name.text.slice(0, 1).toUpperCase(); font.pixelSize: 20
            }
            Image {
                anchors.fill: parent
                source: avatar.value ? "file://" + avatar.value : ""
                fillMode: Image.PreserveAspectFit
            }
        }
        Column {
            width: page.width-56
            // The full name, from the passwd entry's comment field
            Label {
                id: name
                width: parent.width; font.bold: true
                text: (user.value.split(":")[4] || "").split(",")[0] || Quickshell.env("USER")
            }
            Label { text: "Up " + Theme.duration(Number(up.value.split(" ")[0])); color: Theme.subtext }
        }
    }
    Label { width: parent.width; text: Desktop.batteryText; color: Theme.subtext }
    Label { visible: !!text; text: inhibitors.value; width: parent.width; wrapMode: Text.Wrap; color: Theme.yellow }
    Label { id: warning; visible: !!text; width: parent.width; wrapMode: Text.Wrap; color: Theme.red }
    Repeater {
        model: page.pending ? [] : page.actions
        delegate: Action {
            required property var modelData
            width: page.width
            fill: Theme.surface0
            text: modelData.icon + "   " + modelData.label
            ink: modelData.confirm ? Theme.red : Theme.text
            onClicked: {
                if (!modelData.confirm) page.execute(modelData)
                else { page.seconds = 10; page.pending = modelData }
            }
        }
    }
    Column {
        visible: !!page.pending
        spacing: 8
        Label { text: (page.pending?.label ?? "") + " in " + page.seconds + " seconds"; color: Theme.yellow }
        Row {
            spacing: 8
            Action { text: "Cancel"; fill: Theme.surface0; onClicked: page.pending = null }
            Action { text: (page.pending?.label ?? "") + " now"; ink: Theme.red; onClicked: page.execute(page.pending) }
        }
    }
    Timer {
        id: countdown
        running: !!page.pending && page.seconds > 0 && !command.running
        interval: 1000; repeat: true
        onTriggered: if (--page.seconds === 0) page.execute(page.pending)
    }
}
