pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick

// Every monitor has its own workspaces 1 to 10, the numbers are explained in hypr/spaces.lua.
Singleton {
    id: root
    readonly property int most: 10
    // the main monitor first, then as in the settings, then what else is connected
    readonly property var monitors: {
        const known = [...Array.from(Config.s.monitors ?? []).map(m => m.name), ...Hyprland.monitors.values.slice().sort((a, b) => a.id - b.id).map(m => m.name)];
        return [...new Set([...known.filter(n => n === Config.s.primary), ...known])];
    }
    function id(slot, n) { return slot === 0 ? (n <= 5 ? n : n + 5) : slot === 1 ? (n <= 5 ? n + 5 : n + 10) : slot * 10 + n; }
    // { slot, n } of a workspace, 0 stands for none
    function place(ws) {
        if (!(ws > 0)) return { slot: -1, n: 1 };
        if (ws > 20) return { slot: Math.floor((ws - 1) / 10), n: (ws - 1) % 10 + 1 };
        const n = (ws - 1) % 10 + 1, late = ws > 10 ? 5 : 0;
        return n <= 5 ? { slot: 0, n: n + late } : { slot: 1, n: n - 5 + late };
    }
    function monitorTitle(slot) { return slot === 0 ? "Main" : monitors[slot] ?? `Monitor ${slot + 1}`; }
    function title(ws) {
        const p = place(ws);
        return p.slot < 0 ? "Any workspace" : monitors.length > 1 || p.slot > 0 ? `${monitorTitle(p.slot)}, workspace ${p.n}` : `Workspace ${p.n}`;
    }

    // for the bar: { id, n, ws }, the first few also without windows if the settings say so (ws is null then)
    // tiled windows hide the desktop, floating ones leave some of it open. Background.qml asks for what is new.
    function covered(monitor) {
        const windows = Hyprland.monitors.values.find(m => m.name === monitor)?.activeWorkspace?.toplevels.values ?? [];
        return windows.some(w => w.lastIpcObject?.floating !== true);
    }
    function shown(monitor, least) {
        const slot = Math.max(0, monitors.indexOf(monitor)), there = Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor?.name === monitor);
        const always = Array.from({ length: Math.min(most, Math.max(least ?? 0, Config.s.workspaceAlways)) }, (_, i) => id(slot, i + 1));
        // one that is on another monitor right now is not shown twice
        const missing = always.filter(i => !Hyprland.workspaces.values.some(w => w.id === i));
        return [...there.map(w => ({ id: w.id, n: place(w.id).n, ws: w })), ...missing.map(i => ({ id: i, n: place(i).n, ws: null }))].sort((a, b) => a.id - b.id);
    }
    // the first one that does not exist yet, 0 if all ten do
    function free(monitor) {
        const slot = Math.max(0, monitors.indexOf(monitor)), there = Hyprland.workspaces.values.map(w => w.id);
        for (let n = 1; n <= most; n++) if (!there.includes(id(slot, n))) return id(slot, n);
        return 0;
    }
    function go(ws, monitor) {
        if (!(ws > 0)) return;
        if (monitor) Hyprland.dispatch(`hl.dsp.focus({ monitor = ${lua(monitor)} })`);
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${ws}, on_current_monitor = true })`);
    }
    // Hyprland gives no window the focus while a panel has the keyboard
    function later(what) { wait.what = what; wait.restart(); }
    Timer { id: wait; property var what: null; interval: 40; onTriggered: { const f = what; what = null; if (f) f(); } }
    function send(address, ws) { Hyprland.dispatch(`hl.dsp.window.move({ workspace = ${ws}, window = "address:0x${address.replace(/^0x/, "")}", follow = false })`); }
    // to the next or previous one that exists
    function step(monitor, by) {
        const list = Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor?.name === monitor).sort((a, b) => a.id - b.id);
        const at = list.findIndex(w => w.active), next = list[at + by];
        if (at >= 0 && next) go(next.id, monitor);
    }
    function lua(text) { return '"' + text.replace(/["\\]/g, "\\$&") + '"'; }
}
