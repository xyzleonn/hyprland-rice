pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "NoteText.js" as NoteText

// Notes: one text file each in ~/Documents/Notes, the first line is the title.
// Formats are Markdown signs in the file, NoteText.js reads and writes them.
// The window is NotesWindow.qml, scripts/notes lists the files and trashes them.
Singleton {
    id: root
    readonly property string dir: Config.home + "/Documents/Notes/"
    property bool window: false
    property var notes: []       // { file, text, changed }, the last changed one first
    property string current: ""  // file name
    property string text: ""     // what the editor shows
    property string problem: ""
    readonly property bool dirty: later.running || problem !== ""
    signal loaded()              // the editor has to take over `text`

    function title(note) { return plain(note.text).split("\n").find(l => l.trim())?.trim() ?? "New note"; }
    function plain(text) { return NoteText.plain(text); }
    function styled(text) { return NoteText.styled(text); }
    function toggle() { window = !window; }
    function refresh() { if (!lister.running) { lister.stale = false; lister.running = true; } }

    function open(file) {
        flush();
        if (problem) return; // do not lose what could not be saved
        current = file;
        text = notes.find(n => n.file === file)?.text ?? "";
        loaded();
    }
    // It becomes a file with the first letter.
    function create() {
        flush(); // first, or the note being written still counts as empty
        if (problem) return;
        const empty = notes.find(n => n.text === "");
        if (empty) return open(empty.file);
        const now = new Date();
        const file = Qt.formatDateTime(now, "yyyy-MM-dd HHmmss zzz") + ".txt";
        lister.stale = true;
        notes = [{ file: file, text: "", changed: now.getTime() }, ...notes];
        open(file);
    }
    function edit(value) {
        if (value === text) return;
        text = value;
        lister.stale = true;
        later.restart();
    }
    function flush() {
        if (!dirty || !current) return;
        later.stop();
        problem = "";
        writer.path = dir + current;
        writer.setText(text);
        if (problem) return;
        notes = [{ file: current, text: text, changed: Date.now() }, ...notes.filter(n => n.file !== current)];
    }
    function remove() {
        if (!current) return;
        flush();
        if (problem) return;
        trash.file = current;
        trash.exec([Config.scripts + "notes", "trash", current]);
    }
    function gone(file) {
        lister.stale = true;
        const at = notes.findIndex(n => n.file === file);
        notes = notes.filter(n => n.file !== file);
        if (current === file) { current = ""; open(notes[Math.min(at, notes.length - 1)]?.file ?? ""); }
    }

    onWindowChanged: if (window) refresh(); else flush();
    Component.onDestruction: flush()

    Timer { id: later; interval: 400; onTriggered: root.flush() }
    FileView {
        id: writer
        preload: false
        blockWrites: true
        printErrors: false
        onSaveFailed: root.problem = "Could not save"
    }
    Process {
        id: lister
        property bool stale: false // something changed here while it was reading
        command: [Config.scripts + "notes", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (lister.stale || root.dirty) return;
                let found;
                try { found = JSON.parse(text); } catch (e) { return; }
                // a new note without a letter is not a file yet
                const blank = root.notes.find(n => n.file === root.current && n.text === "" && !found.some(f => f.file === n.file));
                root.notes = blank ? [blank, ...found] : found;
                const now = root.notes.find(n => n.file === root.current);
                if (now && now.text === root.text) return;
                root.current = "";
                root.open(now?.file ?? root.notes[0]?.file ?? "");
            }
        }
    }
    Process {
        id: trash
        property string file
        // one that was never written has no file to move
        onExited: code => {
            const note = root.notes.find(n => n.file === file);
            if (code === 0 || note?.text === "") root.gone(file);
            else root.refresh();
        }
    }

    LazyLoader { active: root.window; NotesWindow {} }
}
