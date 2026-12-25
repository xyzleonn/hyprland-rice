import Quickshell.Widgets
import QtQuick
import qs

Scroll {
    id: root
    Card {
        width: parent.width
        Label { text: "A mode opens several apps, each on its workspace"; font.bold: true }
        Label { width: parent.width; wrapMode: Text.Wrap; size: 13; color: Theme.muted; text: "Make an empty mode and add apps to it, or arrange your windows and save those. Start a mode by typing its name in the launcher. Apps that are open already stay where they are." }
        Row {
            width: parent.width; spacing: 8
            Field { id: name; width: parent.width - add.width - fresh.width - 16; placeholder: "coding"; onAccepted: fresh.clicked() }
            Button {
                id: fresh
                text: "New mode"; size: 13; implicitHeight: 38; checked: enabled
                enabled: name.text.trim() !== ""
                onClicked: { if (!enabled) return; Modes.create(name.text); name.text = ""; }
            }
            Button {
                id: add
                text: "Save the open windows"; size: 13; implicitHeight: 38
                enabled: name.text.trim() !== ""
                onClicked: { if (!enabled) return; Modes.capture(name.text); name.text = ""; }
            }
        }
    }
    Repeater {
        model: Modes.list.length
        Card {
            id: card
            required property int index
            readonly property var mode: Modes.list[index] ?? ({ name: "", apps: [] })
            width: parent.width
            Item {
                width: parent.width; height: 32
                Label { height: parent.height; text: card.mode.name; font.bold: true }
                Row {
                    anchors.right: parent.right; spacing: 8
                    Button { text: "Start"; size: 13; implicitHeight: 32; onClicked: Modes.start(card.mode) }
                    Button { flat: true; icon: "󰩹"; size: 13; implicitHeight: 32; onClicked: Modes.remove(card.mode.name) }
                }
            }
            Repeater {
                model: card.mode.apps.length
                Setting {
                    id: line
                    required property int index
                    readonly property var app: card.mode.apps[index] ?? ({ id: "", workspace: 1 })
                    title: Modes.title(app)
                    Row {
                        spacing: 6
                        SpacePick { any: false; value: line.app.workspace; onPicked: v => root.put(card.mode, line.index, v) }
                        Button { flat: true; icon: "󰅖"; size: 13; implicitHeight: 30; onClicked: Modes.change(card.mode.name, card.mode.apps.filter((a, i) => i !== line.index)) }
                    }
                }
            }
            AppField {
                width: parent.width; placeholder: "Add an app or command, Enter takes it"
                onPicked: (cmd, name) => { if (!cmd) return; Modes.add(card.mode, cmd, name); text = ""; }
            }
        }
    }
    function put(mode, at, workspace) { Modes.change(mode.name, mode.apps.map((a, i) => i === at ? Object.assign({}, a, { workspace }) : a)); }
}
