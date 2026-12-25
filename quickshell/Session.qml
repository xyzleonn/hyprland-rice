pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

// Remembers which apps are open where, and opens them again after the next login.
// Only the apps: what was open inside of them is up to them. Games, and what autostart opens anyway, are left out.
Singleton {
    id: root
    readonly property string me: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? ""
    // as they were at the last login
    readonly property var last: Array.from(data.last ?? [])
    property bool ready: false
    property bool frozen: false

    // the list of apps needs a moment
    Timer { interval: 1500; repeat: true; running: !root.ready; onTriggered: if (Apps.all.length) root.begin() }
    function begin() {
        if (me && data.instance !== me) {
            const crashed = data.trying;
            data.instance = me;
            data.last = data.apps;
            // stays set if the desktop does not live for a minute with these apps
            data.trying = !crashed && Config.s.restoreSession && data.last.length > 0;
            file.writeAdapter();
            if (data.trying) { open(); fine.start(); }
            else if (crashed && Config.s.restoreSession) UI.run(["notify-send", "-a", "Session", "The last session stays closed", "The desktop ended right after opening it. The launcher can still do it: Open the last session."]);
        } else if (data.trying) fine.start();
        ready = true;
    }
    Timer { id: fine; interval: 60000; onTriggered: { data.trying = false; file.writeAdapter(); } }

    function open() {
        const wanted = last.map(a => ({ command: Modes.command(a), class: a.class, name: Modes.title(a), dir: a.dir ?? "", workspace: a.workspace, hidden: a.hidden === true, place: a.place ?? "" })).filter(a => a.command);
        if (!wanted.length || opener.running) return;
        opener.wanted = JSON.stringify(wanted);
        opener.running = true;
    }

    // ---- remembering ----
    Connections { target: Hyprland; function onRawEvent(e) { if (/^(openwindow|closewindow|movewindow|changefloatingmode)$/.test(e.name)) root.note(); } }
    // some time after the change, but not later and later while more happens
    function note() { if (ready && !frozen && !soon.running) soon.start(); }
    onReadyChanged: note()
    Timer { id: soon; interval: 15000; onTriggered: looker.running = true }
    // Logging off closes one window after the other, that is not how it should look next time.
    function freeze() {
        if (data.trying) { data.trying = false; file.writeAdapter(); } // no crash
        if (ready && !frozen) { soon.stop(); looker.running = true; }
        frozen = true;
        thaw.restart();
    }
    Timer { id: thaw; interval: 120000; onTriggered: { root.frozen = false; root.note(); } } // it was called off

    function keep(windows) {
        const terminal = Apps.of(Config.s.terminal), seen = [], apps = [];
        // the window used last stands for its app, only terminals come back one by one
        for (const w of windows.slice().sort((a, b) => a.used - b.used)) {
            if (w.class === "rice-shell" || Game.isGame(w.class)) continue;
            const e = DesktopEntries.heuristicLookup(w.class);
            if (!e || e !== terminal && seen.includes(e.id)) continue;
            seen.push(e.id);
            apps.push({ id: e.id, class: w.class, workspace: w.workspace, hidden: w.hidden, place: w.floating ? "float" : "", dir: e === terminal ? w.dir : "", at: w.at });
        }
        data.apps = apps.sort((a, b) => a.at - b.at).slice(0, 30);
        file.writeAdapter();
    }

    Process {
        id: looker
        command: [Config.scripts + "modes", "session"]
        stdout: StdioCollector { onStreamFinished: { let w; try { w = JSON.parse(text); } catch (e) { return; } root.keep(w); } }
    }
    Process {
        id: opener
        property string wanted // not data, that is the file below
        stdinEnabled: true
        command: [Config.scripts + "modes", "restore"]
        onStarted: { write(wanted); stdinEnabled = false; }
        onExited: stdinEnabled = true
    }
    FileView {
        id: file
        path: Config.stateDir + "/session.json"
        blockLoading: true
        printErrors: false
        JsonAdapter {
            id: data
            property string instance: ""
            property bool trying: false
            property var apps: [] // { id, class, workspace, hidden, place, dir }
            property var last: []
        }
    }
}
