pragma ComponentBehavior: Bound
import QtQuick

Rectangle {
    id: field
    required property var auth
    required property real unit
    readonly property int length: auth.length
    readonly property bool failed: auth.failure !== ""
    readonly property int most: 16
    property real dots: 0

    width: Math.max(320 * unit, length === 0 ? hint.implicitWidth + 52 * unit : 0) + 4 * unit
    height: 56 * unit
    radius: 28 * unit
    color: "transparent"
    border.width: 2 * unit
    border.color: auth.checking ? Colors.peach : failed && length === 0 ? Colors.red : auth.capsLock ? Colors.yellow : Colors.accent
    Behavior on border.color { ColorAnimation { duration: 800 } }
    Behavior on width {
        NumberAnimation { duration: 800; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0.75, 0.15, 1, 1, 1] }
    }

    onLengthChanged: {
        slide.stop()
        if (length === 0) {
            dots = 0
        } else {
            slide.to = length
            slide.start()
        }
    }
    NumberAnimation { id: slide; target: field; property: "dots"; duration: 200 }

    Rectangle {
        id: inside
        anchors.fill: parent
        anchors.margins: 2 * field.unit
        radius: 26 * field.unit
        color: Qt.alpha(Colors.base, 0.8)
        clip: true

        LockLabel {
            id: hint
            anchors.centerIn: parent
            visible: field.length === 0
            shadow: false
            unit: field.unit
            points: 13
            text: field.failed ? field.auth.failure : "Password…"
            color: field.failed ? Colors.red : Colors.overlay1
        }

        Repeater {
            model: field.auth.revealed ? 0 : Math.ceil(field.dots)
            Rectangle {
                required property int index
                readonly property int whole: Math.floor(field.dots)
                readonly property real part: field.dots - whole
                readonly property real row: 15 * field.dots - 3
                readonly property real start: field.dots > field.most ? (320 + 15 * field.most - 3 - 2 * row) / 2 : (320 - row) / 2
                visible: index >= whole - field.most
                x: (start + index * 15) * field.unit
                y: 20 * field.unit
                width: 12 * field.unit
                height: width
                radius: width / 2
                color: Colors.text
                opacity: part === 0 ? 1 : index === whole ? part : index === whole - field.most ? 1 - part : 1
            }
        }

        Item {
            anchors.centerIn: parent
            width: parent.width - 84 * field.unit
            height: parent.height
            clip: true
            LockLabel {
                visible: field.auth.revealed
                anchors.verticalCenter: parent.verticalCenter
                x: Math.min((parent.width - width) / 2, parent.width - width)
                shadow: false
                unit: field.unit
                points: 13
                text: field.auth.revealed ? field.auth.password : ""
            }
        }

        LockLabel {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: 14 * field.unit
            visible: field.length > 0 && !field.auth.checking
            shadow: false
            unit: field.unit
            points: 15
            text: field.auth.revealed ? "\udb80\ude09" : "\udb80\ude08"
            color: eye.containsMouse ? Colors.text : Colors.overlay1
            MouseArea {
                id: eye
                anchors.fill: parent
                anchors.margins: -8 * field.unit
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: field.auth.toggleReveal()
            }
        }
    }
}
