pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Ten bands for the current output. scripts/equalizer holds the filter while it is on,
// so off means the sound does not pass it at all. Every output keeps its own gains.
Singleton {
    id: root
    readonly property var bands: [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
    readonly property var builtin: ({
        Flat: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        Bass: [6, 5, 4, 2, 0, 0, 0, 0, 0, 0],
        Vocal: [-3, -2, -1, 0, 2, 3, 3, 2, 0, -1],
        Treble: [0, 0, 0, 0, 0, 0, 1, 3, 5, 6],
        Gaming: [-2, -1, 0, -1, 0, 1, 3, 4, 3, 1]
    })
    // Known listening curves, in a list of their own below the bands. The shapes are rounded to these ten
    // bands and meant for neutral headphones or speakers, they are not measured for one model.
    readonly property var audiophile: [
        { name: "Harman style", text: "Deep bass shelf, rest neutral", gains: [6, 5.5, 3, 0.5, 0, 0, 0, 0, 0, 0] },
        { name: "Room tilt", text: "1 dB less per octave", gains: [4.5, 3.5, 2.5, 1.5, 0.5, -0.5, -1.5, -2.5, -3.5, -4.5] },
        { name: "BBC dip", text: "Relaxed presence, less harsh", gains: [0, 0, 0, 0, 0, -0.5, -2, -2.5, -0.5, 0] },
        { name: "Loudness", text: "For listening quietly", gains: [7, 5, 2.5, 0.5, 0, 0, -0.5, -0.5, 2, 4] },
        { name: "V-shape", text: "Punch and sparkle", gains: [5, 4, 2, 0, -2, -2.5, -1, 1.5, 3.5, 4] },
        { name: "Warm tube", text: "Full lows, soft highs", gains: [2, 2.5, 2.5, 2, 1, 0, -0.5, -1, -2, -3] },
        { name: "Air", text: "Open top end", gains: [0, 0, 0, 0, 0, 0, 0, 0.5, 2, 4] },
        { name: "Soft S", text: "Tames sharp voices", gains: [0, 0, 0, 0, 0, 0, 0, -1, -4, -1.5] },
        { name: "Classical", text: "Wide, calm mids", gains: [3, 2.5, 2, 1, -1, -1, 0, 1.5, 2.5, 3] },
        { name: "Jazz", text: "Warm bass, clear brass", gains: [3, 2.5, 1.5, 2, -1.5, -1.5, 0, 1.5, 2.5, 3] },
        { name: "Acoustic", text: "Strings and voice up front", gains: [3, 3, 2.5, 1, 1.5, 1.5, 2.5, 3, 2.5, 1.5] },
        { name: "Rock", text: "Drums and guitars", gains: [4.5, 3.5, 2.5, 1, -0.5, -1, 0.5, 2.5, 3.5, 4] },
        { name: "Electronic", text: "Sub bass and shine", gains: [5, 4.5, 1.5, 0, -2, 1.5, 0.5, 1, 3.5, 4.5] }
    ]
    readonly property var fixed: Object.assign({}, builtin, ...audiophile.map(p => ({ [p.name]: p.gains })))
    readonly property string device: Audio.sink?.name ?? ""
    readonly property var stored: Config.s.equalizer?.[device] ?? null
    readonly property bool on: stored?.on === true
    readonly property var gains: valid(stored?.gains) ? Array.from(stored.gains) : builtin.Flat
    readonly property var presets: Object.assign({}, own, fixed)
    readonly property var own: {
        const all = Config.s.eqPresets ?? {}, out = {};
        for (const n of Object.keys(all)) if (valid(all[n])) out[n] = Array.from(all[n]);
        return out;
    }
    // the buttons above the bands
    readonly property var names: [...Object.keys(builtin), ...Object.keys(own).filter(n => !fixed[n])]
    // the name comes from the gains, "" for a curve that is not saved
    readonly property string preset: Object.keys(builtin).concat(names, Object.keys(fixed)).find(n => presets[n].every((g, i) => g === gains[i])) ?? ""
    readonly property string label: !on ? "off" : preset || "Custom"
    property string error: ""

    function valid(g) { return g?.length === bands.length && Array.from(g).every(v => typeof v === "number" && v >= -12 && v <= 12); }
    function store(values) {
        if (!device) return;
        const all = Object.assign({}, Config.s.equalizer);
        all[device] = Object.assign({ on: on, gains: gains }, values);
        Config.set("equalizer", all);
    }
    function setOn(v) { fails = 0; error = ""; store({ on: v }); }
    // changing the sound also switches it on, or nothing would be heard
    function setBand(i, v) { store({ on: true, gains: gains.map((g, x) => x === i ? v : g) }); }
    function use(name) { if (presets[name]) store({ on: true, gains: presets[name] }); }
    function canSave(name) { return name.trim() !== "" && !Object.keys(fixed).some(n => n.toLowerCase() === name.trim().toLowerCase()); }
    function save(name) {
        if (!canSave(name)) return;
        const all = Object.assign({}, own);
        all[name.trim().slice(0, 24)] = gains;
        Config.set("eqPresets", all);
    }
    function remove(name) {
        const all = Object.assign({}, own);
        delete all[name];
        Config.set("eqPresets", all);
    }

    // ---- the filter ----
    readonly property string wanted: on && device ? device : ""
    property string running: ""
    property int fails: 0
    onWantedChanged: { fails = 0; error = ""; sync(); }
    onGainsChanged: send()
    Component.onCompleted: sync()

    function sync() {
        if (filter.running) {
            if (running !== wanted) filter.running = false; // goes on in onExited
            return;
        }
        if (!wanted || again.running) return;
        running = wanted;
        filter.command = [Config.scripts + "equalizer", wanted, JSON.stringify(gains)];
        filter.running = true;
    }
    function send() { if (filter.running && running === wanted) filter.write(JSON.stringify(gains) + "\n"); }

    Process {
        id: filter
        stdinEnabled: true
        onStarted: { steady.restart(); root.send(); }
        onExited: {
            steady.stop();
            const lost = root.wanted !== "" && root.running === root.wanted;
            root.running = "";
            if (!lost) { Qt.callLater(root.sync); return; }
            // PipeWire was restarted, or something is wrong
            root.fails++;
            if (root.fails < 5) again.restart();
            else root.error = "The equalizer does not start. Switch it off and on to try again.";
        }
    }
    Timer { id: again; interval: 2000; onTriggered: root.sync() }
    Timer { id: steady; interval: 10000; onTriggered: root.fails = 0 }
}
