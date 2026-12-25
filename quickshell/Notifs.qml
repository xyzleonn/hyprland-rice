pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick

// Notification server: popups for new ones, the rest waits in the dashboard.
// "Remind me later" keeps one on disk and sends it again when it is due.
Singleton {
    id: root
    property bool dnd: false
    property var toasts: []
    readonly property int most: 100
    readonly property var all: server.trackedNotifications.values.slice().reverse()
    readonly property int count: server.trackedNotifications.values.length

    // the app names, the one with the newest notification first
    readonly property var apps: [...new Set(all.map(n => n.appName))]
    // { id, time, app, icon, summary, body, critical }, the next one first
    readonly property var snoozed: Array.from(store.list ?? []).filter(r => typeof r?.time === "number").sort((a, b) => a.time - b.time)

    function muted(app) { return Array.from(Config.s.mutedApps).includes(app); }
    function mute(app) {
        if (!app || muted(app)) return;
        Config.set("mutedApps", [...Config.s.mutedApps, app]);
        toasts = toasts.filter(t => t.appName !== app || t.urgency === NotificationUrgency.Critical);
    }
    function unmute(app) { Config.set("mutedApps", Array.from(Config.s.mutedApps).filter(a => a !== app)); }

    function keep(list) { store.list = list; file.writeAdapter(); }
    function snooze(n, time) {
        // a picture that only lived in the notification is gone later, a file is still there
        const image = n.image.replace(/^image:\/\/icon\//, ""), path = /^image:/.test(image) ? "" : image;
        keep([...snoozed, { id: Date.now() + "-" + n.id, time: time, app: n.appName, icon: path || n.appIcon || n.desktopEntry,
            summary: n.summary, body: n.body, critical: n.urgency === NotificationUrgency.Critical }]);
        n.dismiss();
    }
    function cancel(id) { keep(snoozed.filter(r => r.id !== id)); }
    function tomorrow(hour) {
        const d = new Date();
        d.setDate(d.getDate() + 1);
        return d.setHours(hour, 0, 0, 0);
    }
    function when(time) {
        const d = new Date(time), clock = Qt.formatTime(d, Config.s.clock24 ? "HH:mm" : "h:mm AP");
        const days = Math.round((new Date(time).setHours(0, 0, 0, 0) - new Date().setHours(0, 0, 0, 0)) / 86400000);
        return days <= 0 ? clock : days === 1 ? "Tomorrow " + clock : Qt.formatDate(d, "ddd d MMM") + " " + clock;
    }
    function wake() {
        const now = Date.now(), due = snoozed.filter(r => r.time <= now);
        if (!due.length) return;
        keep(snoozed.filter(r => r.time > now));
        // the hint lets it through even if the app is muted: it was asked for
        // notify-send reads backslashes in the body as escapes
        for (const r of due) UI.run(["notify-send", "-a", String(r.app ?? ""), "-h", "boolean:rice-reminder:true", "-u", r.critical ? "critical" : "normal",
            ...(r.icon ? ["-i", String(r.icon)] : []), "--", String(r.summary ?? ""), String(r.body ?? "").replace(/\\/g, "\\\\")]);
    }
    // not right at the start: the server below has to be there first
    Timer { interval: 2000; repeat: true; running: root.snoozed.length > 0; onTriggered: root.wake() }
    FileView {
        id: file
        path: Config.stateDir + "/snoozed.json"
        blockLoading: true
        printErrors: false
        JsonAdapter { id: store; property var list: [] }
    }

    function hide(n) {
        toasts = toasts.filter(t => t !== n);
        if (n?.transient) n.dismiss();
    }
    function clear() {
        toasts = [];
        for (const n of server.trackedNotifications.values.slice()) n.dismiss();
    }
    // ---- what came in during a game or focus time ----
    readonly property string away: Game.running ? "game" : Focus.running && !Focus.onBreak ? "focus" : ""
    property var missed: []
    onAwayChanged: {
        if (away) { back.stop(); if (!back.reason) missed = []; back.reason = away; }
        else back.restart();
    }
    // a moment later, focus mode has given back "do not disturb" by then
    Timer {
        id: back
        property string reason: ""
        interval: 1500
        onTriggered: { const r = reason; reason = ""; root.recap(r); }
    }
    function recap(reason) {
        // without the ones that are gone again
        const list = missed.filter(n => all.includes(n)), counts = new Map();
        missed = [];
        if (!list.length || dnd || !Config.s.missedSummary) return;
        for (const n of list) counts.set(n.appName || "Other", (counts.get(n.appName || "Other") ?? 0) + 1);
        const names = [...counts].sort((a, b) => b[1] - a[1]).map(c => c[0] + (c[1] > 1 ? " " + c[1] : "")), text = names.slice(0, 4).join(", ") + (names.length > 4 ? " and more" : "");
        const title = `${list.length} missed ${reason === "game" ? "while you played" : "during focus time"}`;
        // transient: it is not one more on the list
        UI.run(["sh", "-c", '[ "$(timeout 5m "$@")" != show ] || qs ipc call ui open notifications', "sh", "notify-send", "-e", "-a", "Missed", "-i", "preferences-system-notifications", "-A", "show=Show", "--", title, text]);
    }
    function send(title, body, icon) { UI.run(["notify-send", "-a", "Desktop", "-i", icon || "dialog-information", title, body || ""]); }

    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: n => {
            n.tracked = true;
            // the oldest go, so they do not pile up for weeks
            for (const old of server.trackedNotifications.values.slice(0, -root.most)) old.expire();
            n.closed.connect(() => root.toasts = root.toasts.filter(t => t !== n));
            // rice-asked: the answer to something you just did
            const muted = root.muted(n.appName) && !n.hints["rice-reminder"];
            const quiet = !n.hints["rice-asked"] && (root.dnd || Game.running || muted);
            if (!quiet || n.urgency === NotificationUrgency.Critical)
                root.toasts = [n, ...root.toasts].slice(0, 5);
            else if (root.away && !muted && !n.transient) root.missed = [...root.missed, n];
        }
    }
}
