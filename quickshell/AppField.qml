import Quickshell
import Quickshell.Widgets
import QtQuick

// A command, typed or picked from the installed apps.
Column {
    id: root
    property alias text: field.text
    property alias placeholder: field.placeholder
    property string appName: ""
    signal picked(string cmd, string name)
    spacing: 4

    function quote(w) { return /^[\w@%+=:,.\/-]+$/.test(w) ? w : "'" + w.replace(/'/g, "'\\''") + "'"; }
    function command(app) { return (app.runInTerminal ? "foot " : "") + app.command.map(quote).join(" "); }
    readonly property var matches: {
        const q = field.text.trim().toLowerCase();
        if (!field.input.activeFocus || !q) return [];
        return DesktopEntries.applications.values.filter(a => !a.noDisplay && a.name.toLowerCase().includes(q))
            .sort((a, b) => a.name.toLowerCase().indexOf(q) - b.name.toLowerCase().indexOf(q) || a.name.localeCompare(b.name)).slice(0, 5);
    }
    Field {
        id: field
        width: root.width
        onAccepted: { root.picked(text.trim(), text.trim().split(/\s/)[0].split("/").pop()); input.focus = false; }
    }
    Repeater {
        model: root.matches
        Rectangle {
            id: hit
            required property var modelData
            width: root.width; height: 34; radius: Theme.radiusSmall
            color: area.containsMouse ? Theme.cardHover : Theme.card
            IconImage { id: ico; x: 10; implicitSize: 20; anchors.verticalCenter: parent.verticalCenter; source: Quickshell.iconPath(hit.modelData.icon, "application-x-executable") }
            Label { anchors { left: ico.right; leftMargin: 10; right: parent.right; verticalCenter: parent.verticalCenter } text: hit.modelData.name; size: 13 }
            MouseArea {
                id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                // before the field loses focus and the list goes away
                onPressed: { const r = root, f = field, c = r.command(hit.modelData), n = hit.modelData.name; f.text = c; f.input.focus = false; r.picked(c, n); }
            }
        }
    }
}
