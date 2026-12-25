import Quickshell
import Quickshell.Wayland
import QtQuick

// Short volume display at the bottom.
PanelWindow {
    id: osd
    property bool shown: false
    property bool armed: false
    screen: Quickshell.screens.find(s => s.name === UI.focusedScreen()) ?? UI.primaryScreen
    visible: shown
    anchors.bottom: true
    margins.bottom: 90
    implicitWidth: 280
    implicitHeight: 52
    color: "transparent"
    exclusiveZone: 0
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rice-osd"

    function pop() { if (armed && UI.panel !== "dashboard" && UI.panel !== "sound") { shown = true; gone.restart(); } }
    Connections { target: Audio; function onVolumeChanged() { osd.pop(); } function onMutedChanged() { osd.pop(); } }
    Timer { id: gone; interval: 1400; onTriggered: osd.shown = false }
    Timer { interval: 3000; running: true; onTriggered: osd.armed = true }

    Frame {
        anchors.fill: parent
        shadow: false
        radius: Theme.round(26)
        Icon { x: 20; height: parent.height; text: Audio.icon(Audio.volume, Audio.muted); size: 20; color: Audio.muted ? Theme.error : Theme.primary }
        Slider { anchors { left: parent.left; leftMargin: 54; right: number.left; rightMargin: 12; verticalCenter: parent.verticalCenter } value: Audio.volume * 100; dimmed: Audio.muted }
        Label { id: number; anchors { right: parent.right; rightMargin: 20 } width: 28; height: parent.height; text: Math.round(Audio.volume * 100); horizontalAlignment: Text.AlignRight }
    }
}
