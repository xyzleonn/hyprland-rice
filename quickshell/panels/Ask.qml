import Quickshell
import QtQuick
import QtQuick.Layouts
import qs

// A question to Claude and the answers, see Ask.qml.
Item {
    id: root
    readonly property int panelWidth: 640
    implicitHeight: top.implicitHeight + (talk.visible ? 12 + talk.contentHeight : 0) + 12 + foot.implicitHeight
    Component.onCompleted: field.input.forceActiveFocus()
    function send() { if (Ask.busy || !field.text.trim()) return; Ask.ask(field.text); field.text = ""; }
    readonly property string last: { const t = Ask.turns[Ask.turns.length - 1]; return t && !t.me ? t.text : ""; }

    component Answer: TextEdit {
        width: parent?.width ?? 0
        readOnly: true
        selectByMouse: true
        activeFocusOnPress: true
        wrapMode: TextEdit.Wrap
        textFormat: TextEdit.MarkdownText
        color: Theme.text
        selectionColor: Theme.primary
        selectedTextColor: Theme.ink
        palette.link: Theme.primary
        font.family: Theme.font
        font.pixelSize: Math.round(14 * Theme.textScale)
        // only real web addresses, the text comes from outside
        onLinkActivated: link => { if (/^https?:\/\//.test(link)) { UI.close(); UI.run(["xdg-open", link]); } }
    }

    Column {
        id: top
        width: parent.width
        spacing: 12
        Field {
            id: field
            width: parent.width; implicitHeight: 44; size: 16
            icon: "󰚩"
            placeholder: !Ask.available ? "Claude Code is not installed" : Ask.turns.length ? "Ask on" : Ask.along ? "What about the marked text?" : "Ask Claude"
            enabled: Ask.available
            onAccepted: root.send()
        }
        Card {
            visible: Ask.marked !== ""
            width: parent.width
            RowLayout {
                width: parent.width
                Label { Layout.fillWidth: true; text: Ask.along ? "Marked text, goes along with your question" : "Marked text, not sent yet"; size: 12; color: Theme.muted }
                Button { text: "Ask about it"; checked: Ask.along; size: 12; implicitHeight: 26; onClicked: { Ask.along = !Ask.along; field.input.forceActiveFocus(); } }
                Button { flat: true; icon: "󰅖"; size: 11; implicitWidth: 26; implicitHeight: 26; onClicked: Ask.marked = "" }
            }
            Label { width: parent.width; text: Ask.marked; size: 13; wrapMode: Text.Wrap; maximumLineCount: 4 }
            Row {
                spacing: 6
                Repeater {
                    model: Ask.tasks
                    Button { required property var modelData; icon: modelData.icon; text: modelData.name; size: 13; implicitHeight: 32; enabled: !Ask.busy && Ask.available; onClicked: { Ask.along = true; Ask.ask(modelData.text); } }
                }
            }
        }
    }
    Scroll {
        id: talk
        visible: Ask.turns.length > 0 || Ask.error !== ""
        anchors { left: parent.left; right: parent.right; top: top.bottom; topMargin: 12; bottom: foot.top; bottomMargin: 12 }
        // stays at the end while the answer grows, unless you scrolled up
        property real end: 0
        function follow() { if (contentY >= end - 40) contentY = Math.max(0, contentHeight - height); end = Math.max(0, contentHeight - height); }
        onContentHeightChanged: follow()
        onHeightChanged: follow()
        Repeater {
            model: Ask.turns
            Column {
                id: turn
                required property var modelData
                width: parent.width
                spacing: 4
                Label { visible: turn.modelData.me && !!turn.modelData.marked; width: parent.width; text: "“" + (turn.modelData.marked ?? "").replace(/\s+/g, " ") + "”"; size: 12; color: Theme.outline }
                Label { visible: turn.modelData.me; width: parent.width; text: turn.modelData.text; font.bold: true; color: Theme.primary; wrapMode: Text.Wrap }
                Card {
                    visible: !turn.modelData.me
                    width: parent.width
                    Answer { text: turn.modelData.me ? "" : turn.modelData.text }
                }
            }
        }
        Card { visible: Ask.busy; width: parent.width; Answer { text: Ask.answer || "…" } }
        Label { visible: Ask.error !== ""; width: parent.width; text: Ask.error; size: 13; color: Theme.error; wrapMode: Text.Wrap }
    }
    RowLayout {
        id: foot
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        spacing: 8
        Label { Layout.fillWidth: true; text: "Claude " + Config.s.askModel.replace(/^./, c => c.toUpperCase()) + ", counts towards your limits"; size: 12; color: Theme.outline }
        Button { visible: Ask.busy; icon: "󰓛"; text: "Stop"; size: 13; implicitHeight: 32; onClicked: Ask.stop() }
        Button { visible: Ask.turns.length > 0 && !Ask.busy; flat: true; icon: "󰐕"; text: "New"; size: 13; implicitHeight: 32; onClicked: { Ask.clear(); field.input.forceActiveFocus(); } }
        Button { visible: root.last !== "" && !Ask.busy; icon: "󰆏"; text: "Copy"; size: 13; implicitHeight: 32; onClicked: { UI.run(["wl-copy", "--", root.last]); UI.close(); } }
    }
}
