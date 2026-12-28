pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import Quickshell.Widgets

Column {
    id: page
    width: 660; spacing: 8
    focus: true
    property var scenes: ({files: []})
    function choose(index) {
        if (!change.running && scenes.files[index]) change.exec(["python3",Desktop.dir+"wallpaper.py",scenes.files[index]])
    }
    Keys.onPressed: event => {
        if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) choose(event.key-Qt.Key_1)
    }
    Readout { command: ["python3",Desktop.dir+"wallpaper.py"]; onResult: data => page.scenes = JSON.parse(data) }
    Process { id: change; onExited: code => { if (!code) Desktop.close(); else error.visible = true } }
    Heading { text: "Wallpapers" }
    GridView {
        id: grid
        width: parent.width; height: Math.min(480, Math.ceil(count/3)*152)
        cellWidth: 220; cellHeight: 152
        clip: true
        model: page.scenes.files
        delegate: Rectangle {
            id: tile
            required property string modelData
            required property int index
            readonly property string title: modelData.split("/").pop().replace(/\.[^.]+$/, "")
            width: 212; height: 144; radius: Theme.windowRadius
            color: hover.containsMouse ? Theme.surface1 : Theme.surface0
            border.color: page.scenes.current === modelData ? Theme.accent : "transparent"
            ClippingRectangle {
                x: 4; y: 4; width: 204; height: 110
                radius: Math.max(0, tile.radius - x)
                color: "transparent"
                Image {
                    anchors.fill: parent
                    source: "file://" + tile.modelData.split("/").map(encodeURIComponent).join("/")
                    sourceSize.width: 408; asynchronous: true; fillMode: Image.PreserveAspectCrop
                }
            }
            Label {
                x: 8; y: 114; width: 196; height: 30
                text: (tile.index < 9 ? (tile.index+1) + "  " : "") + tile.title
            }
            MouseArea { id: hover; anchors.fill: parent; hoverEnabled: true; onClicked: page.choose(tile.index) }
        }
    }
    Label { id: error; visible: false; text: "Couldn't apply the wallpaper"; color: Theme.red }
    Label { visible: !grid.count; text: "No wallpapers found. Add images to Pictures/Wallpapers." }
}
