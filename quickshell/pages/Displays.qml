import QtQuick
import qs

Scroll {
    id: root
    Component.onCompleted: if (!Displays.asking) Displays.refresh()
    Label { visible: Displays.list.length === 0; text: "Looking for monitors…"; color: Theme.muted }

    // the desk seen from the front
    Item {
        width: parent.width
        height: 170
        Row {
            anchors.centerIn: parent
            spacing: 6
            Repeater {
                model: Displays.list
                Rectangle {
                    required property var modelData
                    readonly property var px: modelData.mode.split(/[x@]/).map(Number)
                    readonly property bool turned: modelData.rotation % 2 === 1
                    readonly property real f: 0.075 / modelData.scale
                    width: (turned ? px[1] : px[0]) * f; height: (turned ? px[0] : px[1]) * f
                    anchors.verticalCenter: parent.verticalCenter
                    radius: Theme.round(8)
                    color: modelData.name === Config.s.primary ? Theme.primary : Theme.raised
                    Label { anchors.centerIn: parent; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WrapAnywhere; text: modelData.name; size: 13; font.bold: true; color: modelData.name === Config.s.primary ? Theme.ink : Theme.text }
                }
            }
        }
    }
    Card {
        width: parent.width
        SettingSwitch { title: "Variable refresh rate"; hint: "Only in fullscreen, on monitors that support it. Smoother games. Switch it off if the picture flickers."; key: "vrr" }
    }
    Repeater {
        model: Displays.list
        Card {
            id: card
            required property var modelData
            required property int index
            readonly property string size: modelData.mode.split("@")[0]
            width: root.width
            Item {
                width: parent.width; height: 36
                Column {
                    width: parent.width - buttons.width - 12
                    Label { text: card.modelData.name; font.bold: true; size: 15 }
                    Label { width: parent.width; text: card.modelData.title; size: 12; color: Theme.muted }
                }
                Row {
                    id: buttons
                    anchors.right: parent.right
                    spacing: 8
                    Button { visible: card.index < Displays.list.length - 1; text: "Move right"; icon: "󰁔"; size: 13; implicitHeight: 32; onClicked: Displays.swap(card.index) }
                    Button { text: card.modelData.name === Config.s.primary ? "Main monitor" : "Make main monitor"; checked: card.modelData.name === Config.s.primary; size: 13; implicitHeight: 32; onClicked: if (!checked) Displays.setPrimary(card.modelData.name) }
                }
            }
            Setting {
                title: "Scaling"; hint: "Larger text and windows. Looks like " + Displays.looksLike(card.modelData.mode, card.modelData.scale) + "."; stacked: true
                Segments {
                    width: parent.width
                    options: Displays.scales(card.modelData.mode).map(s => ({ text: Math.round(s * 100) + " %", value: s }))
                    value: options.find(o => Math.abs(o.value - card.modelData.scale) < 0.01)?.value
                    onPicked: v => Displays.change(card.modelData.name, "scale", v)
                }
            }
            Setting {
                title: "Rotation"; stacked: true
                Segments {
                    width: parent.width
                    options: [{ text: "Landscape", value: 0 }, { text: "Portrait", value: 1 }, { text: "Portrait, flipped", value: 3 }, { text: "Upside down", value: 2 }]
                    value: card.modelData.rotation
                    onPicked: v => Displays.change(card.modelData.name, "rotation", v)
                }
            }
            Setting {
                title: "Resolution"; stacked: true
                Segments {
                    width: parent.width
                    options: [...new Set(card.modelData.modes.map(m => m.split("@")[0]))].slice(0, 8).map(r => ({ text: r.replace("x", " x "), value: r }))
                    value: card.size
                    onPicked: v => Displays.change(card.modelData.name, "mode", card.modelData.modes.find(m => m.startsWith(v + "@")))
                }
            }
            Setting {
                title: "Refresh rate"; stacked: true
                Segments {
                    width: parent.width
                    options: card.modelData.modes.filter(m => m.startsWith(card.size + "@")).map(m => ({ text: m.split("@")[1] + " Hz", value: m }))
                    value: card.modelData.mode
                    onPicked: v => Displays.change(card.modelData.name, "mode", v)
                }
            }
        }
    }
}
