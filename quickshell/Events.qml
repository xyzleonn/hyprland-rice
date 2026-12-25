pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// The calendar behind the clock and in its own window. Both show this month, day and list, so they are
// always the same. scripts/calendar reads and writes the events.
Singleton {
    id: root
    readonly property var en: Qt.locale("en_GB")
    property bool window: false
    property date month: new Date()   // any day in the month on show
    property date day: new Date()
    property var events: []           // { uid, title, where, start, end, allDay, repeat, own, calendar, holiday, note }, dates as Date
    property var problems: []
    property var links: []            // { id, name, problem }
    property string error: ""         // of the last change
    property bool saving: false
    signal saved()

    // the grid: six weeks from the Monday of the first row
    readonly property date first: new Date(month.getFullYear(), month.getMonth(), 1 - (new Date(month.getFullYear(), month.getMonth(), 1).getDay() + 6) % 7)
    readonly property var grid: Array.from({ length: 42 }, (_, i) => new Date(first.getFullYear(), first.getMonth(), first.getDate() + i))
    readonly property var byDay: {
        const out = {};
        for (const d of grid) {
            const from = d.getTime(), to = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1).getTime();
            const found = events.filter(e => e.start.getTime() < to && (e.end.getTime() > from || e.start.getTime() >= from));
            if (found.length) out[key(d)] = found;
        }
        return out;
    }
    readonly property var today: on(day)
    onFirstChanged: refresh()

    function key(d) { return Qt.formatDate(d, "yyyy-MM-dd"); }
    function on(d) { return byDay[key(d)] ?? []; }
    function same(a, b) { return a.toDateString() === b.toDateString(); }
    function move(n) { month = new Date(month.getFullYear(), month.getMonth() + n, 1); }
    function pick(d) { day = d; if (d.getMonth() !== month.getMonth() || d.getFullYear() !== month.getFullYear()) month = d; }
    function now() { pick(new Date()); }
    // "18:00 – 19:30", with the day when it ends or began on another one
    function span(e, d) {
        if (e.allDay) return "All day";
        const t = x => Qt.formatTime(x, "HH:mm");
        const from = same(e.start, d) ? t(e.start) : en.toString(e.start, "d MMM ") + t(e.start);
        if (e.end.getTime() === e.start.getTime()) return from;
        return from + " – " + (same(e.end, d) ? t(e.end) : en.toString(e.end, "d MMM ") + t(e.end));
    }

    // a new event at the next full hour of today, or at noon
    function blank(d) {
        const n = new Date(), h = same(d, n) ? Math.min(22, n.getHours() + 1) : 12;
        const at = x => new Date(d.getFullYear(), d.getMonth(), d.getDate(), x);
        return { uid: "", title: "", where: "", start: at(h), end: at(h + 1), allDay: false, repeat: "", own: true, calendar: "", holiday: false, note: "" };
    }
    // opens the window with this event in the form
    property var draft: null
    function edit(event) { UI.close(); window = true; draft = event; }

    function toggle() { window = !window; }
    // the next two weeks for the desktop, whatever month is on show
    property int watchers: 0
    property var next: []
    function refreshNext() {
        if (!watchers && !Config.s.remindBefore) return;
        if (soon.running) { soon.again = true; return; }
        const n = new Date();
        soon.command = [Config.scripts + "calendar", "list", key(n), key(new Date(n.getFullYear(), n.getMonth(), n.getDate() + 14))];
        soon.running = true;
    }
    function refresh() {
        refreshNext();
        if (reader.running) { reader.again = true; return; }
        reader.command = [Config.scripts + "calendar", "list", key(grid[0]), key(new Date(first.getFullYear(), first.getMonth(), first.getDate() + 42))];
        reader.running = true;
    }
    function online() { if (!fetcher.running) fetcher.running = true; }

    // ---- changes, one at a time ----
    function run(args, data) {
        if (saving) return;
        error = "";
        saving = true;
        job.data = data ? JSON.stringify(data) : "";
        job.command = [Config.scripts + "calendar", ...args];
        job.running = true;
    }
    function save(event) { run(["save"], event); }
    function remove(uid) { run(["delete", uid]); }
    function addLink(name, url) { run(["link-add"], { name: name, url: url }); }
    function removeLink(id) { run(["link-remove", id]); }

    Process {
        id: job
        property string data
        stdinEnabled: true
        stderr: StdioCollector { id: problem }
        onStarted: { write(data); data = ""; stdinEnabled = false; }
        onExited: code => {
            stdinEnabled = true;
            root.saving = false;
            if (code !== 0) root.error = problem.text.trim().split("\n").pop() || "The change did not work.";
            root.refresh();
            lister.running = true;
            if (code === 0) root.saved();
        }
    }
    Process {
        id: reader
        property bool again: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (reader.again) return; // for another month already
                let r;
                try { r = JSON.parse(text); } catch (e) { root.problems = ["scripts/calendar does not answer."]; return; }
                root.events = r.events.map(e => Object.assign(e, { start: new Date(e.start), end: new Date(e.end) }));
                root.problems = r.problems;
            }
        }
        onExited: if (again) { again = false; Qt.callLater(root.refresh); }
    }
    Process {
        id: soon
        property bool again: false
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.next = JSON.parse(text).events.map(e => Object.assign(e, { start: new Date(e.start), end: new Date(e.end) })).sort((a, b) => a.start - b.start); } catch (e) {}
            }
        }
        onExited: if (again) { again = false; Qt.callLater(root.refreshNext); }
    }
    Process {
        id: lister
        command: [Config.scripts + "calendar", "links"]
        stdout: StdioCollector { onStreamFinished: { try { root.links = JSON.parse(text); } catch (e) {} } }
    }
    Process {
        id: fetcher
        command: [Config.scripts + "calendar", "refresh"]
        onExited: { root.refresh(); lister.running = true; }
    }
    Timer { interval: 15 * 60000; repeat: true; running: root.links.length > 0; onTriggered: root.online() }
    // another program changed the file
    FileView { path: Config.home + "/Documents/Calendar/calendar.ics"; watchChanges: true; printErrors: false; onFileChanged: { reload(); root.refresh(); } }
    Component.onCompleted: { refresh(); lister.running = true; online(); }

    LazyLoader { active: root.window; CalendarWindow {} }
}
