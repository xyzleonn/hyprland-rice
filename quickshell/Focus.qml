pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "FocusStats.js" as FocusStats

// Focus mode: rounds with breaks in between, mutes notifications while working and counts the time.
// The statistics and a running session are on disk, so both survive a restart of the shell.
Singleton {
    id: root
    // true for the whole session, in a break too
    property bool running: false
    property bool onBreak: false
    readonly property bool working: running && !onBreak
    property int round: 1
    readonly property int rounds: Math.max(1, Config.s.focusRounds)
    property real endsAt: 0
    property int left: 0
    property bool dndBefore: false
    // seconds: of this phase, of a round, and of this phase already counted
    property int length: 0
    property int workLength: 0
    property real counted: 0
    readonly property string clock: Math.floor(left / 60) + ":" + String(left % 60).padStart(2, "0")

    // ---- statistics, in minutes ----
    property string day: FocusStats.key(new Date())
    readonly property int today: Math.floor(FocusStats.at(data.days, day))
    readonly property int week: Math.floor(FocusStats.week(data.days, day))
    readonly property var last7: FocusStats.last7(data.days, day)
    readonly property int streak: FocusStats.streak(data.days, day)
    function text(minutes) { return FocusStats.text(minutes); }

    function start(minutes) {
        credit();
        // during a session DND is ours, except in a break
        if (!running || onBreak) dndBefore = Notifs.dnd;
        round = 1;
        workLength = Math.round(minutes * 60);
        running = true;
        phase(false, workLength);
    }
    function stop() {
        if (!running) return;
        credit();
        // in a break DND is already back, and may have been changed by hand
        if (!onBreak) Notifs.dnd = dndBefore;
        running = false;
        onBreak = false;
        left = 0;
        save();
    }
    function toggle() { running ? stop() : start(Config.s.focusMinutes); }
    // ends this phase now, the time worked counts
    function skip() { if (running) next(); }

    function phase(rest, seconds) {
        onBreak = rest;
        length = seconds;
        counted = 0;
        endsAt = Date.now() + seconds * 1000;
        left = seconds;
        Notifs.dnd = rest ? dndBefore : true;
        save();
    }
    function next() {
        credit();
        if (onBreak) {
            // what was chosen in the break comes back later
            dndBefore = Notifs.dnd;
            round++;
            // before DND is on again, and critical as notify-send may arrive after that
            tell("Back to work", `Round ${round} of ${Math.max(round, rounds)}.`, true);
            phase(false, workLength);
        } else if (round >= rounds) {
            stop();
            tell("Focus time is over", "Take a short break.");
        } else if (Config.s.breakMinutes > 0) {
            phase(true, Config.s.breakMinutes * 60);
            tell("Break time", `${Config.s.breakMinutes} min, then round ${round + 1} of ${rounds}.`);
        } else {
            round++;
            phase(false, workLength);
        }
    }
    function tell(title, body, critical) {
        if (critical) UI.run(["notify-send", "-a", "Desktop", "-u", "critical", "-i", "alarm-symbolic", title, body]);
        else Notifs.send(title, body, "alarm-symbolic");
        UI.sh("f=/usr/share/sounds/freedesktop/stereo/complete.oga; [ ! -f $f ] || pw-play $f");
    }

    // adds what was worked since the last time, save() writes it
    function credit() {
        if (!working) return;
        const done = FocusStats.worked(length, endsAt, Date.now());
        if (done <= counted) return;
        day = FocusStats.key(new Date());
        data.days = FocusStats.add(data.days, day, (done - counted) / 60);
        counted = done;
    }
    // one write for both, so nothing is counted twice
    function save() {
        data.now = running ? { endsAt: endsAt, length: length, workLength: workLength, round: round, onBreak: onBreak, dndBefore: dndBefore, counted: counted } : {};
        file.writeAdapter();
    }
    function tick() {
        const late = Date.now() - endsAt;
        // the computer slept through it: nobody is at it any more
        if (late > 600000) { stop(); return; }
        left = Math.max(0, Math.ceil(-late / 1000));
        if (left === 0) next();
        // at least once a minute, so a crash loses little
        else if (working && FocusStats.worked(length, endsAt, Date.now()) - counted >= 60) { credit(); save(); }
    }
    // the session from before a restart, dropped if its phase ended more than 10 minutes ago
    function restore(saved) {
        if (running || !(saved?.endsAt > 0 && saved.length > 0)) return;
        if (Date.now() - saved.endsAt > 600000) { save(); return; }
        endsAt = saved.endsAt;
        length = saved.length;
        workLength = saved.workLength || Config.s.focusMinutes * 60;
        round = saved.round || 1;
        onBreak = saved.onBreak === true;
        dndBefore = saved.dndBefore === true;
        counted = saved.counted || 0;
        left = Math.max(0, Math.ceil((endsAt - Date.now()) / 1000));
        Notifs.dnd = onBreak ? dndBefore : true;
        running = true;
    }

    Timer { interval: 500; repeat: true; running: root.running; onTriggered: root.tick() }
    // for the statistics after midnight
    Timer { interval: 60000; repeat: true; running: true; onTriggered: root.day = FocusStats.key(new Date()) }
    FileView {
        id: file
        path: Config.stateDir + "/focus.json"
        blockLoading: true
        printErrors: false
        onLoaded: root.restore(data.now)
        JsonAdapter {
            id: data
            property var days: ({})
            property var now: ({})
        }
    }
}
