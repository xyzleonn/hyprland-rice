import QtQuick
import qs

Item {
    id: root
    property string note: ""
    Component.onCompleted: KeyMap.refresh()
    readonly property var groups: {
        const q = search.text.trim().toLowerCase(), g = {};
        for (const b of KeyMap.list)
            if (!q || `${b.group} ${b.text} ${b.shown.join(" ")}`.toLowerCase().includes(q)) (g[b.group] = g[b.group] || []).push(b);
        return Object.keys(g).map(name => ({ name, rows: g[name] }));
    }
    // Hyprland runs both when keys are taken twice, so say it and leave it as it was.
    function free(keys, id) {
        const who = KeyMap.taken(keys, id);
        note = who ? `${KeyMap.text(keys)} is already used by "${who}". Change or switch that off first.` : "";
        return !who;
    }
    function own(i, part) { Config.set("customBinds", Config.s.customBinds.map((b, n) => n === i ? Object.assign({}, b, part) : b)); }

    Field { id: search; width: parent.width; icon: "󰍉"; placeholder: "Search shortcuts" }
    Label { id: warn; anchors { top: search.bottom; topMargin: visible ? 8 : 0 } width: parent.width; height: visible ? implicitHeight : 0; visible: root.note !== ""; text: root.note; size: 13; color: Theme.error; wrapMode: Text.Wrap }
    Scroll {
        anchors { left: parent.left; right: parent.right; top: warn.bottom; topMargin: 12; bottom: parent.bottom }
        Card {
            width: parent.width
            Label { text: "Your own"; font.bold: true; color: Theme.primary }
            Label { visible: Config.s.customBinds.length === 0; width: parent.width; text: "Keys that start an app or run a command."; size: 13; color: Theme.muted }
            Repeater {
                model: Config.s.customBinds.length
                Item {
                    id: mine
                    required property int index
                    readonly property var b: Config.s.customBinds[index] ?? ({ name: "", cmd: "", keys: "" })
                    width: parent.width; height: 40
                    Label { width: parent.width - keysOf.width - del.width - 24; text: mine.b.name; size: 14; y: 2 }
                    Label { width: parent.width - keysOf.width - del.width - 24; text: mine.b.cmd; size: 11; color: Theme.muted; y: 22 }
                    KeyCapture { id: keysOf; anchors { right: del.left; rightMargin: 6; verticalCenter: parent.verticalCenter } keys: mine.b.keys; onPicked: k => { if (root.free(k, "Own: " + mine.b.name)) root.own(mine.index, { keys: k }); } }
                    Button { id: del; anchors { right: parent.right; verticalCenter: parent.verticalCenter } flat: true; icon: "󰩹"; size: 13; implicitHeight: 32; onClicked: Config.set("customBinds", Config.s.customBinds.filter((x, n) => n !== mine.index)) }
                }
            }
            Rectangle { width: parent.width; height: 1; color: Theme.line }
            Item {
                width: parent.width; height: Math.max(app.height, 38)
                AppField { id: app; width: parent.width - newKeys.width - add.width - 20; placeholder: "App or command"; onPicked: (cmd, name) => appName = name }
                KeyCapture { id: newKeys; anchors { right: add.left; rightMargin: 8 } y: 3; onPicked: k => { if (root.free(k, "")) keys = k; } }
                Button {
                    id: add
                    anchors.right: parent.right; y: 1
                    text: "Add"; size: 13; checked: enabled
                    enabled: app.text.trim() !== "" && newKeys.keys !== ""
                    onClicked: {
                        const cmd = app.text.trim();
                        Config.set("customBinds", [...Config.s.customBinds, { name: app.appName || cmd.split(/\s/)[0], keys: newKeys.keys, cmd }]);
                        app.text = ""; app.appName = ""; newKeys.keys = "";
                    }
                }
            }
        }
        Repeater {
            model: root.groups
            Card {
                id: group
                required property var modelData
                width: parent.width
                spacing: 4
                Label { text: group.modelData.name; font.bold: true; color: Theme.primary }
                Repeater {
                    model: group.modelData.rows
                    Item {
                        id: line
                        required property var modelData
                        width: parent.width; height: 38
                        Label { width: parent.width - right.width - 12; anchors.verticalCenter: parent.verticalCenter; text: line.modelData.text; size: 14; color: line.modelData.off ? Theme.outline : Theme.text }
                        Row {
                            id: right
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            spacing: 6
                            Button { visible: line.modelData.changed; flat: true; icon: "󰕌"; size: 13; implicitHeight: 32; onClicked: { root.note = ""; KeyMap.reset(line.modelData.id); } }
                            Button { visible: !line.modelData.fixed && !line.modelData.off && !KeyMap.always.includes(line.modelData.id); flat: true; icon: "󰅖"; size: 12; implicitHeight: 32; onClicked: KeyMap.set(line.modelData.id, "") }
                            Caps { visible: line.modelData.fixed; keys: line.modelData.shown; anchors.verticalCenter: parent.verticalCenter }
                            KeyCapture { visible: !line.modelData.fixed; bindId: line.modelData.id; shown: line.modelData.shown; onPicked: k => { if (root.free(k, line.modelData.id)) KeyMap.set(line.modelData.id, k); } }
                        }
                    }
                }
            }
        }
        Label { width: parent.width; wrapMode: Text.Wrap; size: 13; color: Theme.muted; text: "The arrow brings back the default, the cross switches a shortcut off. Terminal and Settings always keep a key." }
    }
}
