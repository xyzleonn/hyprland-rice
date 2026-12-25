pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Waiting updates, looked up every three hours and on Refresh. scripts/updates does the work.
Singleton {
    id: root
    property var repo: []
    property var aur: []
    property string problem: ""
    // Arch news since the last full upgrade: { title, link, date, manual }
    property var news: []
    property string newsProblem: ""
    readonly property int count: repo.length + aur.length
    readonly property bool checking: query.running

    function refresh() { if (!query.running) query.running = true; }
    function run() {
        UI.close();
        UI.run([...(Config.s.terminal || "foot").split(/\s+/), "-e", Config.scripts + "updates", "run"]);
        // it takes a while, so look again later
        later.restart();
    }
    // one notification for each news that needs manual steps
    function tell() {
        const old = Array.from(data.told), fresh = news.filter(n => n.manual && !old.includes(n.link));
        if (!fresh.length) return;
        data.told = [...old, ...fresh.map(n => n.link)].slice(-50);
        file.writeAdapter();
        for (const n of fresh) UI.run(["notify-send", "-a", "Updates", "-i", "dialog-warning", "--", "Arch news: needs manual steps",
            (n.title + "  ·  see Settings > System").replace(/\\/g, "\\\\")]);
    }
    FileView {
        id: file
        path: Config.stateDir + "/news.json"
        blockLoading: true
        printErrors: false
        JsonAdapter { id: data; property var told: [] }
    }
    Timer { id: later; interval: 10 * 60000; onTriggered: root.refresh() }
    Timer { interval: 3 * 3600000; repeat: true; running: Config.s.updatesCheck; onTriggered: root.refresh() }
    // not in the middle of logging in
    Timer { interval: 45000; running: Config.s.updatesCheck; onTriggered: root.refresh() }
    Process {
        id: query
        command: [Config.scripts + "updates", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text);
                    root.repo = r.repo; root.aur = r.aur; root.problem = r.problem;
                    root.news = r.news ?? []; root.newsProblem = r.newsProblem ?? "";
                    root.tell();
                } catch (e) { root.problem = "scripts/updates does not answer."; }
            }
        }
    }
}
