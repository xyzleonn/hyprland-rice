pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// What takes up disk space, see scripts/cleanup. Looks only when asked.
Singleton {
    id: root
    property var items: [] // { id, size, count, names, note, command }
    property string message: ""
    property bool failed: false
    readonly property bool scanning: query.running
    readonly property bool removing: remover.running

    function scan() { if (!query.running) query.running = true; }
    // names: exactly what was on the screen
    function remove(what, names) {
        if (remover.running) return;
        message = ""; failed = false;
        remover.command = [Config.scripts + "cleanup", "remove", what, ...names];
        remover.running = true;
    }
    // detached: closing the settings must not stop pacman halfway
    function terminal(what, names) {
        UI.run([...(Config.s.terminal || "foot").split(/\s+/), "-e", Config.scripts + "cleanup", "term", what, ...names]);
        failed = false;
        message = "A terminal opened. Scan again when it is done.";
    }
    function size(bytes) {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let n = bytes, i = 0;
        for (; n >= 1024 && i < units.length - 1; i++) n /= 1024;
        return (i ? n.toFixed(1) : n) + " " + units[i];
    }
    Process {
        id: query
        command: [Config.scripts + "cleanup", "scan"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.items = JSON.parse(text).items; }
                catch (e) { root.failed = true; root.message = "scripts/cleanup does not answer."; }
            }
        }
    }
    Process {
        id: remover
        stdout: StdioCollector {
            onStreamFinished: {
                let r = { ok: false, text: "scripts/cleanup does not answer." };
                try { r = JSON.parse(text); } catch (e) {}
                root.failed = !r.ok; root.message = r.text;
                root.scan();
            }
        }
    }
}
