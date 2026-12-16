pragma ComponentBehavior: Bound
import QtQuick

Column {
    id: page
    width: 340; spacing: 6
    property var night: ({})
    property var kbd: ({level: 0, max: 0, names: []})
    function mired(kelvin) { return 1000000 / kelvin }
    function apply(name, ...args) {
        Desktop.run(["env", "NO_OSD=1", Desktop.hypr + name + ".sh", ...args])
        poll.restart()
    }
    Timer {
        id: poll
        interval: 350
        onTriggered: { brightness.refresh(); keyboard.refresh(); summary.refresh() }
    }
    Readout {
        id: brightness
        command: [Desktop.hypr + "brightness.sh","get"]; interval: 2000
        onResult: data => { if (!light.pressed) light.value = Number(data) }
    }
    Readout {
        id: keyboard
        command: [Desktop.hypr+"kbdlight.sh","get"]; interval: 2000
        onResult: data => { if (data) page.kbd = JSON.parse(data) }
    }
    Readout {
        id: summary
        command: [Desktop.hypr+"nightlight.sh","summary"]; interval: 2000
        onResult: data => {
            if (!data) return
            page.night = JSON.parse(data)
            if (!warmth.pressed && page.night.on)
                warmth.value = page.mired(page.night.kelvin) - page.mired(page.night.neutral)
        }
    }
    Heading { text: "󰃠   Brightness · " + Math.round(light.value) + "%" }
    Level { id: light; from: 1; onMoved: changes.set("brightness",value) }
    Heading { visible: page.kbd.max > 0; text: "󰌌   Keyboard light" }
    Row {
        spacing: 4
        Repeater {
            model: page.kbd.names
            delegate: Action {
                required property string modelData
                required property int index
                width: (page.width - 4*(page.kbd.names.length-1)) / page.kbd.names.length
                text: modelData
                fill: page.kbd.level === index ? Theme.accent : Theme.surface0
                ink: page.kbd.level === index ? Theme.base : Theme.text
                onClicked: page.apply("kbdlight","set",String(index))
            }
        }
    }
    // Keyboards with more levels than names get a slider
    Level {
        visible: page.kbd.max > 0 && !page.kbd.names.length
        to: page.kbd.max; value: page.kbd.level
        onMoved: changes.set("kbdlight", value)
    }
    Heading {
        text: "󰖔   Night light · " + (page.night.on ? page.night.kelvin + " K" : "Off")
        Action {
            anchors.right: parent.right
            fill: Theme.surface0
            text: page.night.on ? "Turn off" : "Turn on"
            onClicked: page.apply("nightlight","toggle")
        }
    }
    Level {
        id: warmth
        // In mired, warmer to the right, as nightlight.sh steps
        visible: !!page.night.available
        from: 0; to: page.mired(page.night.warmest) - page.mired(page.night.neutral)
        onMoved: changes.set("nightlight", Math.round(page.mired(value + page.mired(page.night.neutral)) / 100) * 100)
    }
    Action {
        visible: !!page.night.manual
        text: "󰥔  Follow schedule"
        fill: Theme.surface0
        onClicked: page.apply("nightlight","auto")
    }
    // Slider moves, run at most every 50 ms, and the last one when the page closes
    Timer {
        id: changes
        interval: 50
        property string tool
        property string amount
        function set(name, value) {
            tool = name
            amount = String(Math.round(value))
            if (!running) start()
        }
        onTriggered: page.apply(tool,"set",amount)
        Component.onDestruction: if (running) page.apply(tool,"set",amount)
    }
}
