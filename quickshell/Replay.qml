pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

// The last seconds of a game as a clip, saved after the moment. scripts/replay runs gpu-screen-recorder,
// which keeps them in memory. It films the monitor the game is on.
Singleton {
    id: root
    readonly property string mode: Config.s.replay
    readonly property bool running: job.running
    // the program is not installed
    property bool missing: false
    // it ended by itself, so it does not try again and again
    property bool failed: false
    readonly property bool wanted: mode === "always" || mode === "games" && Game.open
    readonly property string output: {
        const w = Game.open ? ToplevelManager.toplevels.values.find(t => Game.isGame(t.appId)) : null;
        return w?.screens[0]?.name ?? UI.primaryScreen?.name ?? "";
    }
    readonly property string state: missing ? "Install gpu-screen-recorder first: sudo pacman -S gpu-screen-recorder" : running ? "Running right now, on " + job.monitor + "."
        : failed ? "It did not start. Try it once in a terminal: gpu-screen-recorder -w " + output + " -f 60 -o test.mp4" : mode === "off" ? "Off." : "Starts with the next game."

    function save() {
        if (job.running) job.signal(10); // SIGUSR1
        else tell("No clip", mode === "off" ? "Switch clips on under Settings > Recording & clips." : missing || failed ? state : "The last seconds are only kept while a game is open.");
    }
    function tell(title, body) { UI.run(["notify-send", "-a", "Clip", "-i", "media-record", "-h", "boolean:rice-asked:true", title, body]); }

    // a change ends it, onExited starts it again with the new values
    readonly property string how: [output, Config.s.replaySeconds, Config.s.recordAudio, Config.s.recordVoice].join(" ")
    onHowChanged: settle.restart()
    onWantedChanged: { failed = false; settle.restart(); }
    Component.onCompleted: settle.restart()
    // games often close one window before they open the next
    Timer { id: settle; interval: 2500; onTriggered: root.apply() }
    function apply() {
        if (job.running) {
            if (!wanted || job.how !== how) { job.asked = true; job.signal(2); }
            return;
        }
        if (!wanted || failed || !output) return;
        job.how = how; job.monitor = output; job.asked = false;
        job.environment = { RICE_AUDIO: Config.s.recordAudio ? "1" : "0", RICE_VOICE: Config.s.recordVoice ? "1" : "0" };
        job.command = [Config.scripts + "replay", "run", output, String(Config.s.replaySeconds)];
        job.running = true;
    }
    Process {
        id: job
        property string how: ""
        property string monitor: ""
        property bool asked: false
        stdout: SplitParser {}
        stderr: SplitParser {}
        onExited: code => {
            root.missing = code === 127;
            if (!asked) { root.failed = true; return; }
            settle.restart();
        }
    }
    // installed meanwhile
    function again() { if (!job.running) { failed = false; apply(); } }
}
