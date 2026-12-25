pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Starting apps, and which ones were started last (for the start menu of the kawaii XP theme).
Singleton {
    id: root
    readonly property var all: DesktopEntries.applications.values.filter(a => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name))
    // ids, newest first
    readonly property var recent: Array.from(data.recent ?? []).filter(i => typeof i === "string")

    function launch(app) {
        if (!app) return;
        UI.close();
        remember(app);
        if (app.runInTerminal) Quickshell.execDetached({ command: ["foot", ...app.command], workingDirectory: app.workingDirectory });
        else app.execute();
    }
    function remember(app) {
        data.recent = [app.id, ...recent.filter(i => i !== app.id)].slice(0, 12);
        file.writeAdapter();
    }
    // What was taken for which search in the launcher, the newest first: { q, key }
    readonly property var picks: Array.from(data.picks ?? []).filter(p => typeof p?.q === "string" && typeof p?.key === "string")
    function took(q, key) {
        if (!q || q.length > 40) return;
        data.picks = [{ q, key }, ...picks.filter(p => p.q !== q)].slice(0, 100);
        file.writeAdapter();
    }
    // begun: "fire" also counts for "fi"
    function usual(q, begun) { return (picks.find(p => p.q === q) ?? (begun && q.length > 1 ? picks.find(p => p.q.startsWith(q)) : null))?.key ?? ""; }

    // How well a name fits, for everything in the launcher: 0 is the best match, 9 is none.
    // `words` are not shown, but searched too.
    function rate(name, words, q) {
        name = name.toLowerCase();
        const parts = name.split(/[\s_.-]+/);
        if (name === q) return 0;
        if (name.startsWith(q)) return 1;
        if (parts.some(w => w.startsWith(q))) return 2;
        if (q.length > 1 && parts.map(w => w[0] ?? "").join("").startsWith(q)) return 3; // vsc
        if (name.includes(q)) return 4;
        const all = `${name} ${words}`.toLowerCase();
        return q.split(/\s+/).every(w => all.includes(w)) ? 5 : 9;
    }
    function score(app, q) { return rate(app.name, `${app.genericName} ${app.keywords.join(" ")}`, q); }
    function search(query) {
        const q = query.trim().toLowerCase();
        if (!q) return all;
        // among equals the one started last
        const order = new Map(recent.map((id, i) => [id, i]));
        return all.map(app => ({ app, score: score(app, q), last: order.get(app.id) ?? 99 })).filter(r => r.score < 9)
            .sort((a, b) => a.score - b.score || a.last - b.last || a.app.name.localeCompare(b.app.name)).map(r => r.app);
    }
    // the app behind a command from the settings, such as "firefox"
    function of(command) {
        const name = (command ?? "").trim().split(/\s+/)[0].split("/").pop();
        // reading `all` first asks again once the list is there
        return all.length && name ? all.find(a => a.id === name) ?? all.find(a => a.command[0]?.split("/").pop() === name) ?? DesktopEntries.heuristicLookup(name) : null;
    }
    // the window class of an app by its name, "" for a command
    function classOf(name) { const a = all.find(a => a.name === name); return a ? a.startupClass || a.id : ""; }
    function icon(entry) { return Quickshell.iconPath(entry?.icon ?? "", "application-x-executable"); }
    function windowIcon(appId, title) {
        const id = appId ?? "";
        // windows of the shell itself share one id
        const entry = !all.length || !id ? null : DesktopEntries.heuristicLookup(id === "rice-shell" ? "rice-" + (title ?? "").toLowerCase() : id);
        return entry ? icon(entry) : Quickshell.iconPath(id === "rice-shell" ? "preferences-system" : id.replace(/^steam_app_/, "steam_icon_"), "application-x-executable");
    }

    FileView {
        id: file
        path: Config.stateDir + "/apps.json"
        blockLoading: true
        printErrors: false
        JsonAdapter { id: data; property var recent: []; property var picks: [] }
    }
}
