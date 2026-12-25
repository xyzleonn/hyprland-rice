pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick

// The apps with a place of their own: in the dock (AppDock.qml) or the hotbar of the pixel theme, and the first eight
// under Super + Alt + 1 to 8 with every theme.
Singleton {
    id: root
    readonly property int most: 8   // slots of the hotbar, and keys
    readonly property int limit: 16 // pinned apps
    // these themes bring their own, a taskbar or a hotbar
    readonly property bool own: Theme.xp || Theme.pixel
    readonly property int ownRoom: Theme.xp ? 40 : Theme.pixel ? 88 : 0
    // On or off, remembered for every theme. As long as nothing is chosen, a theme shows its own one, and otherwise it is
    // like without a theme.
    readonly property string theme: Config.s.theme
    readonly property bool on: (theme ? Config.s.dockThemes?.[theme] : undefined) ?? (own || Config.s.dockShow)
    readonly property bool shown: on && !own // AppDock.qml
    readonly property bool taskbar: on && Theme.xp
    readonly property bool hotbar: on && Theme.pixel
    function turn(v) { Config.setAll(theme ? { dockThemes: Object.assign({}, Config.s.dockThemes, { [theme]: v }) } : { dockShow: v }); }
    readonly property string side: ["left", "right"].includes(Config.s.dockSide) ? Config.s.dockSide : "bottom"
    readonly property int size: Math.max(20, Math.min(96, Config.s.dockSize))
    readonly property int pad: 8
    readonly property int edge: Config.s.dockShape === "floating" ? Math.max(0, Config.s.dockEdge) : 0
    // it stands above a bar that hides at the same edge
    readonly property bool overBar: shown && side === "bottom" && Theme.barBottom && Config.s.barHide !== "never"
    // what it takes from the screen
    readonly property int room: size + 2 * pad + edge + (overBar ? Config.s.barHeight + UI.barEdge : 0)
    function sideRoom(which) { return 24 + (shown && side === which && Config.s.dockHide === "never" ? room : 0); }
    // ids of desktop files. As long as nothing is chosen: the default apps and what most people have.
    readonly property var chosen: Array.from(Config.s.dockApps ?? []).filter(i => typeof i === "string")
    readonly property var usual: {
        const has = ids => Apps.all.find(a => ids.includes(a.id));
        const list = [Apps.of(Config.s.browser), Apps.of(Config.s.files), Apps.of(Config.s.terminal), has(["spotify", "spotify-launcher", "com.spotify.Client"]),
            has(["vesktop", "discord", "dev.vencord.Vesktop"]), has(["steam"]), has(["rice-notes"]), has(["rice-calendar"])];
        return [...new Set(list.filter(a => a).map(a => a.id))];
    }
    readonly property var pins: (chosen.length ? chosen : usual).slice(0, limit)
    readonly property var apps: pins.map(id => Apps.all.find(a => a.id === id)).filter(a => a)

    function appOf(window) {
        const id = window.wayland?.appId ?? window.lastIpcObject?.class ?? "";
        return id && Apps.all.length ? DesktopEntries.heuristicLookup(id === "rice-shell" ? "rice-" + (window.title ?? "").toLowerCase() : id) : null;
    }
    // what is open and has no place
    readonly property var others: [...new Set(Hyprland.toplevels.values.map(appOf).filter(a => a && !a.noDisplay && !apps.includes(a)))]
    // for the hotbar: the pinned ones, then what else is open, then empty places
    function slots(room) {
        const list = [...apps, ...others].slice(0, Math.max(most, room));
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
    function pinned(app) { return apps.includes(app); }
    function pin(app) { if (app && !pinned(app) && apps.length < limit) set([...apps.map(a => a.id), app.id]); }
    // an empty list would bring the usual ones back
    function unpin(app) { if (apps.length > 1) set(apps.filter(a => a !== app).map(a => a.id)); }
    // the app of the open menu, see panels/DockMenu.qml
    property var menuApp: null
}
