pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Tells about an event of the calendar a few minutes before it starts, with a button for its video call.
Singleton {
    id: root
    readonly property int before: Config.s.remindBefore
    onBeforeChanged: Events.refreshNext()

    function key(e) { return e.uid + " " + e.start.getTime(); }
    function look() {
        const now = Date.now(), old = Array.from(data.told);
        const due = Events.next.filter(e => !e.allDay && e.start.getTime() > now - 60000 && e.start.getTime() - now <= before * 60000 && !old.includes(key(e)));
        if (!due.length) return;
        data.told = [...old, ...due.map(key)].slice(-50);
        file.writeAdapter();
        for (const e of due) tell(e, Math.max(0, Math.round((e.start.getTime() - now) / 60000)));
    }
    function tell(e, minutes) {
        const when = (minutes ? `In ${minutes} min, ` : "Now, ") + Qt.formatTime(e.start, UI.clockFormat.replace(":ss", ""));
        const link = /^https:\/\//.test(e.link ?? "") ? e.link : "";
        // critical: shows up in focus mode too and waits for a click. The button is answered as long as notify-send waits.
        const say = ["notify-send", "-a", "Calendar", "-u", "critical", "-i", "x-office-calendar", ...(link ? ["-A", "join=Join"] : []), "--", e.title || "Event", [when, link ? "" : e.where.replace(/\n/g, ", ")].filter(x => x).join("  ·  ")];
        if (link) UI.run(["sh", "-c", 'link=$1; shift; [ "$(timeout 2h "$@")" != join ] || exec xdg-open "$link"', "sh", link, ...say]);
        else UI.run(say);
    }
    Connections { target: Events; function onNextChanged() { if (root.before) root.look(); } }
    Timer { interval: 20000; repeat: true; running: root.before > 0; onTriggered: root.look() }
    // it only holds the next two weeks
    Timer { interval: 3600000; repeat: true; running: root.before > 0; onTriggered: Events.refreshNext() }
    // so a restart of the shell does not tell it twice
    FileView {
        id: file
        path: Config.stateDir + "/reminders.json"
        blockLoading: true
        printErrors: false
        JsonAdapter { id: data; property var told: [] }
    }
}
