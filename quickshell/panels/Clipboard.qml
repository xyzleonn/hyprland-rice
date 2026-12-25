import Quickshell
import Quickshell.Io
import QtQuick
import qs

Picker {
    id: root
    width: parent?.width ?? 0
    readonly property int panelWidth: 640
    placeholder: "Search the clipboard"
    icon: "󰅌"
    rowHeight: 56
    visibleRows: 8
    empty: query ? "Nothing found." : "Nothing copied yet."
    property var entries: []
    // kept until they are unpinned: { id, text, image, file, pin: true }
    property var pins: []
    readonly property string thumbs: Quickshell.env("XDG_RUNTIME_DIR") + "/rice-clipboard"
    rows: [...pins, ...entries.filter(e => !pins.some(p => !p.image && p.text === e.text))].filter(e => !query || e.text.toLowerCase().includes(query.toLowerCase()))
    heading: (row, i) => !pins.length ? "" : i === 0 && row.pin ? "Pinned" : !row.pin && (i === 0 || rows[i - 1].pin) ? "Copied lately" : ""

    function parse(line) {
        const tab = line.indexOf("\t"), id = line.slice(0, tab), text = line.slice(tab + 1);
        const img = text.match(/^\[\[ binary data (.+) (png|jpe?g|webp|gif|bmp) (\d+x\d+) \]\]$/);
        return { id, text: img ? `Picture ${img[3]}, ${img[1]}` : text, image: img !== null, line };
    }
    // cliphist reads the id from stdin, so nothing copied ever lands in a command line
    function pipe(line, script) { Quickshell.execDetached({ command: ["sh", "-c", `printf '%s' "$RICE_ID" | ${script}`], environment: { RICE_ID: line.split("\t")[0] } }); }

    function pin(e) {
        if (!e || clips.running) return;
        clips.environment = e.pin ? {} : { RICE_ID: e.id };
        clips.command = [Config.scripts + "clips", ...(e.pin ? ["remove", e.id] : ["add"])];
        clips.running = true;
    }
    Process {
        id: clips
        running: true
        command: [Config.scripts + "clips", "list"]
        stdout: StdioCollector { onStreamFinished: { try { root.pins = JSON.parse(text).map(p => Object.assign(p, { pin: true })); } catch (e) {} } }
    }
    field.keysFirst: Item {
        Keys.onPressed: e => { if (e.modifiers & Qt.ControlModifier && e.key === Qt.Key_P) { root.pin(root.selected); e.accepted = true; } }
    }

    onChosen: e => { UI.close(); if (e.pin) UI.run([Config.scripts + "clips", "copy", e.id]); else pipe(e.line, "cliphist decode | wl-copy"); }
    onRemoved: e => {
        if (!e) return;
        if (e.pin) { pin(e); return; }
        entries = entries.filter(x => x.id !== e.id);
        pipe(e.line, "sed 's/$/\\t/' | cliphist delete");
    }

    Process {
        running: true
        command: ["sh", "-c", "cliphist list | head -n 300"]
        stdout: StdioCollector { onStreamFinished: root.entries = text.split("\n").filter(l => l.includes("\t")).map(root.parse) }
    }

    delegate: Item {
        Image {
            id: thumb
            visible: entry.image
            width: visible ? 74 : 0; height: 46
            anchors.verticalCenter: parent.verticalCenter
            source: entry.pin && entry.image ? Wall.url(entry.file) : ""
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(148, 92)
            Process {
                running: entry.image && !entry.pin
                environment: ({ RICE_ID: entry.id, RICE_DIR: root.thumbs })
                command: ["sh", "-c", `umask 077; mkdir -p "$RICE_DIR"; f="$RICE_DIR/$RICE_ID"; [ -s "$f" ] || printf '%s' "$RICE_ID" | cliphist decode > "$f"`]
                onExited: thumb.source = "file://" + root.thumbs + "/" + entry.id
            }
        }
        Label {
            anchors { left: thumb.right; leftMargin: entry.image ? 14 : 0; right: keep.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            text: entry.text.trim(); size: 14; color: current ? Theme.text : Theme.muted
        }
        Button { id: keep; anchors { right: del.left; verticalCenter: parent.verticalCenter } visible: current || !!entry.pin; flat: true; icon: entry.pin ? "󰐃" : "󰐄"; size: 13; implicitHeight: 32; onClicked: root.pin(entry) }
        Button { id: del; anchors { right: parent.right; verticalCenter: parent.verticalCenter } visible: current && !entry.pin; flat: true; icon: "󰩹"; size: 13; implicitHeight: 32; onClicked: root.removed(entry) }
    }
    Item {
        width: parent.width; height: 32
        Label { height: parent.height; text: "Enter copies, Ctrl + P pins, Shift + Delete removes"; size: 12; color: Theme.outline }
        Button {
            property bool sure: false
            anchors.right: parent.right
            flat: true; danger: true; size: 13; implicitHeight: 32
            text: sure ? "Really delete everything?" : "Clear history"
            onClicked: { if (!sure) { sure = true; return; } UI.sh("cliphist wipe; rm -rf -- \"$XDG_RUNTIME_DIR/rice-clipboard\""); root.entries = []; sure = false; }
        }
    }
}
