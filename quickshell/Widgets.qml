pragma Singleton
import Quickshell
import QtQuick

// Which widgets lie on which desktop. Drawn by Desktop.qml, the parts are in widgets/.
Singleton {
    id: root
    // name of the monitor that is being changed
    property string editing: ""

    // at: where a new one goes, from 0 to 1
    readonly property var kinds: ({
        clock: { name: "Clock", icon: "󰥔", at: [0, 0] },
        weather: { name: "Weather", icon: "󰖕", at: [0, 0.2] },
        events: { name: "Events", icon: "󰃭", at: [0, 0.5] },
        stats: { name: "System", icon: "󰍛", at: [1, 0] },
        note: { name: "Note", icon: "󰎞", at: [1, 0.3] },
        todo: { name: "To-do", icon: "󰝖", at: [1, 0.65] },
        music: { name: "Music", icon: "󰝚", at: [1, 1] }
    })
    readonly property var all: raw().filter(w => w && typeof w.id === "string" && kinds[w.kind])

    function ids(screen) { return all.filter(w => w.screen === screen).map(w => w.id); }
    // some themes have a big clock, but not next to an own one
    function bigClock(screen) { return Theme.style !== "" && !all.some(w => w.screen === screen && w.kind === "clock"); }
    function get(id) { return all.find(w => w.id === id) ?? null; }
    function part(v) { return typeof v === "number" && isFinite(v) ? Math.max(0, Math.min(1, v)) : 0; }
    // The raw list is changed, so entries this version does not know stay in the file.
    // Read from the file it is a list of Qt, for which Array.isArray says no.
    function raw() { const w = Config.s.widgets; return w && typeof w === "object" && w.length > 0 ? Array.from(w) : []; }

    function add(kind, screen) {
        // a second one of a kind must not lie exactly on the first
        const same = all.filter(w => w.kind === kind && w.screen === screen).length;
        const at = kinds[kind].at, dir = at[0] > 0.5 ? -1 : 1;
        const id = kind + "-" + Date.now().toString(36);
        Config.set("widgets", [...raw(), { id: id, kind: kind, screen: screen, x: part(at[0] + dir * same * 0.05), y: part(at[1] + (at[1] > 0.5 ? -1 : 1) * same * 0.05) }]);
    }
    function change(id, values) { Config.set("widgets", raw().map(w => w?.id === id ? Object.assign({}, w, values) : w)); }
    function remove(id) { Config.set("widgets", raw().filter(w => w?.id !== id)); }
}
