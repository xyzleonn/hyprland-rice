pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// The to-do list, a Markdown file with "- [ ] text" lines. All other lines stay as they are.
Singleton {
    id: root
    readonly property string path: Config.home + "/.local/share/rice/todo.md"
    property string content: ""
    // there but not readable: never write over it
    property bool locked: false
    readonly property var items: content.split("\n").map(parse).filter(t => t)
    readonly property var open: items.filter(t => !t.done)

    function parse(raw, line) {
        const m = raw.match(/^\s*[-*+] \[([ xX])\]\s+(.*\S)\s*$/);
        return m ? { line: line, raw: raw, done: m[1] !== " ", text: m[2] } : null;
    }
    function refresh() { file.reload(); }
    // on top of what is in the file now, something else may have changed it
    function change(edit) {
        file.reload();
        file.waitForJob();
        if (locked) return;
        const lines = content.split("\n");
        const next = edit(lines);
        if (next === null) return;
        content = next.join("\n");
        file.setText(content);
    }
    function add(text) {
        const task = text.replace(/\s+/g, " ").trim();
        if (!task) return;
        change(lines => {
            while (lines.length && !lines[lines.length - 1].trim()) lines.pop();
            return [...lines, "- [ ] " + task, ""];
        });
    }
    function toggle(item) {
        change(lines => {
            const at = lines[item.line] === item.raw ? item.line : lines.indexOf(item.raw);
            if (at < 0) return null;
            lines[at] = item.raw.replace(/\[[ xX]\]/, item.done ? "[ ]" : "[x]");
            return lines;
        });
    }
    function clearDone() { change(lines => lines.filter((l, i) => !parse(l, i)?.done)); }

    FileView {
        id: file
        path: root.path
        blockLoading: true
        blockWrites: true
        atomicWrites: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { root.locked = false; root.content = text(); }
        onLoadFailed: error => { root.locked = error !== FileViewError.FileNotFound; root.content = ""; }
    }
}
