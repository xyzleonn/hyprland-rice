pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Screen recording. scripts/record films, stopping it is SIGINT, then the file is complete.
// A GIF is a short video that is converted afterwards.
Singleton {
    id: root
    property bool active: false // it films, choosing an area does not count
    property string file: ""
    property int seconds: 0
    property bool gif: false
    readonly property alias converting: convert.running
    readonly property string clock: Media.time(seconds)

    function start(what) {
        if (job.running || (what === "gif" && converting)) return;
        gif = what === "gif";
        UI.close();
        job.environment = { RICE_AUDIO: Config.s.recordAudio ? "1" : "0", RICE_VOICE: Config.s.recordVoice ? "1" : "0" };
        // a moment for the panel to be gone
        job.command = ["sh", "-c", 'sleep 0.35; exec "$@"', "sh", Config.scripts + "record", what, ...(what === "screen" ? [UI.focusedScreen()] : [])];
        job.running = true;
    }
    function stop() { if (job.running) job.signal(2); }
    function toggle() { if (job.running) stop(); else start("screen"); }

    function tell(summary, body) { UI.run(["notify-send", "-a", "Recording", "-i", "media-record", summary, body]); }

    // a GIF stops by itself after half a minute
    Timer { interval: 1000; repeat: true; running: root.active; onTriggered: if (++root.seconds === 30 && root.gif) root.stop() }
    Process {
        id: job
        stdout: SplitParser {
            onRead: line => { if (line.startsWith("recording ")) { root.file = line.slice(10); root.seconds = 0; root.active = true; } }
        }
        stderr: StdioCollector {}
        onExited: code => {
            if (!root.active) return;
            root.active = false;
            // it ends by itself only when something is wrong
            if (root.seconds < 1 && code !== 0) root.tell("The recording failed", "Try it once in a terminal: " + (Config.s.recordVoice ? "gpu-screen-recorder" : "wf-recorder"));
            else if (root.gif) { convert.result = ""; convert.command = [Config.scripts + "record", "togif", root.file]; convert.running = true; }
            else root.tell("Saved", root.file);
        }
    }
    Process {
        id: convert
        property string result: ""
        stdout: SplitParser { onRead: line => convert.result = line }
        stderr: StdioCollector {}
        onExited: code => {
            if (code === 0) root.tell("Saved", result);
            else root.tell("The GIF failed", result ? "The video is at " + result : "Try it again.");
        }
    }
}
