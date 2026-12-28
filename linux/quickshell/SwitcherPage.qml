pragma ComponentBehavior: Bound
import QtQuick

Column {
    id: page
    width: Math.min(Screen.width - 96, Desktop.choices.length * 242 - 12)
    spacing: 12
    Label {
        width: parent.width
        color: Theme.accent
        font.bold: true
        text: "Recent windows   ·   " + (Desktop.choice + 1) + " / " + Desktop.choices.length
    }
    ListView {
        width: parent.width; height: 164
        orientation: ListView.Horizontal
        clip: true; spacing: 12
        model: Desktop.choices
        currentIndex: Desktop.choice
        highlightMoveDuration: 80
        delegate: WindowPreview {
            required property int index
            required property var modelData
            client: modelData
            selected: ListView.isCurrentItem
            width: 230; height: 164
            MouseArea {
                anchors.fill: parent
                onClicked: { Desktop.choice = parent.index; Desktop.accept() }
            }
        }
    }
    Label { text: "Release Alt to switch   ·   Esc to cancel"; color: Theme.subtext }
    Component.onCompleted: forceActiveFocus()
    Keys.onReturnPressed: Desktop.accept()
    Keys.onReleased: event => { if (event.key === Qt.Key_Alt) Desktop.accept() }
}
