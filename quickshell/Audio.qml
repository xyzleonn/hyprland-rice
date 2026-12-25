pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

Singleton {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    // without the two ends of our own equalizer
    readonly property var nodes: Pipewire.nodes.values.filter(n => !n.name.startsWith("rice_eq"))
    // a program that plays something is a stream that takes audio from the app
    readonly property var streams: nodes.filter(n => n.isStream && n.audio && n.isSink)
    readonly property var sinks: nodes.filter(n => !n.isStream && n.audio && n.isSink)
    readonly property var sources: nodes.filter(n => !n.isStream && n.audio && !n.isSink)

    // programs that listen to a microphone right now. One that takes what the computer plays has a link to an output instead.
    readonly property var listeners: [...new Set(Pipewire.linkGroups.values.filter(l => l.source && !l.source.isStream && !l.source.isSink && l.target?.isStream).map(l => l.target))]
        .filter(n => !n.name.startsWith("rice_eq"))

    PwObjectTracker { objects: [root.sink, root.source, ...root.streams, ...root.listeners].filter(o => o) }

    // the next output, say from headphones to speakers
    function cycle() {
        if (sinks.length < 2) { UI.run(["notify-send", "-a", "Sound", "Only one output", title(sink)]); return; }
        const next = sinks[(sinks.findIndex(n => n.id === sink?.id) + 1) % sinks.length];
        Pipewire.preferredDefaultAudioSink = next;
        UI.run(["notify-send", "-a", "Sound", "-i", "audio-speakers", "-h", "string:x-canonical-private-synchronous:output", "Sound output", title(next)]);
    }
    function setVolume(node, v) {
        if (!node?.audio) return;
        node.audio.muted = false;
        node.audio.volume = Math.max(0, Math.min(1, v));
    }
    function toggleMute(node) { if (node?.audio) node.audio.muted = !node.audio.muted; }
    function icon(v, m) { return m || v <= 0 ? "󰝟" : v < 0.34 ? "󰕿" : v < 0.67 ? "󰖀" : "󰕾"; }
    function title(node) {
        return node?.properties?.["application.name"] || node?.description || node?.nickname || node?.name || "Unknown";
    }
}
