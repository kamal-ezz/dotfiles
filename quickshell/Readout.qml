import QtQuick
import Quickshell.Io

// Runs a command and keeps its output in value: at start, on refresh() and,
// with an interval, every interval ms. A refresh() while it runs queues one more run.
Process {
    id: job
    property string value: ""
    property int interval: 0
    signal result(string output)
    property bool pending: false
    function refresh() {
        if (running) pending = true
        else running = true
    }
    onExited: if (pending) {
        pending = false
        Qt.callLater(refresh)
    }
    Component.onCompleted: refresh()
    stdout: StdioCollector {
        onStreamFinished: {
            job.value = text.replace(/\n$/, "")
            job.result(job.value)
        }
    }
    property Timer timer: Timer {
        running: job.interval > 0
        interval: job.interval
        repeat: true
        onTriggered: job.refresh()
    }
}
