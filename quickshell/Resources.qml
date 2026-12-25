pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// What only the resources panel shows: threads, temperature, network, disks and programs.
// scripts/resources measures it, and only runs while the panel is open.
Singleton {
    id: root
    property int viewers: 0
    property var cores: []
    property var temp: null
    property real down: 0
    property real up: 0
    property var downPast: []
    property var disks: []
    property var apps: ({ cpu: [], mem: [] })

    function size(bytes) {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (bytes >= 1000 && i < 4) { bytes /= 1024; i++; }
        return (i > 1 && bytes < 10 ? bytes.toFixed(1) : Math.round(bytes)) + " " + units[i];
    }

    Process {
        command: [Config.scripts + "resources"]
        running: root.viewers > 0
        onRunningChanged: if (running) root.downPast = []
        stdout: SplitParser {
            onRead: line => {
                const v = JSON.parse(line);
                root.cores = v.cores; root.temp = v.temp;
                root.down = v.down; root.up = v.up;
                root.downPast = Stats.add(root.downPast, v.down);
                root.disks = v.disks; root.apps = v.apps;
            }
        }
    }
}
