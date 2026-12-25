pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Timers from the launcher: "timer 10m tea". They survive a restart of the shell.
Singleton {
    id: root
    // { id, name, end }, the next one first
    readonly property var list: Array.from(data.list ?? []).filter(t => typeof t?.end === "number").sort((a, b) => a.end - b.end)
    property real now: Date.now()

    function save(timers) { data.list = timers; file.writeAdapter(); }
    function add(seconds, name) {
        now = Date.now();
        save([...list, { id: String(now), name: name || "Timer", end: now + seconds * 1000 }]);
    }
    function remove(id) { save(list.filter(t => t.id !== id)); }
    function more(id, seconds) { save(list.map(t => t.id === id ? Object.assign({}, t, { end: t.end + seconds * 1000 }) : t)); }
    function left(timer) { return Media.time(Math.ceil((timer.end - now) / 1000)); }

    readonly property var units: ({ 3600: "h hr hrs hour hours std stunde stunden", 60: "m min mins minute minutes minuten", 1: "s sec secs second seconds sek sekunde sekunden" })
    function unit(word) { return Number(Object.keys(units).find(k => units[k].split(" ").includes(word.toLowerCase())) ?? 0); }
    // "10", "10m tea", "1h30", "90 s", "1,5 h break": { seconds, name }, null if it is none. A bare number is minutes.
    function parse(text) {
        let rest = text.trim(), seconds = 0, last = 0, m;
        while ((m = rest.match(/^(\d+(?:[.,]\d+)?)\s*([a-z]*)\s*/i))) {
            const known = unit(m[2]);
            // the number belongs to the name: "10m 2 eggs"
            if (last && !known && rest.length > m[1].length) break;
            const size = known || (last ? last / 60 : 60);
            seconds += Number(m[1].replace(",", ".")) * size;
            last = size;
            rest = rest.slice(known ? m[0].length : m[1].length).trim();
            if (!known) break;
        }
        return seconds >= 1 && seconds <= 7 * 86400 ? { seconds: Math.round(seconds), name: rest } : null;
    }
    function length(seconds) {
        const h = Math.floor(seconds / 3600), m = Math.floor(seconds / 60) % 60, s = seconds % 60;
        return [h && `${h} h`, m && `${m} min`, s && `${s} s`].filter(x => x).join(" ");
    }

    Timer {
        interval: 500; repeat: true; triggeredOnStart: true; running: root.list.length > 0
        onTriggered: {
            root.now = Date.now();
            const over = root.list.filter(t => t.end <= root.now);
            if (!over.length) return;
            root.save(root.list.filter(t => t.end > root.now));
            // critical: shows up in focus mode too and waits for a click
            for (const t of over) UI.run(["notify-send", "-a", "Timer", "-u", "critical", "-i", "alarm-symbolic", t.name === "Timer" ? "Time is up" : t.name, "The timer is over."]);
            UI.sh("f=/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga; [ ! -f $f ] || pw-play $f");
        }
    }
    FileView {
        id: file
        path: Config.stateDir + "/timers.json"
        blockLoading: true
        printErrors: false
        JsonAdapter { id: data; property var list: [] }
    }
}
