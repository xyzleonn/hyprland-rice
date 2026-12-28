pragma Singleton
import Quickshell
import QtQuick

// Night light through hyprsunset: off, on, by schedule or by the sun.
Singleton {
    id: root
    readonly property string mode: Config.s.night
    property bool active: false
    readonly property bool timed: mode === "schedule" || mode === "sun"

    function minutes(t) { const p = t.split(":"); return Number(p[0]) * 60 + Number(p[1]); }
    function wanted() {
        if (mode === "sun" && Sun.known) return !Sun.up;
        if (!timed) return mode === "on";
        // without a place or the weather the sun follows the schedule
        const now = new Date(), m = now.getHours() * 60 + now.getMinutes();
        const a = minutes(Config.s.nightFrom), b = minutes(Config.s.nightTo);
        return a <= b ? m >= a && m < b : m >= a || m < b;
    }
    function apply() {
        active = wanted();
        // the new shell has its own night light switch, two of them would undo each other
        if (Quickshell.env("RICE_BLOOD_BAR") === "1") return;
        UI.run(active ? ["hyprctl", "hyprsunset", "temperature", String(Config.s.nightTemp)]
                      : ["hyprctl", "hyprsunset", "identity"]);
    }
    // quick toggle in the dashboard
    function toggle() { Config.set("night", active ? "off" : "on"); }

    onModeChanged: soon.restart()
    Connections {
        target: Config.s
        function onNightTempChanged() { soon.restart(); }
        function onNightFromChanged() { soon.restart(); }
        function onNightToChanged() { soon.restart(); }
    }
    Timer { id: soon; interval: 120; onTriggered: root.apply() }
    // hyprsunset needs a moment after login
    Timer { interval: 2500; running: true; onTriggered: root.apply() }
    Timer {
        interval: 30000; repeat: true; running: root.timed
        onTriggered: if (root.wanted() !== root.active) root.apply()
    }
}
