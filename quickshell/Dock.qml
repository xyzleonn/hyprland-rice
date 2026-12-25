pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick

// The apps with a place of their own: in the hotbar of the pixel theme, and under Super + Alt + 1 to 8 with every theme.
Singleton {
    id: root
    readonly property int most: 8
    // ids of desktop files. As long as nothing is chosen: the default apps and what most people have.
    readonly property var chosen: Array.from(Config.s.dockApps ?? []).filter(i => typeof i === "string")
    readonly property var usual: {
        const has = ids => Apps.all.find(a => ids.includes(a.id));
        const list = [Apps.of(Config.s.browser), Apps.of(Config.s.files), Apps.of(Config.s.terminal), has(["spotify", "spotify-launcher", "com.spotify.Client"]),
            has(["vesktop", "discord", "dev.vencord.Vesktop"]), has(["steam"]), has(["rice-notes"]), has(["rice-calendar"])];
        return [...new Set(list.filter(a => a).map(a => a.id))];
    }
    readonly property var pins: (chosen.length ? chosen : usual).slice(0, most)
    readonly property var apps: pins.map(id => Apps.all.find(a => a.id === id)).filter(a => a)

    function appOf(window) {
        const id = window.wayland?.appId ?? window.lastIpcObject?.class ?? "";
        return id && Apps.all.length ? DesktopEntries.heuristicLookup(id === "rice-shell" ? "rice-" + (window.title ?? "").toLowerCase() : id) : null;
    }
    // what is shown on a monitor: the pinned ones, then what else is open, then empty places
    function slots(room) {
        const open = [...new Set(Hyprland.toplevels.values.map(appOf).filter(a => a && !a.noDisplay && !apps.includes(a)))];
        const list = [...apps, ...open].slice(0, Math.max(most, room));
        while (list.length < most) list.push(null);
        return list;
    }
    function windows(app) { return app ? Hyprland.toplevels.values.filter(w => appOf(w)?.id === app.id) : []; }
    // goes to its window, on to the next one if it is there already, or starts it
    function show(app) {
        const list = windows(app), at = list.indexOf(Hyprland.activeToplevel);
        if (!list.length) Apps.launch(app);
        else list[(at + 1) % list.length].wayland?.activate();
    }
    function use(i) { if (apps[i]) show(apps[i]); }
    function set(ids) { Config.set("dockApps", ids); }
}
