pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Monitors as Hyprland reports them, merged with what the person chose.
Singleton {
    id: root
    property var list: []       // left to right: { name, title, modes, mode, scale, rotation }
    property var before: null
    property string beforePrimary: ""
    property int countdown: 0
    readonly property bool asking: countdown > 0

    function refresh() { query.running = true; }

    // Hyprland wants whole pixels after scaling, so only offer scales that fit.
    function scales(mode) {
        const m = (mode || "").match(/^(\d+)x(\d+)/);
        if (!m) return [1];
        const w = Number(m[1]), h = Number(m[2]), out = [];
        for (const n of [90, 96, 100, 108, 120, 128, 132, 144, 150, 160, 168, 180, 192, 200, 210, 216, 240, 300, 360])
            if ((w * 120) % n === 0 && (h * 120) % n === 0 && h * 120 / n >= 600) out.push(n / 120);
        return out;
    }
    // the same picture size on screen, for the hint below the choice
    function looksLike(mode, scale) {
        const m = mode.match(/^(\d+)x(\d+)/);
        return `${Math.round(m[1] / scale)} x ${Math.round(m[2] / scale)}`;
    }
    function plain(l) { return l.map(m => ({ name: m.name, mode: m.mode, scale: m.scale, rotation: m.rotation })); }

    function change(name, key, value) {
        const next = list.map(m => Object.assign({}, m));
        const mon = next.find(m => m.name === name);
        mon[key] = value;
        if (key === "mode" && !scales(value).some(s => Math.abs(s - mon.scale) < 0.001)) mon.scale = 1;
        commit(next, Config.s.primary);
    }
    function swap(index) {
        const next = list.slice();
        next.splice(index + 1, 0, next.splice(index, 1)[0]);
        commit(next, Config.s.primary);
    }
    function setPrimary(name) { commit(list, name); }

    // Apply right away and ask. Without an answer the old setup comes back.
    function commit(next, primary) {
        if (!asking) { before = plain(list); beforePrimary = Config.s.primary; }
        list = next;
        Config.set("primary", primary || UI.primaryScreen.name);
        Config.set("monitors", plain(next));
        countdown = 15;
    }
    function keep() { countdown = 0; before = null; refresh(); }
    function revert() {
        countdown = 0;
        Config.set("primary", beforePrimary);
        Config.set("monitors", before);
        before = null;
        later.restart();
    }
    Timer { id: later; interval: 1500; onTriggered: root.refresh() }
    Timer { interval: 1000; repeat: true; running: root.asking; onTriggered: { root.countdown--; if (root.countdown <= 0) root.revert(); } }

    Process {
        id: query
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let found;
                try { found = JSON.parse(text); } catch (e) { console.warn("monitors:", e); return; }
                const saved = Config.s.monitors ?? [];
                const merged = found.filter(m => !m.disabled).map(m => {
                    const own = saved.find(s => s.name === m.name);
                    // 239.97 Hz becomes 240, sorted by size and speed
                    const modes = [...new Set(m.availableModes.map(x => { const p = x.match(/^(\d+x\d+)@([\d.]+)/); return p[1] + "@" + Math.round(p[2]); }))]
                        .sort((a, b) => { const A = a.split(/[x@]/).map(Number), B = b.split(/[x@]/).map(Number); return B[0] * B[1] - A[0] * A[1] || B[2] - A[2]; });
                    return { name: m.name, title: m.description, modes, x: m.x,
                        mode: own?.mode ?? `${m.width}x${m.height}@${Math.round(m.refreshRate)}`,
                        scale: own?.scale ?? m.scale, rotation: own?.rotation ?? m.transform };
                });
                const order = m => { const i = saved.findIndex(s => s.name === m.name); return i < 0 ? 1000 + m.x : i; };
                root.list = merged.sort((a, b) => order(a) - order(b));
            }
        }
    }
}
