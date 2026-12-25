pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Frame generation with lsfg-vk. scripts/framegen reads and changes its config,
// this file only holds what the script reports.
Singleton {
    id: root
    // [{ name, on, multiplier, flow, performance, programs }]
    property var profiles: []
    // { name, profile } of the running game, or null
    property var game: null
    // FPS in the game, null without MangoHud
    property var overlay: null
    property string readError: ""
    property string changeError: ""
    readonly property string error: changeError || readError
    // the profile that works on the running game
    readonly property var current: profiles.find(p => p.name === game?.profile) ?? null
    readonly property string label: current ? current.multiplier + "x" : "off"

    function set(profile, key, value) { change(["set", profile, key, String(value)]); }
    function assign(profile) { if (game) change(["assign", profile, game.name]); }
    function setOverlay(on) { change(["overlay", String(on)]); }

    // changes run one after the other, of the same setting only the last one waiting
    property var queue: []
    readonly property bool busy: changing.running || queue.length > 0
    // new values are in, or the old ones stay after a refused change
    signal settled()
    function change(args) {
        forget();
        const what = a => a.slice(0, -1).join("\n");
        queue = [...queue.filter(a => a[0] !== "set" || what(a) !== what(args)), args];
        next();
    }
    function forget() { if (!busy) changeError = ""; }
    function next() {
        if (changing.running || !queue.length) return;
        changing.command = [Config.scripts + "framegen", ...queue[0]];
        queue = queue.slice(1);
        changing.running = true;
    }
    Process {
        id: changing
        stderr: StdioCollector { id: problem }
        onExited: code => {
            if (code !== 0) root.changeError = problem.text.trim() || "The change did not work.";
            own.restart();
            // later, as it still counts as running here
            Qt.callLater(root.queue.length ? root.next : root.refresh);
        }
    }

    // our own write also reaches the file watcher below
    Timer { id: own; interval: 1000 }

    property bool again: false
    function refresh() {
        if (busy) return; // follows after the last change
        if (reading.running) { again = true; return; }
        reading.command = [Config.scripts + "framegen", "status", ...Game.classes];
        reading.running = true;
    }
    Process {
        id: reading
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.busy || root.again) return; // out of date already
                let s;
                try { s = JSON.parse(text); } catch (e) { root.readError = "scripts/framegen does not answer."; return; }
                root.profiles = s.profiles;
                root.game = s.game;
                root.overlay = s.overlay;
                root.readError = s.error ?? "";
                root.settled();
            }
        }
        onExited: if (root.again) { root.again = false; Qt.callLater(root.refresh); }
    }
    readonly property string games: Game.classes.join("\n")
    onGamesChanged: refresh()
    Component.onCompleted: refresh()
    // lsfg-vk-ui writes the same file
    FileView {
        path: Config.configDir + "/lsfg-vk/conf.toml"
        watchChanges: true
        printErrors: false
        onFileChanged: { reload(); if (!own.running) root.forget(); root.refresh(); }
    }
}
