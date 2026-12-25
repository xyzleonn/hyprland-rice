pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Fastfetch editor: keeps a simple list and writes ~/.config/fastfetch/config.jsonc from it.
Singleton {
    id: root
    readonly property string file: Config.configDir + "/fastfetch/config.jsonc"
    // what can be shown: default label, icon and format
    readonly property var kinds: ({
        os: { label: "System", icon: "󰣇", format: "{name}" }, host: { label: "Computer", icon: "󰇅" },
        kernel: { label: "Kernel", icon: "󰌽", format: "{release}" }, packages: { label: "Packages", icon: "󰏖" },
        uptime: { label: "Uptime", icon: "󰅐" }, shell: { label: "Shell", icon: "󰆍", format: "{pretty-name}" }, terminal: { label: "Terminal", icon: "󰆍", format: "{pretty-name}" },
        cpu: { label: "CPU", icon: "󰻠", format: "{name}" }, gpu: { label: "GPU", icon: "󰢮", format: "{name}" },
        memory: { label: "RAM", icon: "󰍛", format: "{used} / {total}" }, disk: { label: "Disk", icon: "󰋊", format: "{size-used} / {size-total}" },
        display: { label: "Display", icon: "󰍹" }, wm: { label: "WM", icon: "󰖲" }, media: { label: "Playing", icon: "󰝚", format: "{title} · {artist}" },
        localip: { label: "Local IP", icon: "󰩟" }, datetime: { label: "Date", icon: "󰃭", format: "{day-pretty}.{month-pretty}.{year}, {hour-pretty}:{minute-pretty}" },
        font: { label: "Font", icon: "󰛖" }, theme: { label: "Theme", icon: "󰏘" }, custom: { label: "Text", icon: "󰏫" },
        break: { label: "Empty line", icon: "󰘶" }, colors: { label: "Color dots", icon: "󰏘" }
    })
    readonly property var standard: ({
        logo: "CachyOS_small", picture: "", art: "", greeting: true,
        items: ["break", "os:34", "kernel:34", "packages:34", "uptime:34", "break", "cpu:35", "gpu:35", "memory:35", "disk:35", "break", "wm:36", "media:36", "break", "colors"]
            .map(x => ({ type: x.split(":")[0], color: x.split(":")[1] ?? "34", label: kinds[x.split(":")[0]].label, on: true }))
    })
    readonly property var state: Config.s.fetch?.items ? Config.s.fetch : standard
    property string html: ""

    function change(patch) {
        Config.set("fetch", Object.assign({}, state, patch));
        apply.restart();
    }
    function changeItem(i, patch) { change({ items: state.items.map((x, n) => n === i ? Object.assign({}, x, patch) : x) }); }
    function move(i, by) {
        const items = state.items.slice(), to = i + by;
        if (to < 0 || to >= items.length) return;
        items.splice(to, 0, items.splice(i, 1)[0]);
        change({ items });
    }
    function add(type) { change({ items: [...state.items, { type, color: "34", label: kinds[type].label, on: true }] }); }
    function remove(i) { change({ items: state.items.filter((x, n) => n !== i) }); }
    function reset() { change(standard); }

    function build(preview) {
        const s = state, shown = s.items.filter(x => x.on);
        const plain = ["break", "colors", "custom"];
        const wide = Math.max(1, ...shown.filter(x => !plain.includes(x.type)).map(x => x.label.length));
        const modules = shown.map(x => {
            if (x.type === "break") return "break";
            if (x.type === "colors") return { type: "colors", symbol: "circle" };
            // braces would be read as placeholders
            const label = x.label.replace(/[{}]/g, "");
            if (x.type === "custom") return { type: "custom", format: `{#${x.color}}${label}{#}` };
            const k = kinds[x.type], m = { type: x.type, key: `${k.icon}  ${label.padEnd(wide)}`, keyColor: x.color };
            if (k.format) m.format = k.format;
            if (x.type === "disk") m.folders = "/";
            return m;
        });
        if (s.greeting) modules.unshift({ type: "title", format: "{#1;35}Hello {user-name}{#} on {#1;34}{host-name}{#}" });
        let logo = { type: "none" };
        const look = { color: { "1": "34", "2": "35", "3": "36" }, padding: { top: 1, left: 2, right: 4 } };
        if (s.logo === "picture" && s.picture) logo = preview ? { type: "none" } : { type: "sixel", source: s.picture, height: Math.max(10, shown.length), padding: look.padding };
        else if (s.logo === "art") logo = Object.assign({ type: "data", source: s.art || " " }, look);
        else if (s.logo !== "none" && s.logo !== "picture") logo = Object.assign({ type: "builtin", source: s.logo }, look);
        return JSON.stringify({ "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/master/doc/json_schema.json", logo, display: { separator: "  ", color: { keys: "34" } }, modules }, null, 4) + "\n";
    }
    function preview() {
        show.exec(["sh", "-c", 'umask 077; f="$XDG_RUNTIME_DIR/rice-fetch.jsonc"; printf "%s" "$1" > "$f"; fastfetch -c "$f" --pipe false 2>&1', "sh", build(true)]);
    }
    Timer { id: apply; interval: 250; onTriggered: { out.setText(root.build(false)); root.preview(); } }
    FileView { id: out; path: root.file; preload: false; printErrors: true }

    // terminal colors to rich text
    function paint(ansi) {
        const colors = { 30: Theme.raised, 31: "#e0787a", 32: "#9ec28f", 33: "#e0be82", 34: Theme.primary, 35: Theme.tertiary, 36: Theme.text, 37: Theme.muted };
        const esc = t => t.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/ /g, "&nbsp;").replace(/\n/g, "<br>");
        let color = Theme.text, bold = false, out = "";
        for (const part of ansi.replace(/\r/g, "").replace(/\x1b\[[?]?[\d;]*[A-Za-ln-z]/g, "").split("\x1b[")) {
            const m = part.match(/^([\d;]*)m/);
            if (m) {
                const n = m[1] === "" ? [0] : m[1].split(";").map(Number);
                for (let i = 0; i < n.length; i++) {
                    if (n[i] === 0) { color = Theme.text; bold = false; }
                    else if (n[i] === 1) bold = true;
                    else if (n[i] === 38 && n[i + 1] === 5) { color = colors[30 + n[i + 2] % 8] ?? Theme.text; i += 2; }
                    else if (n[i] >= 90 && n[i] <= 97) color = colors[n[i] - 60];
                    else if (colors[n[i]]) color = colors[n[i]];
                }
            }
            const text = m ? part.slice(m[0].length) : part;
            if (text) out += `<span style="color:${color};${bold ? "font-weight:bold" : ""}">${esc(text)}</span>`;
        }
        return out;
    }
    Process { id: show; stdout: StdioCollector { onStreamFinished: root.html = root.paint(text.replace(/\n+$/, "")) } }
}
