pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// CPU, memory and GPU load. Only runs while a panel or the pet in the bar shows it, or a game is open.
Singleton {
    id: root
    // how many open panels show the values
    property int viewers: 0
    readonly property bool active: viewers > 0 || Game.open
    // The pet is always there, so it does not ask for the GPU unless it runs with it.
    property int pets: 0
    readonly property bool wantsGpu: active || (pets > 0 && Config.s.petSource === "gpu")
    property real cpu: 0
    property real mem: 0
    property real memUsed: 0
    property real memTotal: 0
    property real gpu: -1
    property int gpuTemp: 0
    property real vramUsed: 0
    property real vramTotal: 0
    property real watts: 0
    property string uptime: ""
    property var last: null
    // the last 2 minutes from 0 to 1, for the graphs. The GPU only counts while something asks for it.
    readonly property int kept: 60
    property var cpuPast: []
    property var memPast: []
    property var gpuPast: []
    function add(past, value) { return [...past, value].slice(-kept); }

    Timer {
        interval: 2000; repeat: true; running: root.active || root.pets > 0; triggeredOnStart: true
        onTriggered: { stat.reload(); meminfo.reload(); up.reload(); }
    }
    FileView {
        id: stat; path: "/proc/stat"
        onLoaded: {
            const v = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const total = v.slice(0, 8).reduce((a, b) => a + b, 0), idle = v[3] + v[4];
            if (root.last && total > root.last.total)
                root.cpu = 1 - (idle - root.last.idle) / (total - root.last.total);
            if (root.last) root.cpuPast = root.add(root.cpuPast, root.cpu);
            root.last = { total, idle };
        }
    }
    FileView {
        id: meminfo; path: "/proc/meminfo"
        onLoaded: {
            const kb = k => Number(text().match(new RegExp(k + ":\\s+(\\d+)"))?.[1] ?? 0);
            const total = kb("MemTotal");
            root.memUsed = (total - kb("MemAvailable")) / 1048576;
            root.memTotal = total / 1048576;
            root.mem = root.memUsed * 1048576 / total;
            root.memPast = root.add(root.memPast, root.mem);
        }
    }
    FileView {
        id: up; path: "/proc/uptime"
        onLoaded: {
            const m = Math.floor(Number(text().split(" ")[0]) / 60);
            root.uptime = m >= 1440 ? `${Math.floor(m / 1440)} d ${Math.floor(m / 60) % 24} h` : m >= 60 ? `${Math.floor(m / 60)} h ${m % 60} min` : `${m} min`;
        }
    }
    // One that stays, as starting it every time costs far more than the numbers. stdbuf: every line at once.
    Process {
        running: root.wantsGpu
        command: ["sh", "-c", "command -v nvidia-smi >/dev/null && exec stdbuf -oL nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total,power.draw --format=csv,noheader,nounits --loop=2"]
        stdout: SplitParser {
            onRead: line => {
                const v = line.trim().split(",").map(Number);
                root.gpu = v.length === 5 && !isNaN(v[0]) ? v[0] / 100 : -1;
                if (root.gpu >= 0) root.gpuPast = root.add(root.gpuPast, root.gpu);
                root.gpuTemp = v[1] || 0;
                root.vramUsed = (v[2] || 0) / 1024;
                root.vramTotal = (v[3] || 0) / 1024;
                root.watts = v[4] || 0;
            }
        }
    }
}
