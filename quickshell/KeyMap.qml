pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Keys as Hyprland knows them, and what the person changed: "binds" in
// settings.json maps a description to other keys, "customBinds" are new ones.
Singleton {
    id: root
    property var list: []   // { id, group, text, keys, fixed, own, changed, off }
    readonly property var always: ["Apps: Terminal", "Desktop: Settings"]
    readonly property var names: ({ comma: ",", period: ".", slash: "/", equal: "=", minus: "-", Return: "Enter", Escape: "Esc",
        semicolon: ";", apostrophe: "'", grave: "`", bracketleft: "[", bracketright: "]", backslash: "\\", Prior: "PgUp", Next: "PgDn" })
    readonly property var mods: [[64, "SUPER", "Super"], [4, "CTRL", "Ctrl"], [8, "ALT", "Alt"], [1, "SHIFT", "Shift"]]

    // "SUPER + SHIFT + e" and "SHIFT+SUPER+E" are the same key
    function normal(keys) {
        const p = keys.toUpperCase().split("+").map(x => x.trim()).filter(x => x);
        const key = p.filter(x => !mods.some(m => m[1] === x));
        return [...mods.filter(m => p.includes(m[1])).map(m => m[1]), ...key].join("+");
    }
    function caps(keys) {
        return keys.split("+").map(x => x.trim()).filter(x => x).map(k => mods.find(m => m[1] === k.toUpperCase())?.[2]
            ?? names[k] ?? (k.startsWith("code:") ? "Key " + k.slice(5) : k.length === 1 ? k.toUpperCase() : k));
    }
    function text(keys) { return caps(keys).join(" + "); }
    function fromBind(b) {
        return [...mods.filter(m => b.modmask & m[0]).map(m => m[1]), b.key || "code:" + b.keycode].join(" + ");
    }

    // Who else uses these keys? Entries without a description count too.
    property var raw: []
    function taken(keys, exceptId) {
        const n = normal(keys);
        const b = raw.find(b => normal(fromBind(b)) === n && b.description !== exceptId);
        return b ? (b.description ? b.description.split(" | ")[0] : "another key") : "";
    }

    function load(binds) {
        raw = binds;
        const out = [], seen = {};
        const add = (id, keys, off) => {
            const [d, custom] = id.split(" | "), i = d.indexOf(": ");
            seen[id] = true;
            out.push({ id, group: i > 0 ? d.slice(0, i) : "Other", text: i > 0 ? d.slice(i + 2) : d, keys,
                shown: custom ? custom.split(" ") : off ? [] : caps(keys), fixed: !!custom, off, changed: Config.s.binds[id] !== undefined });
        };
        for (const b of binds) if (b.has_description && !b.description.startsWith("Own: ") && !seen[b.description]) add(b.description, fromBind(b), false);
        for (const id of Object.keys(Config.s.binds)) if (Config.s.binds[id] === "" && !seen[id]) add(id, "", true);
        list = out;
    }
    function refresh() { reader.running = true; }
    // Hyprland reloads right after a change
    function changed() { later.restart(); }
    Timer { id: later; interval: 900; onTriggered: root.refresh() }
    Connections { target: Config.s; function onBindsChanged() { root.changed(); } function onCustomBindsChanged() { root.changed(); } }

    function set(id, keys) { Config.set("binds", Object.assign({}, Config.s.binds, { [id]: keys })); }
    function reset(id) { const b = Object.assign({}, Config.s.binds); delete b[id]; Config.set("binds", b); }

    Process {
        id: reader
        running: true
        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector { onStreamFinished: { try { root.load(JSON.parse(text)); } catch (e) { console.warn("binds:", e); } } }
    }

    // Digits and punctuation change with Shift and the layout, so those go by
    // their place on the keyboard.
    readonly property var places: ({ 20: "minus", 21: "equal", 34: "bracketleft", 35: "bracketright", 47: "semicolon", 48: "apostrophe",
        49: "grave", 51: "backslash", 59: "comma", 60: "period", 61: "slash" })
    readonly property var special: ({ [Qt.Key_Return]: "Return", [Qt.Key_Enter]: "KP_Enter", [Qt.Key_Space]: "Space", [Qt.Key_Tab]: "Tab", [Qt.Key_Backtab]: "Tab",
        [Qt.Key_Escape]: "Escape", [Qt.Key_Backspace]: "BackSpace", [Qt.Key_Delete]: "Delete", [Qt.Key_Insert]: "Insert", [Qt.Key_Home]: "Home",
        [Qt.Key_End]: "End", [Qt.Key_PageUp]: "Prior", [Qt.Key_PageDown]: "Next", [Qt.Key_Left]: "Left", [Qt.Key_Right]: "Right",
        [Qt.Key_Up]: "Up", [Qt.Key_Down]: "Down", [Qt.Key_Print]: "Print", [Qt.Key_Pause]: "Pause", [Qt.Key_Menu]: "Menu" })
    // Empty while only Super, Ctrl, Alt or Shift are down.
    function fromEvent(e) {
        const k = e.key, code = e.nativeScanCode;
        if ([Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_AltGr, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_CapsLock].includes(k)) return "";
        let name = special[k];
        if (!name && k >= Qt.Key_A && k <= Qt.Key_Z) name = String.fromCharCode(65 + k - Qt.Key_A);
        if (!name && k >= Qt.Key_F1 && k <= Qt.Key_F24) name = "F" + (1 + k - Qt.Key_F1);
        if (!name && code >= 10 && code <= 19) name = String((code - 9) % 10);
        if (!name && Config.s.layout === "us") name = places[code];
        if (!name && code > 0) name = "code:" + code;
        if (!name) return "";
        const m = [];
        if (e.modifiers & Qt.MetaModifier) m.push("SUPER");
        if (e.modifiers & Qt.ControlModifier) m.push("CTRL");
        if (e.modifiers & Qt.AltModifier) m.push("ALT");
        if (e.modifiers & Qt.ShiftModifier) m.push("SHIFT");
        return [...m, name].join(" + ");
    }
    // A bare letter would make that letter impossible to type.
    function usable(keys) { return /SUPER|CTRL|ALT/.test(keys) || /^(SHIFT \+ )?(F\d+|Print|Pause|Menu|Insert)$/.test(keys); }
}
