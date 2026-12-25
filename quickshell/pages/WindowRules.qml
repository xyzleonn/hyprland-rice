import Quickshell.Hyprland
import QtQuick
import qs

Scroll {
    id: root
    readonly property var classes: [...new Set(Hyprland.toplevels.values.map(t => t.lastIpcObject?.class).filter(c => c && !Config.s.windowRules.some(r => r.class === c)))]
    Component.onCompleted: Hyprland.refreshToplevels()
    function edit(i, part) { Config.set("windowRules", Config.s.windowRules.map((r, n) => n === i ? Object.assign({}, r, part) : r)); }
    function add(c) { if (c && !Config.s.windowRules.some(r => r.class === c)) Config.set("windowRules", [...Config.s.windowRules, { class: c, float: false, workspace: 0, opacity: 100 }]); }

    Card {
        width: parent.width
        Label { text: "Add a rule"; font.bold: true }
        Label { width: parent.width; text: "Pick an open window or type its class."; size: 13; color: Theme.muted }
        Flow {
            width: parent.width; spacing: 6
            Repeater { model: root.classes; Button { required property string modelData; icon: "󰐕"; text: modelData; size: 12; implicitHeight: 30; onClicked: root.add(modelData) } }
        }
        Field { id: own; width: parent.width; placeholder: "Class, Enter adds it"; onAccepted: { root.add(text.trim()); text = ""; } }
    }
    Repeater {
        model: Config.s.windowRules.length
        Card {
            id: rule
            required property int index
            readonly property var r: Config.s.windowRules[index] ?? ({ class: "", float: false, workspace: 0, opacity: 100 })
            width: root.width
            Item {
                width: parent.width; height: 32
                Label { height: parent.height; text: rule.r.class; font.bold: true; color: Theme.primary }
                Button { anchors.right: parent.right; flat: true; icon: "󰩹"; size: 13; implicitHeight: 32; onClicked: Config.set("windowRules", Config.s.windowRules.filter((x, n) => n !== rule.index)) }
            }
            Setting { title: "Floating"; Switch { checked: rule.r.float; onToggled: on => root.edit(rule.index, { float: on }) } }
            Setting {
                title: "Opens on workspace"
                SpacePick { value: rule.r.workspace; onPicked: v => root.edit(rule.index, { workspace: v }) }
            }
            Setting {
                title: "Transparency"
                Row {
                    spacing: 14
                    Slider { id: see; width: 230; from: 20; to: 100; step: 5; anchors.verticalCenter: parent.verticalCenter; value: rule.r.opacity; onReleased: v => root.edit(rule.index, { opacity: v }) }
                    Label { width: 66; text: (100 - see.shown) + " %"; size: 13; color: Theme.muted; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }
    }
    Label { width: parent.width; wrapMode: Text.Wrap; size: 13; color: Theme.muted; text: "Floating and workspace count for windows you open from now on." }
}
