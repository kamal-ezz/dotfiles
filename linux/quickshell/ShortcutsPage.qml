pragma ComponentBehavior: Bound
import QtQuick

Column {
    id: page
    width: Math.min(650, Screen.width - 96)
    spacing: 12
    property var bindings: []
    function combo(b) {
        return [[64,"Super"],[8,"Alt"],[4,"Ctrl"],[1,"Shift"]]
            .filter(m => b.modmask & m[0]).map(m => m[1]).concat(b.key).join(" + ")
    }
    Readout {
        command: ["hyprctl", "-j", "binds"]
        onResult: data => page.bindings = JSON.parse(data || "[]").filter(b => b.description)
    }
    Label { text: "Keyboard shortcuts"; color: Theme.accent; font.pixelSize: 17; font.bold: true }
    Field {
        id: search
        placeholderText: "Search actions or keys…"
        Component.onCompleted: forceActiveFocus()
        Keys.onDownPressed: list.incrementCurrentIndex()
        Keys.onUpPressed: list.decrementCurrentIndex()
    }
    ListView {
        id: list
        width: parent.width; height: Math.min(510, Screen.height - 210)
        clip: true; spacing: 2
        model: page.bindings.filter(b => (b.description + " " + page.combo(b)).toLowerCase().includes(search.text.toLowerCase()))
        delegate: Rectangle {
            id: row
            required property var modelData
            width: page.width; height: 32
            radius: Theme.windowRadius
            color: ListView.isCurrentItem ? Theme.surface1 : "transparent"
            Label { x: 8; width: parent.width / 2 - 12; height: 32; text: row.modelData.description }
            Label {
                anchors.right: parent.right; anchors.rightMargin: 8
                color: Theme.lavender; height: 32; text: page.combo(row.modelData)
            }
        }
    }
    Label { text: list.count + " shortcuts   ·   ↑ ↓ browse   ·   Esc close"; color: Theme.subtext }
}
