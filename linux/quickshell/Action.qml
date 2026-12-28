pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

Rectangle {
    id: root
    property alias text: label.text
    property alias ink: label.color
    property alias size: label.font.pixelSize
    property alias bold: label.font.bold
    property string tip
    property color fill: "transparent"
    property bool compact: false
    readonly property bool hovered: mouse.containsMouse
    signal clicked()
    signal secondary()
    signal middle()
    property var wheelAction: null
    implicitHeight: 32
    implicitWidth: label.implicitWidth + (compact ? 12 : 18)
    color: mouse.pressed ? Theme.overlay0 : hovered ? Theme.surface1 : fill
    opacity: enabled ? 1 : 0.52
    radius: Theme.windowRadius
    Label {
        id: label
        anchors.centerIn: parent
        width: Math.min(implicitWidth, parent.width - 4)
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onEntered: if (root.tip) delay.restart()
        onExited: root.hideHint()
        onPressed: root.hideHint()
        onClicked: event => {
            if (event.button === Qt.RightButton) root.secondary()
            else if (event.button === Qt.MiddleButton) root.middle()
            else root.clicked()
        }
        onWheel: event => {
            if (root.wheelAction) root.wheelAction(Math.sign(event.angleDelta.y))
            else event.accepted = false
        }
    }
    function hideHint() {
        delay.stop()
        hint.active = false
    }
    Timer {
        id: delay
        interval: 450
        onTriggered: if (root.hovered && root.visible) hint.active = true
    }
    onVisibleChanged: if (!visible) hideHint()
    Loader {
        id: hint
        active: false
        sourceComponent: PopupWindow {
            anchor.item: root
            anchor.edges: Edges.Bottom // qmllint disable incompatible-type
            anchor.gravity: Edges.Bottom // qmllint disable incompatible-type
            anchor.margins.bottom: -7
            visible: root.hovered && !!root.tip
            color: "transparent"
            implicitWidth: description.width + 36
            implicitHeight: description.implicitHeight + 16
            Rectangle {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                radius: Theme.windowRadius
                color: Theme.base
                border.color: Qt.alpha(Theme.accent, 0.45)
                Label {
                    id: description
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, 500, root.Screen.width - 36)
                    wrapMode: Text.Wrap
                    text: root.tip
                }
            }
        }
    }
}
