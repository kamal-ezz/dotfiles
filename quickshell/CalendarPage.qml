pragma ComponentBehavior: Bound
import QtQuick

Column {
    id: calendar
    width: 294; spacing: 6
    focus: true
    readonly property int first: Qt.locale().firstDayOfWeek % 7
    function isoWeek(day) {
        const thursday = new Date(Date.UTC(day.getFullYear(), day.getMonth(), day.getDate()+3-(day.getDay()+6)%7))
        return 1 + Math.floor((thursday - Date.UTC(thursday.getUTCFullYear(),0,1))/604800000)
    }
    property date current: new Date(Desktop.now.getFullYear(), Desktop.now.getMonth(), 1)
    function shift(delta) { current = new Date(current.getFullYear(),current.getMonth()+delta,1) }
    function today() { current = new Date(Desktop.now.getFullYear(), Desktop.now.getMonth(), 1) }
    Keys.onLeftPressed: shift(-1)
    Keys.onRightPressed: shift(1)
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Home) today()
        if (event.key === Qt.Key_PageUp) shift(-1)
        if (event.key === Qt.Key_PageDown) shift(1)
    }
    WheelHandler { onWheel: event => calendar.shift(event.angleDelta.y > 0 ? -1 : 1) }
    Heading { text: Qt.formatDate(Desktop.now,"dddd") }
    Label {
        text: Qt.formatDate(Desktop.now, "d MMMM yyyy") + " · Week " + calendar.isoWeek(Desktop.now)
        color: Theme.subtext
    }
    Row {
        Action { width: 42; text: "󰅁"; onClicked: calendar.shift(-1) }
        Action {
            width: 210; bold: true; ink: Theme.accent
            text: Qt.formatDate(calendar.current, "MMMM yyyy")
            onClicked: calendar.today()
        }
        Action { width: 42; text: "󰅂"; onClicked: calendar.shift(1) }
    }
    Grid {
        columns: 7
        Repeater {
            model: 49
            delegate: Label {
                id: cell
                required property int index
                property date day: new Date(calendar.current.getFullYear(), calendar.current.getMonth(),
                                            1 + index - 7 - (calendar.current.getDay() + 7 - calendar.first) % 7)
                property bool today: index >= 7 && day.toDateString() === Desktop.now.toDateString()
                width: 42; height: 32
                horizontalAlignment: Text.AlignHCenter
                text: index < 7 ? ["Su","Mo","Tu","We","Th","Fr","Sa"][(index+calendar.first)%7] : day.getDate()
                color: today ? Theme.base : index < 7 ? Theme.subtext
                     : day.getMonth() !== calendar.current.getMonth() ? Theme.overlay0
                     : [0, 6].includes(day.getDay()) ? Theme.pink : Theme.text
                Rectangle {
                    anchors.centerIn: parent; z: -1
                    visible: cell.today
                    width: 30; height: 30; radius: 15; color: Theme.accent
                }
            }
        }
    }
}
