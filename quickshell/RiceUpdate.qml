pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Newer versions of the rice on GitHub, see scripts/rice-update.
Singleton {
    id: root
    property var state: null // { available, commits, upstream, blocked, current, problem, undo, undoBlocked }
    property var last: null // { ok, text, time } of the last update or undo
    property bool working: false
    readonly property bool checking: query.running
    readonly property int count: state?.commits.length ?? 0

    function check(daily) {
        if (query.running) return;
        query.command = [Config.scripts + "rice-update", "check", ...(daily ? ["--daily"] : [])];
        query.running = true;
    }
    // detached: it restarts the shell, and reports with a notification
    function apply() { if (!state?.upstream) return; start(["apply", state.upstream]); }
    function undo() { start(["undo"]); }
    function start(args) {
        if (working) return;
        working = true;
        giveUp.restart();
        UI.run([Config.scripts + "rice-update", ...args]);
    }
    Timer { id: giveUp; interval: 60000; onTriggered: { root.working = false; root.check(true); } }
    // the script only asks GitHub if the last time is a day ago
    Timer { interval: 3600000; repeat: true; running: Config.s.riceCheck; onTriggered: root.check(true) }
    Timer { interval: 60000; running: Config.s.riceCheck; onTriggered: root.check(true) }
    Process {
        id: query
        stdout: StdioCollector { onStreamFinished: { try { root.state = JSON.parse(text); } catch (e) { root.state = { available: false, commits: [], problem: "Could not read update check output." }; } } }
    }
    // a file that did not exist yet is not always noticed
    Timer { interval: 2000; repeat: true; running: root.working; onTriggered: result.reload() }
    FileView {
        id: result
        path: Config.stateDir + "/update.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            let r;
            try { r = JSON.parse(text()); } catch (e) { return; }
            const fresh = r.at !== root.last?.at;
            root.last = r;
            if (fresh && root.working) { root.working = false; root.check(true); }
        }
    }
}
