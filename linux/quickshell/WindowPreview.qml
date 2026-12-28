import QtQuick
import Quickshell.Wayland

Rectangle {
    id: card
    required property var client
    property bool selected: false
    radius: Theme.windowRadius
    color: selected ? Theme.surface1 : Theme.surface0
    border.color: selected ? Theme.accent : Theme.surface2
    border.width: selected ? 2 : 1
    ScreencopyView {
        id: preview
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -14
        captureSource: card.client?.wayland ?? null
        live: false
        readonly property real scaleFactor: Math.min((card.width - 16) / Math.max(1, sourceSize.width),
                                                     (card.height - 40) / Math.max(1, sourceSize.height))
        width: Math.max(0, sourceSize.width * scaleFactor)
        height: Math.max(0, sourceSize.height * scaleFactor)
    }
    Label {
        anchors.centerIn: parent
        width: parent.width - 18
        horizontalAlignment: Text.AlignHCenter
        visible: !preview.hasContent
        color: Theme.lavender
        text: card.client?.wayland?.appId ?? ""
    }
    Label {
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 9 }
        color: card.selected ? Theme.text : Theme.subtext
        text: card.client?.title ?? ""
    }
}
