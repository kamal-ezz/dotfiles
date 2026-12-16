pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Networking

Column {
    id: page
    width: 340; spacing: 8
    readonly property var device: Desktop.wifi
    readonly property bool available: !!device && Networking.wifiHardwareEnabled
    readonly property bool online: available && Networking.wifiEnabled
    property var selected: null
    property string error: ""
    Binding { target: page.device; property: "scannerEnabled"; value: true; when: page.online }
    function join() {
        if (!selected || password.text.length < 8 || password.text.length > 63) {
            error = "The password needs 8 to 63 characters"
            return
        }
        error = ""
        selected.connectWithPsk(password.text)
        password.clear()
    }
    Heading {
        text: "   Wi-Fi"
        Action {
            anchors.right: parent.right
            text: page.online ? "On" : "Off"
            fill: Theme.surface0
            enabled: page.available
            onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
        }
    }
    Label {
        visible: !!Desktop.wired
        text: "Ethernet · " + (Desktop.wired?.name || "")
    }
    Label {
        width: parent.width
        visible: !page.online || !list.count
        text: !page.device ? "No Wi-Fi adapter" : !page.available ? "Wi-Fi disabled by hardware"
            : page.online ? "Looking for networks…" : "Wi-Fi is off"
    }
    Label { visible: !!page.error; text: page.error; width: parent.width; color: Theme.red }
    Stack {
        visible: page.online
        Repeater {
            id: list
            model: (page.device?.networks.values ?? []).slice()
                .sort((a,b) => b.connected-a.connected || b.known-a.known || b.signalStrength-a.signalStrength)
            delegate: Column {
                id: row
                width: page.width
                required property var modelData
                readonly property var net: modelData
                readonly property bool open: [WifiSecurityType.Open, WifiSecurityType.Owe].includes(net.security)
                readonly property bool psk: [WifiSecurityType.Sae, WifiSecurityType.Wpa2Psk, WifiSecurityType.WpaPsk]
                    .includes(net.security)
                Connections {
                    target: row.net
                    function onConnectionFailed(reason) {
                        page.error = "Couldn't connect · " + ConnectionFailReason.toString(reason)
                        if (row.psk) { page.selected = row.net; password.forceActiveFocus() }
                    }
                    function onConnectedChanged() {
                        if (row.net.connected) { page.selected = null; page.error = "" }
                    }
                }
                Action {
                    width: parent.width
                    ink: row.net.connected ? Theme.accent : Theme.text
                    text: (row.open ? "  " : "  ") + row.net.name
                          + " · " + Math.round(row.net.signalStrength*100) + "%"
                          + (row.net.stateChanging ? " · Working…" : row.net.connected ? " · Disconnect"
                             : row.net.known ? " · Saved" : "")
                    onClicked: {
                        page.error = ""
                        if (row.net.stateChanging) return
                        if (row.net.connected) row.net.disconnect()
                        else if (row.net.known || row.open) row.net.connect()
                        else if (row.psk) {
                            password.clear()
                            page.selected = row.net
                            password.forceActiveFocus()
                        } else page.error = "This network requires additional sign-in settings."
                    }
                }
            }
        }
    }
    Row {
        visible: !!page.selected && page.online
        spacing: 6
        Field {
            id: password
            width: 246
            placeholderText: "Password for " + (page.selected?.name || "")
            echoMode: TextInput.Password
            onAccepted: page.join()
        }
        Action { text: "Connect"; fill: Theme.surface0; onClicked: page.join() }
    }
}
