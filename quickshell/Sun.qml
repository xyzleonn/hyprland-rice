pragma Singleton
import Quickshell
import QtQuick

// Sunrise and sunset out of the weather, for the night light and the dark mode.
Singleton {
    id: root
    property real now: Date.now()
    // "2026-12-24T08:36", of today, or of the last day that is known: it hardly moves
    readonly property var today: {
        const d = Weather.data?.daily;
        if (!d?.sunrise?.[0] || !d.sunset?.[0]) return null;
        const i = Math.max(0, d.time.indexOf(Qt.formatDate(new Date(now), "yyyy-MM-dd")));
        return { rise: d.sunrise[i].slice(11, 16), set: d.sunset[i].slice(11, 16) };
    }
    readonly property bool known: today !== null
    readonly property bool up: { const t = Qt.formatTime(new Date(now), "HH:mm"); return known && t >= today.rise && t < today.set; }
    readonly property string times: known ? ` Today ${today.set} and ${today.rise}.` : ""

    // Only when it rises or sets, so switching by hand counts until then. Not in the middle of a game.
    readonly property string dark: !Config.s.darkAuto || !known || Game.running ? "" : up ? "no" : "yes"
    property string done: ""
    onDarkChanged: turn()
    Component.onCompleted: turn()
    function turn() {
        if (!Config.s.darkAuto) done = "";
        if (dark === "" || dark === done) return;
        done = dark;
        Config.setAll({ dark: dark === "yes" });
    }
    Timer { interval: 30000; repeat: true; running: Config.s.darkAuto || Night.mode === "sun" || Config.s.wallAuto === "sun"; triggeredOnStart: true; onTriggered: root.now = Date.now() }
}
