import Quickshell.Services.Pipewire
import QtQuick
import qs

Scroll {
    id: root
    component Devices: Repeater {
        id: devices
        property var current
        signal picked(var node)
        Rectangle {
            id: dev
            required property var modelData
            readonly property bool on: modelData === devices.current
            width: parent.width; height: 42; radius: Theme.radiusSmall
            color: on ? Theme.primary : area.containsMouse ? Theme.cardHover : Theme.card
            Label { anchors { fill: parent; leftMargin: 14; rightMargin: 14 } text: dev.modelData.description || dev.modelData.name; color: dev.on ? Theme.ink : Theme.text }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: devices.picked(dev.modelData) }
        }
    }
    component Level: Setting {
        id: level
        property var node
        title: ""
        Row {
            spacing: 10
            Button { icon: Audio.icon(level.node?.audio?.volume ?? 0, level.node?.audio?.muted ?? false); flat: true; implicitWidth: 36; onClicked: Audio.toggleMute(level.node) }
            Slider { width: 280; anchors.verticalCenter: parent.verticalCenter; value: (level.node?.audio?.volume ?? 0) * 100; dimmed: level.node?.audio?.muted ?? false; onMoved: v => Audio.setVolume(level.node, v / 100) }
            Label { width: 32; anchors.verticalCenter: parent.verticalCenter; text: Math.round((level.node?.audio?.volume ?? 0) * 100); size: 13; color: Theme.muted }
        }
    }
    Card {
        width: parent.width
        Label { text: "Output"; font.bold: true }
        Devices { model: Audio.sinks; current: Audio.sink; onPicked: n => Pipewire.preferredDefaultAudioSink = n }
        Level { title: "Volume"; node: Audio.sink }
    }
    Card {
        width: parent.width
        Setting { title: "Equalizer"; hint: "For " + (Audio.sink?.description ?? "this output") + ". Every output keeps its own."; Switch { checked: Equalizer.on; onToggled: on => Equalizer.setOn(on) } }
        EqControls { width: parent.width }
    }
    Card {
        width: parent.width
        Label { text: "Microphone"; font.bold: true }
        Devices { model: Audio.sources; current: Audio.source; onPicked: n => Pipewire.preferredDefaultAudioSource = n }
        Level { title: "Volume"; node: Audio.source }
    }
    Card {
        width: parent.width
        Label { text: "Apps"; font.bold: true }
        Label { visible: Audio.streams.length === 0; text: "Nothing is playing."; size: 13; color: Theme.muted }
        Repeater { model: Audio.streams; Level { required property var modelData; node: modelData; title: Audio.title(modelData) } }
    }
    Card {
        width: parent.width
        Label { text: "Player"; font.bold: true }
        SettingSwitch { title: "Lyrics"; hint: "Shows the words of the song in place of the cover. Sends title, artist, album and length to lrclib.net."; key: "lyrics" }
    }
}
