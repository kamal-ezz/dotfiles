import QtQuick
import QtQuick.Effects

Item {
    id: label
    property real unit: 1
    property real points: 12
    property bool shadow: true
    property alias text: words.text
    property alias color: words.color
    property alias weight: words.font.weight
    implicitWidth: words.implicitWidth
    implicitHeight: words.implicitHeight

    MultiEffect {
        visible: label.shadow
        anchors.fill: words
        source: label.shadow ? words : null
        brightness: -1
        shadowEnabled: true
        shadowColor: "black"
        shadowBlur: 1
        blurMax: 10
    }
    Text {
        id: words
        textFormat: Text.PlainText
        color: "#e2e0fa"
        font.family: "JetBrainsMono Nerd Font"
        font.pointSize: label.points * label.unit
        font.hintingPreference: Font.PreferNoHinting
        // hyprlock rounds each letter's width (0.8 px per point) to whole pixels.
        font.letterSpacing: (Math.round(label.points * 0.8) - label.points * 0.8) * label.unit
        renderType: Text.NativeRendering
    }
}
