pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// The rice on GitHub, see scripts/rice-backup.
Singleton {
    id: root
    property var state: null // { changed, new, ahead, problem }
    readonly property bool saving: saver.running

    function refresh() { if (!query.running) query.running = true; }
    function save() { if (!saver.running) saver.running = true; }
    Process {
        id: query
        command: [Config.scripts + "rice-backup", "status"]
        stdout: StdioCollector { onStreamFinished: { try { root.state = JSON.parse(text); } catch (e) {} } }
    }
    Process {
        id: saver
        command: [Config.scripts + "rice-backup", "save"]
        stdout: StdioCollector {
            onStreamFinished: {
                let r = { ok: false, text: "scripts/rice-backup does not answer." };
                try { r = JSON.parse(text); } catch (e) {}
                UI.run(["notify-send", "-a", "Rice", "-i", "document-save", r.ok ? "Saved" : "Not saved", r.text]);
                root.refresh();
            }
        }
    }
}
