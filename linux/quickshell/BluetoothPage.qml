pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import Quickshell.Bluetooth

Column {
    id: page
    width: 340; spacing: 8
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool powered: !!adapter?.enabled
    property bool searching: false
    property var prompt: ({})
    property var pairing: null
    property string problem: ""
    onPoweredChanged: if (!powered) searching = false
    Binding { target: page.adapter; property: "discovering"; value: true; when: page.powered && page.searching }
    Process {
        id: agent
        command: ["python3",Desktop.dir+"pairing.py"]
        running: page.powered
        stdinEnabled: true
        stdout: SplitParser { onRead: line => page.prompt = JSON.parse(line) }
        onExited: code => { if (code) page.problem = "Pairing agent unavailable" }
    }
    Heading {
        text: "󰂯   Bluetooth"
        Action {
            anchors.right: parent.right
            fill: Theme.surface0
            text: page.powered ? "On" : "Off"
            enabled: !!page.adapter
            onClicked: page.adapter.enabled = !page.powered
        }
    }
    Label { visible: !page.powered; text: page.adapter ? "Bluetooth is off" : "No Bluetooth adapter" }
    Label { visible: !!text; text: page.problem; color: Theme.red }
    Column {
        visible: !!page.prompt.text
        width: page.width; spacing: 6
        Label { width: page.width; wrapMode: Text.Wrap; text: page.prompt.text || "" }
        Heading { visible: !!text; text: page.prompt.code || "" }
        Row {
            visible: !!page.prompt.question
            Action { text: "Cancel"; onClicked: agent.write("no\n") }
            Action { text: "Pair"; fill: Theme.surface0; onClicked: agent.write("yes\n") }
        }
    }
    Stack {
        visible: page.powered
        Repeater {
            id: devices
            model: (page.adapter?.devices.values ?? [])
                .filter(d => d.paired || d.connected || (page.searching && !!d.name))
                .sort((a,b) => b.connected-a.connected || b.paired-a.paired || a.name.localeCompare(b.name))
            delegate: Row {
                id: line
                required property var modelData
                property var device: modelData
                Connections {
                    target: line.device
                    function onPairedChanged() {
                        if (page.pairing === line.device && line.device.paired) {
                            page.pairing = null
                            page.prompt = ({})
                            line.device.trusted = true
                            if (!line.device.connected) line.device.connect()
                        }
                    }
                    function onPairingChanged() {
                        if (page.pairing === line.device && !line.device.pairing && !line.device.paired)
                            page.problem = "Couldn't pair with " + line.device.name
                    }
                }
                Action {
                    width: page.width-36
                    ink: line.device.connected ? Theme.accent : Theme.text
                    readonly property string status: line.device.pairing ? "Pairing…"
                        : line.device.connected ? "Disconnect" : !line.device.paired ? "Pair"
                        : line.device.state === BluetoothDeviceState.Connecting ? "Connecting…" : "Connect"
                    text: line.device.name
                        + (line.device.batteryAvailable ? " · " + Math.round(100*line.device.battery) + "%" : "")
                        + " · " + status
                    tip: text
                    onClicked: {
                        page.problem = ""
                        if (line.device.connected) line.device.disconnect()
                        else if (line.device.pairing) line.device.cancelPair()
                        else if (line.device.paired) line.device.connect()
                        else { page.pairing = line.device; line.device.pair() }
                    }
                }
                Action {
                    visible: line.device.paired
                    text: "󰆴"
                    tip: "Forget device"
                    ink: Theme.red
                    onClicked: line.device.forget()
                }
            }
        }
    }
    Label {
        visible: page.powered && (!devices.count || page.searching)
        text: page.searching ? "Searching · Put your device in pairing mode" : "No paired devices"
        color: Theme.subtext
    }
    Action {
        visible: page.powered
        fill: Theme.surface0
        text: page.searching ? "Stop searching" : "＋ Add device"
        onClicked: page.searching = !page.searching
    }
}
