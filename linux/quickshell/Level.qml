import QtQuick
import QtQuick.Controls

Slider {
    id: slider
    width: parent.width
    height: 24
    to: 100
    stepSize: 1
    background: Rectangle {
        x: slider.leftPadding
        y: (slider.height-height)/2
        width: slider.availableWidth; height: 6; radius: 3
        color: Theme.surface1
        Rectangle {
            height: parent.height; radius: 3
            width: parent.width * slider.visualPosition
            color: Theme.accent
        }
    }
    handle: Rectangle {
        x: slider.leftPadding + slider.visualPosition * (slider.availableWidth-width)
        y: (slider.height-height)/2
        width: 16; height: 16; radius: 8
        color: slider.pressed ? Theme.green : Theme.text
    }
}
