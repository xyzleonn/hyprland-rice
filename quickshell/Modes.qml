pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Work modes: a list of apps and their workspaces, { name, apps: [{ id, class, workspace }] } in the settings.
// A typed command has { id: "", name, cmd } instead of an id.
Singleton {
    id: root
    // arrays out of the file are not real arrays, hence the copies
    readonly property var list: Array.from(Config.s.modes).filter(m => typeof m?.name === "string" && m.apps !== undefined).map(m => ({ name: m.name, apps: Array.from(m.apps) }))

    function entry(app) { return Apps.all.find(a => a.id === app.id) ?? null; }
    function title(app) { return entry(app)?.name ?? (app.name || app.id); }
    function command(app) {
        const e = entry(app);
        if (!e) return app.cmd ? ["sh", "-c", app.cmd] : null;
        return e.runInTerminal ? [...(Config.s.terminal || "foot").split(/\s+/), "-e", ...e.command] : [...e.command];
    }
    // an app picked in the settings, or a command typed there
    function add(mode, cmd, name) {
        if (!cmd) return;
        const e = Apps.all.find(a => a.name === name), last = mode.apps[mode.apps.length - 1];
        const app = e ? { id: e.id, class: e.startupClass || e.id } : { id: "", class: name, name, cmd };
        change(mode.name, [...mode.apps, Object.assign(app, { workspace: last?.workspace ?? 1 })]);
    }
    function create(name) {
        if (name.trim() && !list.some(m => m.name === name.trim())) save({ name: name.trim(), apps: [] });
    }
    function start(mode) {
        const wanted = mode.apps.map(a => ({ class: a.class || a.id, workspace: a.workspace, command: command(a) })).filter(a => a.command);
        if (!wanted.length) return;
        starter.data = JSON.stringify(wanted);
        starter.running = true;
    }
    // what is open right now, under this name
    function capture(name) {
        if (!name.trim() || capturer.running) return;
        capturer.name = name.trim();
        capturer.running = true;
    }
    function save(mode) { Config.set("modes", [...list.filter(m => m.name !== mode.name), mode]); }
    function remove(name) { Config.set("modes", list.filter(m => m.name !== name)); }
    function change(name, apps) { Config.set("modes", list.map(m => m.name === name ? { name, apps } : m)); }

    Process {
        id: starter
        property string data
        stdinEnabled: true
        command: [Config.scripts + "modes", "start"]
        onStarted: { write(data); stdinEnabled = false; }
        onExited: stdinEnabled = true
    }
    Process {
        id: capturer
        property string name
        command: [Config.scripts + "modes", "open"]
        stdout: StdioCollector {
            onStreamFinished: {
                let windows;
                try { windows = JSON.parse(text); } catch (e) { return; }
                const apps = windows.map(w => ({ w, a: DesktopEntries.heuristicLookup(w.class) })).filter(x => x.a)
                    .map(x => ({ id: x.a.id, class: x.w.class, workspace: x.w.workspace }))
                    .sort((a, b) => a.workspace - b.workspace);
                if (apps.length) root.save({ name: capturer.name, apps });
                else UI.run(["notify-send", "-a", "Modes", "Nothing to save", "No window of a known app is open."]);
            }
        }
    }
}
