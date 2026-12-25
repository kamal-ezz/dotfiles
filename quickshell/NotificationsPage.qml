pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Widgets

Column {
    id: page
    width: 380; spacing: 8
    function act(mode, key) {
        const args = ["python3", Desktop.dir+"notification_log.py", mode]
        if (key !== undefined) args.push(String(key))
        Desktop.run(args)
        if (mode === "open") Desktop.close()
    }
    Heading {
        text: "󰂚   Notifications"
        Action {
            visible: !!Desktop.notices.length
            anchors.right: parent.right
            text: "Clear all"; fill: Theme.surface0
            onClicked: page.act("clear")
        }
    }
    Label { visible: !Desktop.notices.length; text: "No notifications"; color: Theme.subtext; height: 54 }
    Stack {
        limit: 480
        Repeater {
            model: Desktop.notices
            delegate: Rectangle {
                id: card
                required property var modelData
                readonly property var entry: modelData
                width: page.width; height: content.height + 20; radius: Theme.windowRadius
                color: hover.containsMouse ? Theme.surface1 : Theme.surface0
                MouseArea {
                    id: hover
                    anchors.fill: parent; hoverEnabled: true
                    onClicked: page.act("open", card.entry.key)
                }
                IconImage {
                    x: 8; y: 12; implicitSize: 24
                    source: Quickshell.iconPath(
                        card.entry.desktop
                        || (card.entry.icon && !card.entry.icon.includes("/") ? card.entry.icon : "")
                        || card.entry.app.toLowerCase(),
                        "dialog-information")
                }
                Column {
                    id: content
                    x: 40; y: 10; width: card.width - 76; spacing: 4
                    Label {
                        width: parent.width
                        text: (card.entry.app || card.entry.desktop || "Notification") + " · "
                              + Qt.formatDateTime(new Date(card.entry.time*1000), "dd MMM HH:mm")
                        color: card.entry.urgency === 2 ? Theme.red : Theme.subtext
                    }
                    Label { width: parent.width; text: card.entry.summary; font.bold: true }
                    Label {
                        width: parent.width
                        text: card.entry.body.replace(/<[^>]+>/g,"").replace(/&amp;/g,"&").replace(/&lt;/g,"<").replace(/&gt;/g,">")
                        visible: !!text; wrapMode: Text.Wrap; maximumLineCount: 4
                    }
                }
                Action { anchors.right: parent.right; text: "×"; onClicked: page.act("dismiss",card.entry.key) }
            }
        }
    }
    Action {
        text: "󰂛   Do not disturb · " + (Desktop.quiet ? "On" : "Off")
        ink: Desktop.quiet ? Theme.red : Theme.text
        fill: Theme.surface0
        onClicked: Desktop.run(["env","NO_OSD=1", Desktop.hypr+"dnd.sh","toggle"])
    }
    Label { visible: Desktop.quiet; text: "Battery and critical alerts still appear"; color: Theme.subtext }
}
