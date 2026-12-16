import QtQuick

Rectangle {
    default property alias content: row.data
    height: 34
    width: row.implicitWidth + 10
    radius: Theme.windowRadius
    color: Qt.alpha(Theme.base, 0.65)
    border.color: Qt.alpha(Theme.accent, 0.12)
    Row { id: row; anchors.centerIn: parent }
}
