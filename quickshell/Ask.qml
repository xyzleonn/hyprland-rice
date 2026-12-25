pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Questions to Claude, from the launcher or Super + I. scripts/ask does the talking, panels/Ask.qml shows it.
// The text marked with the mouse is offered, it only goes along when you say so.
Singleton {
    id: root
    property bool available: false
    // { me, text, marked } and the answers { me: false, text }
    property var turns: []
    property string answer: ""
    property string error: ""
    property string marked: ""
    property bool along: false
    readonly property bool busy: job.running
    readonly property var tasks: [
        { name: "Translate", words: "language english", icon: "󰗊", text: "Translate the marked text into English. If it is English already, translate it into the language of the locale " + Qt.locale().name + "." },
        { name: "Shorten", words: "summary summarize", icon: "󰦨", text: "Sum up the marked text in a few sentences, in its own language." },
        { name: "Explain", words: "what means", icon: "󰋗", text: "Explain the marked text in simple words, in its own language." },
        { name: "Correct", words: "spelling grammar", icon: "󰓆", text: "Correct spelling and grammar of the marked text. Keep language, tone and format." }
    ]

    function open() { UI.open("ask", UI.focusedScreen()); }
    function toggle() { if (UI.panel === "ask") UI.close(); else { look(null); open(); } }
    // reads the marked text, `task` is then asked right away
    function look(task) { reader.task = task; reader.running = false; reader.running = true; }
    function start(task) { clear(); look(task); open(); }
    function ask(text) {
        const question = text.trim();
        if (!question || busy) return;
        turns = [...turns, { me: true, text: question, marked: along ? marked : "" }];
        marked = ""; along = false; answer = ""; error = "";
        job.data = JSON.stringify({ model: Config.s.askModel, turns });
        job.running = true;
    }
    function stop() { if (job.running) job.running = false; }
    function clear() { stop(); turns = []; answer = ""; error = ""; marked = ""; along = false; }

    Process {
        id: reader
        property var task: null
        // cut, so a whole book is not sent by accident
        command: ["sh", "-c", "timeout 1 wl-paste --primary --no-newline --type text 2>/dev/null | head -c 20000"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.marked = text.trim();
                root.along = false;
                const task = reader.task;
                reader.task = null;
                if (!task) return;
                if (root.marked) { root.along = true; root.ask(task.text); }
                else root.error = "No text is marked. Mark some with the mouse first.";
            }
        }
    }
    Process {
        id: job
        property string data
        stdinEnabled: true
        command: [Config.scripts + "ask"]
        onStarted: { write(data); data = ""; stdinEnabled = false; }
        stdout: SplitParser {
            onRead: line => {
                let a;
                try { a = JSON.parse(line); } catch (e) { return; }
                if (a.text) root.answer += a.text;
                if (a.error) root.error = a.error;
            }
        }
        onExited: {
            stdinEnabled = true;
            if (root.answer) root.turns = [...root.turns, { me: false, text: root.answer }];
            root.answer = "";
        }
    }
    Process {
        running: true
        command: [Config.scripts + "ask", "check"]
        stdout: StdioCollector { onStreamFinished: root.available = text.trim() === "yes" }
    }
}
