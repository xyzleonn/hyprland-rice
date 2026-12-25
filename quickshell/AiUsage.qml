pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Plan limits and tokens of Claude, Codex and Antigravity. Claude Code and the Antigravity
// CLI hand their limits to scripts/ai-usage with every answer, Codex writes them to its logs.
// So they are as fresh as the last answer. Tokens are only counted while a panel is open.
Singleton {
    id: root
    // how many open panels show the tokens
    property int viewers: 0
    readonly property bool active: viewers > 0
    property var limits: ({})
    property var days: []
    property var models: []
    property real now: Date.now() / 1000

    readonly property var fiveHour: current(limits.claude?.five_hour)
    readonly property var week: current(limits.claude?.seven_day)
    // the other tools, once they have reported and as long as they are in use:
    // [{ name, updated, windows: [{ title, used, resets_at }] }]
    readonly property var others: [["codex", "Codex"], ["antigravity", "Antigravity"]].map(([key, name]) => {
        const windows = Object.values(limits[key] ?? {});
        return { name, windows, updated: newest(windows) };
    }).filter(t => t.updated > now - 8 * 86400)
    // the fuller of Claude's two, -1 while nothing is known
    readonly property real used: Math.max(fiveHour?.used ?? -1, week?.used ?? -1)
    readonly property real updated: newest(Object.values(limits.claude ?? {}))

    function newest(windows) { return Math.max(0, ...windows.map(w => w.updated)); }
    // a window that has been reset says nothing anymore
    function current(w) { return w && w.resets_at > now ? w : null; }
    function percent(used) { return used < 0 ? "–" : Math.round(used) + "%"; }
    function color(used, normal) { return used >= 90 ? Theme.error : used >= 75 ? Theme.tertiary : normal; }
    function count(n) { return n >= 1e6 ? (n / 1e6).toFixed(1) + "M" : n >= 1e3 ? Math.round(n / 1e3) + "k" : String(n); }
    function span(seconds) {
        const m = Math.max(1, Math.round(seconds / 60));
        return m >= 60 ? `${Math.floor(m / 60)} h ${m % 60} min` : `${m} min`;
    }
    function resets(w) {
        if (!w) return "No current data";
        const left = w.resets_at - now;
        return left < 86400 ? "Resets in " + span(left)
            : "Resets " + moment(w.resets_at);
    }
    function moment(t) {
        const day = t - now < 43200 ? "" : "ddd ";
        return Qt.locale("en_GB").toString(new Date(t * 1000), day + (Config.s.clock24 ? "HH:mm" : "h:mm AP"));
    }
    // Only if it is full before it resets. For short limits the pace is old news after half an hour.
    function forecast(w) {
        return w?.full_at > now && w.full_at < w.resets_at && (w.span > 86400 || now - w.updated < 1800) ? "Full by " + moment(w.full_at) : "";
    }
    function age(updated) {
        const s = now - updated;
        return !updated ? "" : s < 60 ? "Just now" : s < 86400 ? span(s) + " ago" : Math.floor(s / 86400) + " d ago";
    }

    // Asks Claude Code itself, for everyone who does not use it in the terminal
    readonly property bool asking: asker.running
    property string problem: ""
    property real askedAt: 0
    function refresh() { askedAt = Date.now(); if (!asker.running) asker.running = true; codex.running = true; if (active) tokens.running = true; }
    // a panel opened: only when the numbers are old, and not over and over
    onActiveChanged: if (active && Date.now() / 1000 - updated > 600 && Date.now() - askedAt > 300000) refresh()
    Process {
        id: asker
        command: [Config.scripts + "ai-usage", "refresh"]
        stdout: StdioCollector { onStreamFinished: { try { root.problem = JSON.parse(text).problem; } catch (e) { root.problem = "scripts/ai-usage does not answer."; } } }
    }

    FileView {
        path: Config.stateDir + "/ai-limits.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            root.now = Date.now() / 1000;
            try { root.limits = JSON.parse(text()); } catch (e) {}
        }
    }
    Timer {
        interval: 30000; repeat: true; running: true
        onTriggered: root.now = Date.now() / 1000
    }
    Timer {
        interval: 60000; repeat: true; running: root.active; triggeredOnStart: true
        onTriggered: { root.now = Date.now() / 1000; tokens.running = true; codex.running = true; }
    }
    // Codex does not report by itself, and nobody else notices when a full limit is free again.
    Timer {
        interval: 120000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: codex.running = true
    }
    Process { id: codex; command: [Config.scripts + "ai-usage", "poll"] }
    Process {
        id: tokens
        command: [Config.scripts + "ai-usage", "tokens"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const v = JSON.parse(text);
                    root.days = v.days;
                    root.models = v.models;
                } catch (e) {}
            }
        }
    }
}
