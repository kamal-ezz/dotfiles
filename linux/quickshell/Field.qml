import QtQuick
import QtQuick.Controls

TextField {
    width: parent.width
    height: 34
    color: Theme.text
    placeholderTextColor: Theme.subtext
    font.family: Theme.font
    font.pixelSize: 13
    background: Rectangle {
        radius: Theme.windowRadius
        color: Theme.surface0
        border.color: parent.activeFocus ? Theme.accent : Theme.surface1
    }
}
