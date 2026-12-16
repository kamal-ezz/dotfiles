pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io

Column {
    id: page
    width: 400; spacing: 8
    property bool confirming: false
    // cliphist lists each item as "<id>\t<preview>"
    function itemId(line) { return line.split("\t")[0] }
    function copy(id) {
        if (!id || confirming) return
        Desktop.run(["bash", Desktop.dir+"clipboard.sh", "copy", id])
        Desktop.close()
    }
    Readout {
        id: history
        command: ["cliphist","-preview-width","300","list"]
    }
    Process {
        id: edit
        onExited: { history.refresh(); page.confirming = false; search.forceActiveFocus() }
    }
    Heading {
        text: "󰅌   Clipboard"
        Action {
            anchors.right: parent.right
            visible: history.value.length && !page.confirming
            text: "Clear all"; fill: Theme.surface0
            onClicked: { page.confirming = true; delay.restart() }
        }
    }
    Row {
        visible: page.confirming
        spacing: 8
        Label { text: "Delete all items permanently?"; height: 32 }
        Action { text: "Cancel"; onClicked: page.confirming = false }
        Action {
            text: "Delete all"; ink: Theme.red
            enabled: !delay.running
            onClicked: edit.exec(["cliphist", "wipe"])
        }
        // Delete all works half a second after it shows, so the click that
        // asked for it can't also confirm it
        Timer { id: delay; interval: 500 }
    }
    Field {
        id: search
        focus: true
        placeholderText: "Search clipboard history"
        onTextChanged: list.currentIndex = 0
        onAccepted: page.copy(page.itemId(list.model[list.currentIndex] ?? ""))
        Keys.onDownPressed: list.incrementCurrentIndex()
        Keys.onUpPressed: list.decrementCurrentIndex()
        Keys.onPressed: event => {
            if (event.key === Qt.Key_PageDown) list.currentIndex = Math.min(list.count-1, list.currentIndex+6)
            if (event.key === Qt.Key_PageUp) list.currentIndex = Math.max(0,list.currentIndex-6)
        }
    }
    ListView {
        id: list
        width: parent.width
        height: Math.min(460, contentHeight)
        clip: true
        model: history.value.split("\n")
            .filter(line => /^\d+\t/.test(line) && line.toLowerCase().includes(search.text.toLowerCase()))
        onModelChanged: currentIndex = count ? 0 : -1
        delegate: Rectangle {
            id: entry
            required property string modelData
            property string key: page.itemId(modelData)
            property string preview: modelData.slice(key.length+1)
            property bool picture: /^\[\[ binary data .* (png|jpg|jpeg|webp|gif)/i.test(preview)
            width: list.width; height: picture ? 70 : 50; radius: Theme.windowRadius
            color: ListView.isCurrentItem || mouse.containsMouse ? Theme.surface1 : "transparent"
            MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: page.copy(entry.key) }
            Loader {
                active: entry.picture
                sourceComponent: Image {
                    width: 64; height: 64; fillMode: Image.PreserveAspectFit
                    Readout {
                        id: thumb
                        command: ["bash",Desktop.dir+"clipboard.sh","thumbnail",entry.key]
                    }
                    source: thumb.value ? "data:image/png;base64,"+thumb.value : ""
                }
            }
            Label {
                x: entry.picture ? 72 : 8
                width: parent.width-x-36; height: parent.height
                text: entry.preview; wrapMode: Text.Wrap; maximumLineCount: 2
            }
            Action {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                text: "×"; ink: Theme.red
                onClicked: edit.exec(["bash",Desktop.dir+"clipboard.sh","delete",entry.key])
            }
        }
    }
    Label { visible: !list.count; text: history.value ? "No matches" : "Nothing copied yet" }
    Label { text: "↑ ↓ Select     Enter Copy     Esc Close"; color: Theme.subtext }
}
