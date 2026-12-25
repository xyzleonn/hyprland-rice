import QtQuick
import qs

Column {
    id: root
    property var widget
    property bool awake
    width: 288
    spacing: 6
    Component.onCompleted: Notes.refresh()
    readonly property var written: Notes.notes.filter(n => n.text.trim())
    readonly property var note: written.find(n => n.file === widget?.note) ?? written[0] ?? null
    // edit mode: the last changed one, then every note in turn
    readonly property string choice: widget?.note && note?.file === widget.note ? "Always this note" : "Last changed note"
    function turn() {
        const files = ["", ...written.map(n => n.file)];
        Widgets.change(widget.id, { note: files[(files.indexOf(widget.note ?? "") + 1) % files.length] });
    }
    Label { width: parent.width; text: root.note ? Notes.title(root.note) : "No notes yet"; font.bold: true; color: Theme.primary }
    Label {
        width: parent.width
        visible: text !== ""
        // everything after the title
        text: { if (!root.note) return ""; const l = root.note.text.split("\n"); return Notes.styled(l.slice(l.findIndex(x => Notes.plain(x).trim()) + 1).join("\n").trim()); }
        textFormat: Text.StyledText
        size: 13; wrapMode: Text.Wrap; maximumLineCount: 10; lineHeight: 1.15
    }
    TapHandler { onTapped: { if (root.note) Notes.open(root.note.file); Notes.window = true; } }
}
