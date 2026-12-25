import Quickshell
import Quickshell.Wayland
import QtQuick

// Click, then press the new keys. While it listens Hyprland hands over all
// keys, also those that are taken.
Rectangle {
    id: root
    property string keys: ""
    property string bindId: ""
    property var shown: KeyMap.caps(keys)
    property string note: ""
    readonly property bool listening: activeFocus && armed
    property bool armed: false
    signal picked(string keys)

    function start() { note = ""; armed = true; forceActiveFocus(); }
    function stop() { armed = false; }
    onActiveFocusChanged: if (!activeFocus) stop()

    implicitWidth: Math.max(130, row.implicitWidth + 24)
    implicitHeight: 32
    radius: Theme.radiusSmall
    color: listening ? Theme.alpha(Theme.primary, 0.25) : area.containsMouse ? Theme.cardHover : Theme.card
    border { width: listening ? 2 : 0; color: Theme.primary }

    ShortcutInhibitor { window: root.QsWindow.window; enabled: root.listening }

    Keys.onPressed: e => {
        if (!armed) return;
        e.accepted = true;
        if (e.key === Qt.Key_Escape && e.modifiers === Qt.NoModifier) { stop(); return; }
        const k = KeyMap.fromEvent(e);
        if (!k) return;
        if (!KeyMap.usable(k)) { note = "Add Super, Ctrl or Alt"; return; }
        stop();
        picked(k);
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Label { visible: root.listening || root.shown.length === 0; text: root.listening ? root.note || "Press keys, Esc cancels" : "Not set"; size: 12; color: Theme.muted; height: 22 }
        Caps { visible: !root.listening; keys: root.shown }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.armed ? root.stop() : root.start() }
}
