pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import Quickshell.Services.UPower

Column {
    id: page
    width: 340; spacing: 8
    readonly property var bat: Desktop.battery
    readonly property var cells: UPower.devices.values.filter(d => d.isLaptopBattery && d.isPresent)
    readonly property var health: cells[0]?.healthPercentage || 0
    Heading { text: "   " + Desktop.batteryText }
    Rectangle {
        width: page.width; height: 7; radius: 4; color: Theme.surface1
        Rectangle {
            width: parent.width*Desktop.charge/100; height: 7; radius: 4
            color: Desktop.batteryColors[Desktop.batteryLevel] ?? Theme.accent
        }
    }
    Label {
        readonly property string time: page.bat?.timeToEmpty ? Theme.duration(page.bat.timeToEmpty) + " left · "
                                     : page.bat?.timeToFull ? Theme.duration(page.bat.timeToFull) + " to full · " : ""
        text: time + Math.abs(page.bat?.changeRate || 0).toFixed(1) + " W"
              + (page.health ? " · Health " + Math.round(page.health) + "%" : "")
        color: Theme.subtext
    }
    Heading { text: "Power profile" }
    Row {
        spacing: 4
        Repeater {
            model: ["Power saver", "Balanced"].concat(PowerProfiles.hasPerformanceProfile ? ["Performance"] : [])
            delegate: Action {
                required property string modelData
                required property int index
                text: modelData
                width: PowerProfiles.hasPerformanceProfile ? 110 : 168
                fill: PowerProfiles.profile === index ? Theme.accent : Theme.surface0
                ink: PowerProfiles.profile === index ? Theme.base : Theme.text
                onClicked: PowerProfiles.profile = index
            }
        }
    }
    Label {
        visible: PowerProfiles.profile === PowerProfile.Performance && !!PowerProfiles.degradationReason
        text: "Performance limited · " + PerformanceDegradationReason.toString(PowerProfiles.degradationReason)
        color: Theme.yellow
    }
    Readout { id: limit; command: ["python3",Desktop.dir+"charge.py"]; interval: 5000 }
    Process {
        id: change
        onExited: code => {
            error.visible = code !== 0
            limit.refresh()
        }
    }
    Action {
        visible: !!limit.value
        enabled: !change.running
        property bool active: limit.value.startsWith("true")
        property int end: Number(limit.value.split(" ")[1] || 0)
        text: "Protect the battery · " + (active ? (end > 0 && end < 100 ? "Stops at "+end+"%" : "On") : "Off")
        fill: Theme.surface0
        ink: active ? Theme.accent : Theme.text
        onClicked: change.exec(["python3",Desktop.dir+"charge.py",String(!active)])
    }
    Label { id: error; visible: false; color: Theme.red; text: "Couldn't change charge protection" }
    Repeater {
        model: UPower.devices.values.filter(d => d.isPresent && !d.powerSupply && d.percentage > 0)
        delegate: Label {
            required property var modelData
            width: page.width
            text: (modelData.model || modelData.nativePath) + " · " + Math.round(modelData.percentage*100) + "%"
        }
    }
}
