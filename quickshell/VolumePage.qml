pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Services.Pipewire

Stack {
    id: page
    width: 350
    limit: 560
    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio && !(n.isStream && n.isSink))
    PwObjectTracker { objects: page.nodes }
    Repeater {
        model: ["Output", "Microphone", "Applications"]
        delegate: Column {
            id: section
            required property string modelData
            required property int index
            width: page.width
            property var devices: page.nodes.filter(n => section.index === 2 ? n.isStream
                                                    : !n.isStream && n.isSink === (section.index === 0))
            visible: index !== 2 || devices.length > 0
            Heading { text: section.modelData }
            Label { visible: !section.devices.length; text: "No devices"; color: Theme.subtext }
            Repeater {
                model: section.devices
                delegate: Column {
                    id: row
                    required property var modelData
                    readonly property var audio: modelData.audio
                    readonly property bool current: modelData === Pipewire.defaultAudioSink
                                                    || modelData === Pipewire.defaultAudioSource
                    readonly property string title: modelData.properties["application.name"]
                                                    || modelData.description || modelData.name
                    width: section.width
                    Row {
                        Action {
                            width: row.width-92
                            text: (row.current ? "✓  " : "") + row.title
                            ink: row.current ? Theme.accent : Theme.text
                            tip: text
                            onClicked: {
                                if (section.index === 0) Pipewire.preferredDefaultAudioSink = row.modelData
                                if (section.index === 1) Pipewire.preferredDefaultAudioSource = row.modelData
                            }
                        }
                        Label { width: 52; height: 32; text: Math.round(row.audio.volume*100) + "%" }
                        Action {
                            text: row.audio.muted ? "󰝟" : section.index === 1 ? "󰍬" : "󰕾"
                            ink: row.audio.muted ? Theme.red : Theme.text
                            onClicked: row.audio.muted = !row.audio.muted
                        }
                    }
                    Level {
                        value: row.audio.volume * 100
                        onMoved: { row.audio.muted = false; row.audio.volume = value / 100 }
                    }
                }
            }
        }
    }
}
