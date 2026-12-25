import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import qs

// Opens from the volume in the bar: outputs, microphone and the volume of each app.
Item {
    id: root
    readonly property int panelWidth: 400
    implicitHeight: head.height + 12 + list.contentHeight

    component Devices: Repeater {
        id: devices
        property var current
        signal picked(var node)
        Rectangle {
            id: dev
            required property var modelData
            readonly property bool on: modelData === devices.current
            width: parent.width; height: 36; radius: Theme.radiusSmall
            color: on ? Theme.primary : area.containsMouse ? Theme.cardHover : Theme.card
            Label { anchors { fill: parent; leftMargin: 12; rightMargin: 12 } text: dev.modelData.description || dev.modelData.name; size: 13; color: dev.on ? Theme.ink : Theme.text }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: devices.picked(dev.modelData) }
        }
    }
    component Level: RowLayout {
        id: level
        property var node
        property bool mic: false
        readonly property real volume: node?.audio?.volume ?? 0
        readonly property bool muted: node?.audio?.muted ?? false
        width: parent?.width ?? 0
        spacing: 10
        Button { icon: level.mic ? (level.muted ? "󰍭" : "󰍬") : Audio.icon(level.volume, level.muted); flat: true; implicitWidth: 34; implicitHeight: 30; onClicked: Audio.toggleMute(level.node) }
        Slider { Layout.fillWidth: true; value: level.volume * 100; dimmed: level.muted; onMoved: v => Audio.setVolume(level.node, v / 100) }
        Label { text: Math.round(level.volume * 100); size: 12; color: Theme.muted; Layout.preferredWidth: 26; horizontalAlignment: Text.AlignRight }
    }

    RowLayout {
        id: head
        width: parent.width
        height: 34
        Label { Layout.fillWidth: true; text: "Sound"; size: 16; font.bold: true }
        Button { icon: "󰒓"; size: 13; implicitHeight: 32; onClicked: UI.settings("Sound") }
    }
    Scroll {
        id: list
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 12; bottom: parent.bottom }
        Card {
            width: parent.width
            Label { text: "Output"; size: 13; font.bold: true }
            Level { node: Audio.sink }
            Devices { model: Audio.sinks; current: Audio.sink; onPicked: n => Pipewire.preferredDefaultAudioSink = n }
        }
        Card {
            visible: Audio.sources.length > 0
            width: parent.width
            Label { text: "Microphone"; size: 13; font.bold: true }
            Label { visible: Audio.listeners.length > 0; width: parent.width; wrapMode: Text.Wrap; size: 12; color: Theme.error; text: "Listening now: " + Audio.listeners.map(n => Audio.title(n)).join(", ") }
            Level { visible: Audio.source !== null; mic: true; node: Audio.source }
            Devices { model: Audio.sources; current: Audio.source; onPicked: n => Pipewire.preferredDefaultAudioSource = n }
        }
        Card {
            width: parent.width
            Label { text: "Apps"; size: 13; font.bold: true }
            Label { visible: Audio.streams.length === 0; text: "Nothing is playing."; size: 13; color: Theme.muted }
            Repeater {
                model: Audio.streams
                Column {
                    required property var modelData
                    width: parent.width
                    Label { width: parent.width; text: Audio.title(modelData); size: 13; color: Theme.muted }
                    Level { node: modelData }
                }
            }
        }
    }
}
