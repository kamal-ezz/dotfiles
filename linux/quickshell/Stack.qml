import QtQuick
import QtQuick.Controls as Controls

Flickable {
    default property alias items: stack.data
    property int limit: 440
    width: parent.width
    implicitHeight: Math.min(limit, contentHeight)
    contentHeight: stack.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Controls.ScrollBar.vertical: Controls.ScrollBar {}
    Column { id: stack; width: parent.width; spacing: 6 }
}
