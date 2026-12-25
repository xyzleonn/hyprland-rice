import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import qs

// One search for apps, windows, settings, commands, notes, files, sums and the web.
// Rows are { key, section, title, hint, kind } plus a picture (app, image or glyph) and what they stand for (data).
// actions(row) says what can be done with one: Enter does the first, Ctrl + Enter the second, Ctrl + K shows all.
Picker {
    id: root
    width: parent?.width ?? 0
    readonly property int panelWidth: 760
    rowHeight: 46

    property string mode: ""      // "", "files", "inside" (their text) or "emoji"
    property var target: null     // the row whose actions are on show
    property bool sure: false     // it asks before it does something
    property string before: ""    // the search from before the actions
    readonly property string text: query.trim()
    readonly property string low: text.toLowerCase()
    readonly property bool filesOnly: mode === "files" || mode === "inside"
    function shows(section) { return !Config.s.launchHide.includes(section); }

    placeholder: target ? sure ? "Are you sure?" : `Actions for ${target.title}` : mode === "files" ? "Search files and folders" : mode === "inside" ? "Search the text inside files" : mode === "emoji" ? "Search emoji and symbols" : "Search apps, files and commands"
    icon: target ? "󰘳" : mode === "files" ? "󰱼" : mode === "inside" ? "󱎸" : mode === "emoji" ? "󰞅" : "󰍉"
    empty: mode === "inside" && !target && low.length < 3 ? "Type three letters or more." : filesOnly && !target && finder.running ? "Searching…" : "Nothing found."

    function take() { if (UI.launchMode) { enter(UI.launchMode, ""); UI.launchMode = ""; } }
    function enter(newMode, search) { if (newMode !== mode) { finder.running = false; files = []; filesFor = null; } target = null; sure = false; mode = newMode; query = search; Qt.callLater(ask); }
    onModeChanged: UI.launchShown = mode
    Component.onCompleted: { UI.launchShown = ""; take(); ask(); Notes.refresh(); Todos.refresh(); Events.watchers++; Events.refreshNext(); }
    Component.onDestruction: Events.watchers--
    Connections { target: UI; function onLaunchModeChanged() { root.take(); } }

    // ---- files, sums and emoji come from scripts ----
    property var files: []
    property var filesFor: null // the search these files belong to
    property var sum: null
    property string sumFor: ""  // the last search the calculator is done with
    property bool hurry: false  // Enter came before the answer
    property var emoji: []
    property var programs: null // null until they are known
    readonly property bool quits: mode === "" && /^(kill|quit)\s+\S/.test(low)
    // later, when `text` has followed
    onQueryChanged: { hurry = false; Qt.callLater(ask); }
    function ask() {
        if (target) return;
        sum = null; sumFor = "";
        windows = Hyprland.toplevels.values.filter(w => w.wayland && w.title);
        const wanted = mode === "files" || mode === "inside" && low.length > 2 || mode === "" && low.length > 1 && shows("files");
        if (wanted) soon.restart();
        else { soon.stop(); finder.running = false; files = []; filesFor = null; }
        if (mode === "emoji" && !emoji.length) signs.running = true;
        if (quits && !programs) lister.running = true;
        if (sums) calc.exec([Config.scripts + "calc", text]);
        else calc.running = false;
    }
    // a number and something to do with it
    readonly property bool sums: mode === "" && shows("calc") && /\d|\bpi\b|π/.test(low) && /[-+*\/^%!(x×÷²³π]|\bpi\b|->|=|→|[\s\d](to|in|as|nach|zu)\s/.test(low)
        || mode === "" && shows("calc") && /^(time|uhrzeit|zeit|days|tage|today|heute|tomorrow|morgen|yesterday|gestern|in|vor)\s.*\S|\d.*\s(ago|until|bis)\b/.test(low)
    // Enter would take something else than what is about to be on top
    readonly property bool waiting: !target && held === "" && (filesOnly ? filesFor !== low : quits && !programs ? true : sums ? !sum && sumFor !== text
        : low.length > 1 && shows("files") && filesFor !== low && rows[0]?.key === "web")
    onWaitingChanged: if (!waiting && hurry) { hurry = false; Qt.callLater(() => { if (selected) chosen(selected); }); }
    Timer {
        id: soon
        interval: 90
        onTriggered: {
            finder.exec([Config.scripts + "search-files", ...(root.mode === "inside" ? ["--inside"] : []), ...(Config.s.launchHidden ? ["--hidden"] : []), ...Config.s.launchFolders.map(f => "--also=" + f),
                "--max", root.mode ? "80" : "6", "--", ...root.text.split(/\s+/).filter(w => w)]);
        }
    }
    Process {
        id: finder
        stdout: StdioCollector {
            onStreamFinished: {
                let answer;
                try { answer = JSON.parse(text); } catch (e) { return; } // stopped for a newer search
                if (root.target || answer.for !== root.text.split(/\s+/).join(" ")) return;
                root.files = answer.files; root.filesFor = root.low;
            }
        }
    }
    Process {
        id: calc
        // money answers twice when the rates were old
        stdout: SplitParser {
            onRead: line => {
                let a;
                try { a = JSON.parse(line); } catch (e) { return; }
                if (a.for !== root.text) return; // an old answer
                if (a.text) root.sum = a; else root.sumFor = a.for;
            }
        }
    }
    Process {
        id: signs
        command: [Config.scripts + "emoji"]
        stdout: StdioCollector { onStreamFinished: { try { root.emoji = JSON.parse(text); } catch (e) {} } }
    }

    Process {
        id: lister
        command: [Config.scripts + "programs", "list"]
        stdout: StdioCollector { onStreamFinished: { try { root.programs = JSON.parse(text); } catch (e) { root.programs = []; } } }
    }

    // ---- rows ----
    // a color as { r, g, b }: #f80, #ff8800, rgb(255, 136, 0) or hsl(32, 100%, 50%)
    function color(t) {
        let m = t.match(/^#([\da-f]{3}|[\da-f]{6})$/);
        if (m) { const h = m[1].length === 3 ? m[1].replace(/./g, "$&$&") : m[1]; return { r: parseInt(h.slice(0, 2), 16), g: parseInt(h.slice(2, 4), 16), b: parseInt(h.slice(4), 16) }; }
        m = t.match(/^(rgb|hsl)a?\(?\s*(\d{1,3})(?:deg|°)?[\s,]+(\d{1,3})%?[\s,]+(\d{1,3})%?\s*\)?$/);
        if (!m) return null;
        const [a, b, c] = m.slice(2).map(Number);
        if (m[1] === "rgb") return Math.max(a, b, c) < 256 ? { r: a, g: b, b: c } : null;
        if (a > 360 || b > 100 || c > 100) return null;
        const q = Qt.hsla(a % 360 / 360, b / 100, c / 100, 1);
        return { r: Math.round(q.r * 255), g: Math.round(q.g * 255), b: Math.round(q.b * 255) };
    }
    function colorRows(c) {
        const q = Qt.rgba(c.r / 255, c.g / 255, c.b / 255, 1), hex = "#" + [c.r, c.g, c.b].map(v => v.toString(16).padStart(2, "0")).join("");
        return [hex, `rgb(${c.r}, ${c.g}, ${c.b})`, `hsl(${Math.round(Math.max(0, q.hslHue) * 360) % 360}, ${Math.round(q.hslSaturation * 100)}%, ${Math.round(q.hslLightness * 100)}%)`]
            .map((t, i) => ({ key: "color " + i, section: "Color", title: t, hint: "", kind: "Copy", swatch: hex, data: t }));
    }
    function programRow(p) { return { key: "program " + p.name, section: "Quit a program", title: p.name, hint: p.count > 1 ? p.count + " processes" : "", kind: Resources.size(p.mem), glyph: "󰅙", data: p }; }
    function eventRow(e, section) {
        const now = new Date(), min = Math.ceil((e.start - now) / 60000);
        const when = min <= 0 && e.end > now && !e.allDay ? "Now" : e.allDay ? Events.en.toString(e.start, "ddd d MMM") : min < 60 ? `In ${min} min` : Events.same(e.start, now) ? Qt.formatTime(e.start, "HH:mm") : Events.en.toString(e.start, "ddd d MMM, HH:mm");
        return { key: `event ${e.uid} ${e.start.getTime()}`, section, title: e.title, hint: e.link ? "Video call" : e.where, kind: when, glyph: e.link ? "󰍫" : "󰃭", data: e };
    }
    readonly property var pins: Config.s.launchPins
    // apps, commands, settings and files can be pinned
    function pinnable(row) { return /^(app|command|page|file) /.test(row?.key ?? ""); }
    function pinned() {
        return pins.map(p => {
            const k = p.key, name = k.slice(k.indexOf(" ") + 1);
            if (k.startsWith("file ")) return p.file ? fileRow(p.file) : null;
            if (k.startsWith("app ")) { const a = Apps.all.find(x => x.id === name); return a ? appRow(a, "") : null; }
            if (k.startsWith("page ")) { const s = Pages.all.find(x => x.name === name); return s ? pageRow(s) : null; }
            const c = Commands.all.find(x => x.name === name);
            return c ? commandRow(c) : null;
        }).filter(r => r).map(r => Object.assign(r, { section: "Pinned" }));
    }
    function fileRow(f) { return { key: "file " + f.path, section: "Files", title: f.name, hint: f.folder, kind: f.dir ? "Folder" : "File", image: Quickshell.iconPath(f.icon, f.dir ? "folder" : "text-x-generic"), data: f }; }
    function appRow(a, section) { return { key: "app " + a.id, section, title: a.name, hint: a.genericName === a.name ? "" : a.genericName, kind: "App", image: Apps.icon(a), data: a }; }
    function timerRow(t) { return { key: "timer " + t.id, section: "Timers", title: t.name, hint: "", kind: "", live: () => Timers.left(t), glyph: "󰔛", data: t }; }
    function todoRow(t) { return { key: "todo " + t.line, section: "To-do", title: t.text, hint: "", kind: "To-do", glyph: "󰄱", data: t }; }
    // [{ rate, row }], the best first
    function best(list, max) { return list.filter(x => x.rate < 9).sort((a, b) => a.rate - b.rate).slice(0, max); }

    // as of the last letter: titles that change all the time would keep the list moving
    property var windows: []
    // the last files stay until the new ones are there, as far as they still fit
    function fitting() { return filesFor === low ? files : files.filter(f => low.split(/\s+/).every(w => f.path.toLowerCase().includes(w))); }
    function results() {
        const q = low, groups = [], first = [], web = [];
        const group = (section, list, max) => { if (!shows(section)) return; const b = best(list, max); if (b.length) groups.push({ rate: b[0].rate, rows: b.map(x => x.row) }); };

        // what only this search can mean goes on top
        if (sum) first.push({ key: "calc", section: "Calculator", title: sum.text, hint: sum.hint, kind: "Copy", glyph: "󰪚", big: true, data: sum });
        const word = q.split(/\s+/)[0], rest = text.slice(word.length).trim();
        const own = Config.s.launchKeys.find(k => k.key.toLowerCase() === word);
        if (own && (rest || !own.text.includes("{query}"))) first.push(keyRow(own, rest, "Keywords"));
        const paint = shows("calc") ? color(q) : null;
        if (paint) first.push(...colorRows(paint));
        // only with a name, so Enter never quits just the largest one
        if (quits) first.push(...best((programs ?? []).map(p => ({ rate: Apps.rate(p.name, "", rest.toLowerCase()), row: programRow(p) })), 6).map(x => x.row));
        if (word === "timer") {
            const t = Timers.parse(rest);
            if (t) first.push({ key: "new timer", section: "Timers", title: `Start a timer: ${Timers.length(t.seconds)}`, hint: t.name, kind: "Timer", glyph: "󱎫", data: t });
            else first.push({ key: "timer help", section: "Timers", title: "Timer", hint: "timer 10m tea", kind: "Type a time", glyph: "󱎫", data: null });
            first.push(...Timers.list.map(timerRow));
        }
        if (word === "todo") {
            if (rest) first.push({ key: "new todo", section: "To-do", title: "Add a to-do", hint: rest, kind: "To-do", glyph: "󰝖", data: rest });
            else if (Todos.open.length) first.push(...Todos.open.map(todoRow));
            else first.push({ key: "no todo", section: "To-do", title: "Nothing to do", hint: "todo buy milk", kind: "Type a task", glyph: "󰝖", data: null });
        }
        if (word === "ask" && rest && Ask.available) first.push(askRow(rest));
        if (word === "note" && rest) first.push({ key: "new note", section: "Notes", title: "Save as a note", hint: rest, kind: "Note", glyph: "󱞁", data: rest });
        if (/^(https?:\/\/\S+|(?:[a-z\d-]+\.)+(?:com|org|net|de|io|dev|app|eu|ch|at|tv|gg|me|co|uk|wiki|ai|info|xyz)(?:[\/?#:]\S*)?|localhost(?::\d+)?(?:\/\S*)?)$/i.test(text))
            first.push({ key: "address", section: "Web", title: "Open " + text, hint: "", kind: "Browser", glyph: "󰖟", data: /^https?:/i.test(text) ? text : (/^localhost/i.test(text) ? "http://" : "https://") + text });

        group("apps", Apps.search(q).map(a => ({ rate: Apps.score(a, q), row: appRow(a, "Apps") })), 8);
        group("windows", windows.map(w => ({ rate: Apps.rate(w.title, w.wayland.appId ?? "", q),
            row: { key: "window " + w.address, section: "Open windows", title: w.title, hint: "", kind: w.workspace?.id > 0 ? Spaces.title(w.workspace.id) : "Hidden", image: Apps.windowIcon(w.wayland.appId, w.title), data: w } })), 4);
        group("commands", Commands.all.map(c => ({ rate: Apps.rate(c.name, c.words, q), row: commandRow(c) })), 5);
        const pages = Pages.all.map(p => ({ rate: Apps.rate(p.name, p.words, q), row: pageRow(p) }));
        // single settings, also with typos and in other words, but behind what has the name itself
        const inside = q.length < 3 ? [] : SettingsSearch.find(q, 6).filter(r => !r.entry.whole).map(r => ({ rate: Math.max(3, Math.min(5, Apps.rate(r.entry.title, "", q))) + (r.score < 7 ? 1 : 0), row: settingRow(r.entry) }));
        group("settings", [...pages, ...inside], 5);
        group("keys", Config.s.launchKeys.filter(k => k !== own).map(k => ({ rate: Apps.rate(k.name, k.key, q), row: keyRow(k, "", "Keywords") })), 3);
        // notes are searched by their text, which says less than a name
        group("notes", q.length < 2 ? [] : Notes.notes.filter(n => n.text).map(n => ({ rate: Math.max(4, Apps.rate(Notes.title(n), n.text, q)),
            row: { key: "note " + n.file, section: "Notes", title: Notes.title(n), hint: Qt.formatDate(new Date(n.changed), "d MMM yyyy"), kind: "Note", glyph: "󰎞", data: n } })), 3);
        group("events", q.length < 2 ? [] : Events.next.filter(e => e.end > new Date()).map(e => ({ rate: Math.max(1, Apps.rate(e.title, e.where + " " + e.calendar, q)), row: eventRow(e, "Calendar") })), 3);
        groups.sort((a, b) => a.rate - b.rate);
        // what was taken for this search the last time comes first
        const usual = Apps.usual(q, !groups.length || groups[0].rate > 0);
        for (const g of groups) {
            const i = usual ? g.rows.findIndex(r => r.key === usual) : -1;
            if (i >= 0) { first.push(Object.assign(g.rows[i], { section: "Last time" })); g.rows.splice(i, 1); break; }
        }

        const found = fitting();
        const filesToo = shows("files") && q.length > 1;
        const rows = [...first, ...[].concat(...groups.map(g => g.rows)), ...(filesToo ? found.slice(0, 5).map(fileRow) : [])];
        if (filesToo && found.length > 5) rows.push({ key: "more files", section: "Files", title: `All files with "${text}"`, hint: "", kind: "Search files", glyph: "󰱼", data: Commands.all[0] });
        if (shows("web") && q) rows.push({ key: "web", section: "Web", title: `Search the web for "${text}"`, hint: "", kind: "Browser", glyph: "󰖟", data: Config.s.launchWeb.replace("{query}", encodeURIComponent(text)) });
        if (shows("ask") && Ask.available && q.length > 2 && word !== "ask") rows.push(askRow(text));
        return rows;
    }
    function askRow(question) { return { key: "ask", section: "Claude", title: "Ask Claude", hint: question, kind: "Claude", glyph: "󰚩", data: question }; }
    function settingRow(e) { return { key: `setting ${e.page}/${e.section}/${e.title}`, section: "Settings", title: e.title, hint: e.page + (e.section ? " › " + e.section : ""), kind: "Settings", glyph: e.icon, data: e }; }
    function pageRow(p) { return { key: "page " + p.name, section: "Settings", title: p.name, hint: "", kind: "Settings", glyph: p.icon, data: p }; }
    function commandRow(c) { return { key: "command " + c.name, section: "Commands", title: c.name, hint: c.hint ?? "", kind: "Command", live: c.state, glyph: c.icon, data: c }; }
    function keyRow(k, rest, section) {
        const web = /^https?:\/\//.test(k.text), open = web && (rest || !k.text.includes("{query}"));
        return { key: "key " + k.key, section, title: open && rest ? `${k.name}: ${rest}` : k.name, hint: web ? "" : k.text.split("\n")[0], kind: open || !web ? web ? "Browser" : "Copy" : `${k.key} …`,
            glyph: web ? "󰖟" : "󰅍", data: { type: open ? "open" : web ? "type" : "copy", text: k.text.replace(/\{query\}/g, web ? encodeURIComponent(rest) : rest), key: k.key } };
    }
    function start() {
        const top = pinned(), other = Apps.all.filter(a => !pins.some(p => p.key === "app " + a.id));
        const recent = Apps.recent.map(id => other.find(a => a.id === id)).filter(a => a).slice(0, 5);
        const first = recent.length ? recent : other.slice(0, 5);
        const now = new Date(), next = shows("events") ? Events.next.find(e => !e.allDay && e.end > now && e.start - now < 12 * 3600000) : null;
        // timers never on top, where Enter would stop one by accident
        return [...top, ...first.map(a => appRow(a, recent.length ? "Recent" : "Apps")), ...(next ? [eventRow(next, "Next event")] : []), ...Timers.list.map(timerRow), ...other.filter(a => !first.includes(a)).map(a => appRow(a, "Apps"))];
    }
    rows: {
        if (target) {
            const list = sure ? [{ title: target.data.sure, icon: "󰄬", danger: true, run: target.data.run }, { title: "Cancel", icon: "󰅖", back: true }] : actions(target);
            return list.filter(a => a.title.toLowerCase().includes(low)).map((a, i) => ({ key: "action " + i, section: "", title: a.title, hint: "", kind: "", glyph: a.icon, danger: a.danger, data: a }));
        }
        if (mode === "files") return [...fitting().map(f => Object.assign(fileRow(f), { section: text ? "Files" : "Changed lately" })),
            ...(low.length > 2 ? [{ key: "inside files", section: "Text", title: `Search inside files for "${text}"`, hint: "", kind: "", glyph: "󱎸", data: { mode: "inside" } }] : [])];
        if (mode === "inside") return low.length > 2 && filesFor === low ? files.map(f => Object.assign(fileRow(f), { section: "Files with this text", hint: f.text })) : [];
        if (mode === "emoji") {
            // the first 20 are the usual ones
            const list = low ? best(emoji.map((e, i) => { const r = Apps.rate(e.name, e.words, low); return { rate: r < 9 && i < 20 ? 0 : r, row: e }; }), 60).map(x => x.row) : emoji.slice(0, 200);
            return list.map(e => ({ key: "sign " + e.text, section: "", title: e.name, hint: "", kind: "", sign: e.text, data: e }));
        }
        return text ? results() : start();
    }
    heading: (row, i) => row.section && row.section !== rows[i - 1]?.section ? row.section : ""

    // ---- actions ----
    function copy(what) { UI.run(["wl-copy", "--", what]); }
    function browse(url) { UI.run(["xdg-open", url]); }
    function actions(row) {
        const list = does(row);
        if (!pinnable(row) || !list.length) return list;
        const on = pins.some(p => p.key === row.key), rest = pins.filter(p => p.key !== row.key);
        return [...list, { title: on ? "Unpin" : "Pin to the start", icon: on ? "󰐄" : "󰐃", stay: true, run: () => Config.set("launchPins", on ? rest : [...rest, row.key.startsWith("file ") ? { key: row.key, file: row.data } : { key: row.key }]) }];
    }
    function does(row) {
        const d = row?.data, k = row?.key ?? "";
        if (!d) return [];
        if (k.startsWith("app ")) return [{ title: "Open", icon: "󰏌", run: () => Apps.launch(d) },
            ...d.actions.map(a => ({ title: a.name, icon: "󰐕", run: () => { Apps.remember(d); a.execute(); } }))];
        if (k.startsWith("window ")) return [{ title: "Switch to", icon: "󰖯", run: () => d.wayland?.activate() }, { title: "Close window", icon: "󰅖", danger: true, run: () => d.wayland?.close() }];
        if (k.startsWith("command ") || k === "more files" || k === "inside files") return [{ title: d.mode ? "Open" : d.state !== undefined ? "Switch" : "Run", icon: "󰐊", mode: d.mode, sure: !!d.sure, run: d.run }];
        if (k.startsWith("program ")) return [{ title: "Quit", icon: "󰅖", run: () => UI.run([Config.scripts + "programs", "quit", d.name]) },
            { title: "Force quit, unsaved work is lost", icon: "󰚌", danger: true, run: () => UI.run([Config.scripts + "programs", "kill", d.name]) }];
        if (k.startsWith("color ")) return [{ title: "Copy", icon: "󰆏", run: () => copy(d) }];
        if (k.startsWith("event ")) return [...(d.link ? [{ title: "Join", icon: "󰍫", run: () => browse(d.link) }, { title: "Copy link", icon: "󰆏", run: () => copy(d.link) }] : []),
            { title: "Show in calendar", icon: "󰃭", run: () => { Events.pick(d.start); Events.window = true; } }];
        if (k.startsWith("setting ")) return [{ title: "Open", icon: "󰒓", run: () => UI.settings(d.page, d) }];
        if (k.startsWith("page ")) return [{ title: "Open", icon: "󰒓", run: () => UI.settings(d.name) }];
        if (k.startsWith("note ")) return [{ title: "Open", icon: "󰏌", run: () => { Notes.open(d.file); Notes.window = true; } }, { title: "Copy text", icon: "󰆏", run: () => copy(d.text) }];
        if (k === "new note") return [{ title: "Save", icon: "󰆓", run: () => UI.run([Config.scripts + "notes", "add", d]) }];
        if (k === "ask") return [{ title: "Ask", icon: "󰚩", run: () => { Ask.clear(); Ask.ask(d); Ask.open(); } }];
        if (k === "new todo") return [{ title: "Add", icon: "󰐕", run: () => Todos.add(d) }];
        if (k.startsWith("todo ")) return [{ title: "Tick off", icon: "󰄲", stay: true, run: () => Todos.toggle(d) }, { title: "Copy text", icon: "󰆏", run: () => copy(d.text) }];
        if (k === "new timer") return [{ title: "Start", icon: "󰐊", run: () => Timers.add(d.seconds, d.name) }];
        if (k.startsWith("timer ")) return [{ title: "Stop timer", icon: "󰓛", stay: true, run: () => Timers.remove(d.id) }, { title: "5 minutes more", icon: "󰐕", stay: true, run: () => Timers.more(d.id, 300) }];
        if (k === "calc") return d.copy ? [{ title: "Copy", icon: "󰆏", run: () => copy(d.copy) }, { title: "Keep calculating", icon: "󰪚", stay: true, run: () => query = d.copy }] : [];
        if (k === "web" || k === "address") return [{ title: "Open", icon: "󰖟", run: () => browse(d) }, { title: "Copy link", icon: "󰆏", run: () => copy(d) }];
        if (k.startsWith("key ")) return d.type === "type" ? [{ title: "Use", icon: "󰌌", stay: true, run: () => query = d.key + " " }]
            : [...(d.type === "open" ? [{ title: "Open", icon: "󰖟", run: () => browse(d.text) }] : []), { title: "Copy", icon: "󰆏", run: () => copy(d.text) }];
        if (k.startsWith("sign ")) return [{ title: "Copy", icon: "󰆏", run: () => copy(d.text) }, { title: "Copy name", icon: "󰊄", run: () => copy(d.name) }];
        if (k.startsWith("file ")) {
            const folder = d.dir ? d.path : d.path.replace(/\/[^\/]*$/, "") || "/";
            return [{ title: "Open", icon: "󰏌", run: () => d.dir ? UI.run([Config.s.files || "luciole", d.path]) : UI.run(["xdg-open", d.path]) },
                ...(d.dir ? [] : [{ title: "Open folder", icon: "󰉋", run: () => UI.run([Config.s.files || "luciole", folder]) }]),
                { title: "Copy path", icon: "󰆏", run: () => copy(d.path) },
                // the type file managers paste from
                { title: "Copy file", icon: "󰈔", run: () => UI.run(["wl-copy", "--type", "x-special/gnome-copied-files", "--", "copy\n" + Wall.url(d.path)]) },
                ...(d.image ? [{ title: "Copy picture", icon: "󰋩", run: () => Quickshell.execDetached(["sh", "-c", 'exec wl-copy --type "$1" < "$2"', "sh", d.mime, d.path]) }] : []),
                { title: "Open terminal here", icon: "󰆍", run: () => Quickshell.execDetached({ command: (Config.s.terminal || "foot").split(/\s+/), workingDirectory: folder }) },
                ...(d.image ? [{ title: "Set as wallpaper", icon: "󰸉", run: () => Wall.set(d.path, UI.screen) }] : []),
                { title: "Move to trash", icon: "󰩹", danger: true, stay: true, run: () => { UI.run(["gio", "trash", "--", d.path]); files = files.filter(f => f.path !== d.path); } }];
        }
        return [];
    }
    function act(row, a) {
        if (!a) return;
        if (a.back) { back(); return; }
        if (a.sure) { before = target ? before : query; target = row; sure = true; query = ""; return; }
        if (mode === "" && !a.stay && /^(app|command|page) /.test(row.key)) Apps.took((target ? before : query).trim().toLowerCase(), row.key);
        if (a.mode) { enter(a.mode, ["more files", "inside files"].includes(row.key) ? text : ""); return; }
        if (a.stay) { if (target) back(); a.run(); return; }
        // first, so a panel or window the action opens stays open
        UI.close();
        a.run();
    }
    function more() {
        if (target || waiting || !actions(selected).length) return;
        const row = selected;
        before = query; target = row; query = "";
    }
    // Esc and Backspace go back one step, true if there was one
    function back() {
        if (target) { const q = before, k = target.key; target = null; sure = false; query = q; held = k; list.currentIndex = Math.max(0, rows.findIndex(r => r.key === k)); return true; }
        if (mode) { enter("", ""); return true; }
        return false;
    }
    onChosen: row => waiting ? hurry = true : target ? act(target, row.data) : act(row, actions(row)[0])

    field.keysFirst: Item {
        Keys.onPressed: e => {
            const ctrl = e.modifiers & Qt.ControlModifier, enter = e.key === Qt.Key_Return || e.key === Qt.Key_Enter;
            if (e.key === Qt.Key_Escape) e.accepted = root.back();
            // not while Backspace is held to clear the search
            else if (e.key === Qt.Key_Backspace && root.query === "") e.accepted = e.isAutoRepeat || root.back();
            // an empty list has nothing to choose yet
            else if (enter && !ctrl && root.waiting) { root.hurry = true; e.accepted = true; }
            else if (ctrl && e.key === Qt.Key_K) { if (!root.target) root.more(); else root.back(); e.accepted = true; }
            else if (ctrl && enter) { if (!root.target && !root.waiting) root.act(root.selected, root.actions(root.selected)[1]); e.accepted = true; }
        }
    }

    // ---- looks ----
    delegate: Item {
        id: line
        readonly property color tone: entry.danger ? Theme.error : current ? Theme.primary : Theme.text
        IconImage { id: pic; visible: !!entry.image; anchors.verticalCenter: parent.verticalCenter; implicitSize: 26; source: entry.image ?? "" }
        Icon { visible: !!entry.glyph; width: 26; anchors.verticalCenter: parent.verticalCenter; text: entry.glyph ?? ""; size: 20; color: entry.danger ? Theme.error : Theme.primary }
        Rectangle { visible: !!entry.swatch; width: 26; height: 26; radius: 8; anchors.verticalCenter: parent.verticalCenter; color: entry.swatch ?? "transparent"; border { width: 1; color: Theme.line } }
        Text { visible: !!entry.sign; width: 26; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignHCenter; text: entry.sign ?? ""; color: Theme.text; font.pixelSize: 22 }
        Label {
            id: name
            anchors { left: pic.right; leftMargin: 14; verticalCenter: parent.verticalCenter }
            width: Math.min(implicitWidth, line.width - 40 - (kind.text ? kind.width + 14 : 0))
            text: entry.title; size: entry.big ? 20 : 15; font.bold: entry.big ?? false; color: line.tone
        }
        Label {
            anchors { left: name.right; leftMargin: 12; right: kind.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
            text: entry.hint ?? ""; size: 12; color: Theme.muted; elide: entry.key.startsWith("file ") ? Text.ElideMiddle : Text.ElideRight
        }
        Label { id: kind; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, 200); text: root.sideWidth ? "" : entry.live ? entry.live() || entry.kind : entry.kind; size: 12; color: Theme.outline }
    }

    sideWidth: filesOnly && !target && width > 600 ? 250 : 0
    side: Loader { anchors.fill: parent; active: root.sideWidth > 0 && (root.selected?.key ?? "").startsWith("file "); sourceComponent: FilePreview { file: root.selected?.data ?? null } }

    Item {
        width: parent.width; height: 26
        readonly property var can: root.target ? [] : root.actions(root.selected)
        component Hint: Row {
            property string text
            property alias keys: caps.keys
            spacing: 8
            Label { height: parent.height; text: parent.text; size: 12; color: Theme.muted }
            Caps { id: caps; anchors.verticalCenter: parent.verticalCenter }
        }
        Hint { height: parent.height; visible: root.target !== null || root.mode !== ""; text: "Back"; keys: ["Esc"] }
        Row {
            anchors.right: parent.right
            height: parent.height
            spacing: 18
            Hint { height: parent.height; visible: parent.parent.can.length > 0; text: parent.parent.can[0]?.title ?? ""; keys: ["Enter"] }
            Hint { height: parent.height; visible: parent.parent.can.length > 1; text: parent.parent.can[1]?.title ?? ""; keys: ["Ctrl", "Enter"] }
            Hint {
                height: parent.height; visible: parent.parent.can.length > 2; text: "More"; keys: ["Ctrl", "K"]
                TapHandler { onTapped: root.more() }
            }
        }
    }
}
