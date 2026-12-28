import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pam

Scope {
    id: auth
    property string password: ""
    property string failure: ""
    property string lockout: ""
    property bool revealed: false
    property bool checking: false
    property bool done: false
    property bool capsLock: false
    property int layout: 0
    readonly property int length: Array.from(password).length
    signal unlocked

    function clear() {
        password = ""
        revealed = false
    }
    function toggleReveal() {
        if (length > 0 && !checking) revealed = !revealed
    }
    function fail(reason) {
        if (!checking) return
        checking = false
        clear()
        failure = reason
        forget.restart()
    }
    function submit() {
        if (password === "") return
        revealed = false
        lockout = ""
        checking = true
        if (!pam.start()) fail("Authentication failed")
    }
    function key(event) {
        event.accepted = true
        if (checking || done) return
        const erase = event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete
        if (event.isAutoRepeat && !erase) return
        failure = ""
        const ctrl = event.modifiers & Qt.ControlModifier
        const shortcut = event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)
        if (event.key === Qt.Key_CapsLock) {
            keyboard.refresh()
        } else if (event.key === Qt.Key_Escape
                || ctrl && [Qt.Key_U, Qt.Key_A, Qt.Key_Backspace].includes(event.key)) {
            clear()
        } else if (ctrl && event.key === Qt.Key_H) {
            toggleReveal()
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            submit()
        } else if (erase) {
            password = Array.from(password).slice(0, -1).join("")
            if (password === "") revealed = false
        } else if (!shortcut && event.text !== "" && event.text >= " ") {
            password += event.text
        }
    }

    Timer { id: forget; interval: 2000; onTriggered: auth.failure = "" }

    PamContext {
        id: pam
        config: "hyprlock"
        onPamMessage: {
            if (responseRequired) respond(auth.password)
            else if (message.includes("left to unlock")) auth.lockout = message
        }
        onCompleted: result => {
            if (result === PamResult.Success) {
                auth.done = true
                auth.checking = false
                auth.clear()
                auth.unlocked()
            } else {
                auth.fail(auth.lockout || "Authentication failed")
            }
        }
        onError: auth.fail("Authentication failed")
    }

    Process {
        id: keyboard
        property bool again: false
        function refresh() {
            if (running) again = true
            else running = true
        }
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const boards = JSON.parse(text).keyboards
                    const main = boards.find(board => board.main) ?? boards[0]
                    auth.capsLock = main.capsLock
                    auth.layout = main.active_layout_index
                } catch (error) {
                    console.warn("Can't read the keyboard state:", error)
                }
            }
        }
        onExited: if (again) {
            again = false
            Qt.callLater(refresh)
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout") keyboard.refresh()
        }
    }
}
