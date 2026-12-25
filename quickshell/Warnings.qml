pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "WarningRules.js" as Rules

// Tells about a full disk, a hot CPU or GPU and rain that is coming. Every minute, the rules are in WarningRules.js.
Singleton {
    id: root
    property var cpu: ({ count: 0, told: false })
    property var gpu: ({ count: 0, told: false })
    property real askedGpu: 0

    function say(app, urgency, icon, title, body) { UI.run(["notify-send", "-a", app, "-u", urgency, "-i", icon, "--", title, body.replace(/\\/g, "\\\\")]); }

    function look() {
        if ((Config.s.warnDisk || Config.s.warnHeat) && !check.running) check.running = true;
        if (Config.s.warnHeat) lookGpu();
        else { cpu = { count: 0, told: false }; gpu = { count: 0, told: false }; }
        if (Config.s.warnRain) lookRain();
    }
    function disks(list) {
        const r = Rules.full(list, data.disks, Config.s.warnDiskAt, Date.now());
        if (JSON.stringify(r.told) !== JSON.stringify(data.disks)) { data.disks = r.told; file.writeAdapter(); }
        for (const d of r.warn) say("Computer", "normal", "drive-harddisk", "Disk " + d.name + " is " + d.percent + " % full", Resources.size(d.free) + " free. Have a look at Settings > Clean up.");
    }
    function hot(state, temp, limit, part) {
        const next = Rules.heat(state, temp, limit);
        if (next.warn) say("Computer", "critical", "dialog-warning", "The " + part + " is hot", temp + " °C for a while now. Look at the fans and what is running.");
        return next;
    }
    // Stats measures it anyway while something shows it, else it is asked every 2 minutes.
    function lookGpu() {
        if (Stats.wantsGpu) gpu = hot(gpu, Stats.gpuTemp || null, Config.s.warnGpuAt, "GPU");
        else if (!smi.running && Date.now() - askedGpu > 115000) { askedGpu = Date.now(); smi.running = true; }
    }
    function lookRain() {
        const now = Date.now(), age = now - Weather.updated;
        if (!Weather.configured || !Weather.data || age > 2 * 3600000 || now - data.rain < 6 * 3600000) return;
        const r = Rules.rain(Weather.data, age);
        if (!r) return;
        data.rain = now;
        file.writeAdapter();
        say("Weather", "normal", "weather-showers", r.kind + " around " + Qt.formatTime(new Date("2000-01-01T" + r.time), UI.clockFormat.replace(":ss", "")), r.chance + " % likely in " + Config.s.placeName + ".");
    }

    Timer { interval: 60000; repeat: true; running: Config.s.warnDisk || Config.s.warnHeat || Config.s.warnRain; onTriggered: root.look() }
    Process {
        id: check
        command: [Config.scripts + "resources", "check"]
        stdout: StdioCollector {
            onStreamFinished: {
                let v;
                try { v = JSON.parse(text); } catch (e) { return; }
                if (Config.s.warnDisk) root.disks(v.disks);
                if (Config.s.warnHeat) root.cpu = root.hot(root.cpu, v.temp, Config.s.warnCpuAt, "CPU");
            }
        }
    }
    Process {
        id: smi
        command: ["sh", "-c", "command -v nvidia-smi >/dev/null && exec nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits"]
        stdout: StdioCollector {
            // one line per card, the hottest counts
            onStreamFinished: {
                if (!Config.s.warnHeat) return;
                const t = Math.max(0, ...text.split("\n").map(Number).filter(n => n > 0));
                root.gpu = root.hot(root.gpu, t || null, Config.s.warnGpuAt, "GPU");
            }
        }
    }
    // so a restart of the shell does not tell it twice
    FileView {
        id: file
        path: Config.stateDir + "/warnings.json"
        blockLoading: true
        printErrors: false
        JsonAdapter { id: data; property var disks: ({}); property real rain: 0 }
    }
}
