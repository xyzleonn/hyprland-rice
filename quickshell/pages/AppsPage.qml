import QtQuick
import qs

Scroll {
    id: root
    component Default: Setting {
        id: def
        property string key
        AppField { width: 320; text: Config.s[def.key]; onPicked: cmd => { if (cmd) Config.set(def.key, cmd); else text = Config.s[def.key]; } }
    }
    component Line: Row { property alias text: name.text; spacing: 10; Label { id: name; width: 90; height: 30; size: 13; color: Theme.muted } }
    Card {
        width: parent.width
        Label { text: "Default apps"; font.bold: true }
        Default { title: "Terminal"; hint: "Super + Enter"; key: "terminal" }
        Default { title: "Browser"; hint: "Super + B, and links from other apps"; key: "browser" }
        Default { title: "Files"; hint: "Super + E, and folders from other apps"; key: "files" }
    }
    Card {
        width: parent.width
        SettingSwitch { title: "Open the last session again"; hint: "After login your apps come back on their workspaces, terminals in their folders. Games stay closed. What was open inside an app is up to the app."; key: "restoreSession" }
        Setting { visible: Session.last.length > 0; title: "Last session"; hint: Session.last.map(a => Modes.title(a)).join(", "); Button { text: "Open now"; size: 13; onClicked: Session.open() } }
    }
    Card {
        width: parent.width
        Label { text: "Start with the desktop"; font.bold: true }
        Label { visible: Config.s.autostart.length === 0; text: "Nothing yet. Bar, wallpaper and clipboard always start."; size: 13; color: Theme.muted }
        Repeater {
            model: Config.s.autostart.length
            Setting {
                id: entry
                required property int index
                readonly property var app: Config.s.autostart[index] ?? ({ name: "", cmd: "", on: false })
                function edit(part) { Config.set("autostart", Config.s.autostart.map((a, n) => n === entry.index ? Object.assign({}, a, part) : a)); }
                title: app.name; hint: app.cmd
                stacked: root.open === index
                Row {
                    id: main
                    spacing: 8
                    Label { anchors.verticalCenter: parent.verticalCenter; size: 12; color: Theme.muted; text: root.describe(entry.app) }
                    Button { flat: true; icon: "󰒓"; checked: entry.stacked; size: 13; implicitHeight: 32; onClicked: root.open = entry.stacked ? -1 : entry.index }
                    Switch { anchors.verticalCenter: parent.verticalCenter; checked: entry.app.on; onToggled: on => entry.edit({ on }) }
                    Button { flat: true; icon: "󰩹"; size: 13; implicitHeight: 32; onClicked: { if (root.open === entry.index) root.open = -1; else if (root.open > entry.index) root.open--; Config.set("autostart", Config.s.autostart.filter((a, n) => n !== entry.index)); } }
                }
                Loader {
                    active: entry.stacked
                    y: active ? main.height + 8 : 0
                    sourceComponent: Column {
                        spacing: 8
                        Line {
                            text: "Start"
                            Segments { options: [{ text: "Visible", value: false }, { text: "Hidden", value: true }]; value: entry.app.hidden === true; onPicked: v => entry.edit({ hidden: v }) }
                        }
                        Line {
                            visible: entry.app.hidden !== true
                            text: "Where"
                            SpacePick { value: entry.app.workspace ?? 0; onPicked: v => entry.edit({ workspace: v }) }
                        }
                        Line {
                            visible: entry.app.hidden !== true
                            text: "How"
                            Segments { options: [{ text: "Tiled", value: "" }, { text: "Floating", value: "float" }, { text: "Maximized", value: "max" }, { text: "Fullscreen", value: "full" }]; value: entry.app.place ?? ""; onPicked: v => entry.edit({ place: v }) }
                        }
                        Line {
                            text: "Order"
                            Button { text: "Earlier"; icon: "󰁝"; size: 13; implicitHeight: 30; enabled: entry.index > 0; onClicked: root.move(entry.index, -1) }
                            Button { text: "Later"; icon: "󰁅"; size: 13; implicitHeight: 30; enabled: entry.index < Config.s.autostart.length - 1; onClicked: root.move(entry.index, 1) }
                        }
                    }
                }
            }
        }
        Rectangle { width: parent.width; height: 1; color: Theme.line }
        AppField {
            id: add
            width: parent.width; placeholder: "Add an app or command, Enter takes it"
            onPicked: (cmd, name) => { if (!cmd) return; Config.set("autostart", [...Config.s.autostart, { name, cmd, class: Apps.classOf(name), on: true, workspace: 0, place: "", hidden: false }]); text = ""; }
        }
    }
    Label { width: parent.width; wrapMode: Text.Wrap; size: 13; color: Theme.muted; text: "Tiled apps on the same workspace stand in the order of this list, from the left, on an upright monitor from the top. Hidden ones come with Super + X or from the launcher. Changes count from the next login, or right away with this button." }
    Button { icon: "󰐊"; text: "Start and arrange now"; size: 13; enabled: Config.s.autostart.some(a => a.on); onClicked: { Config.flush(); UI.run([Config.scripts + "modes", "arrange"]); } }
    Card {
        width: parent.width
        Label { text: "Drop-down apps"; font.bold: true }
        Label { width: parent.width; wrapMode: Text.Wrap; size: 13; color: Theme.muted; text: "Come down over everything with their own key and go away with the same one, like the terminal on Super + S. They keep running." }
        Label { visible: root.note !== ""; width: parent.width; wrapMode: Text.Wrap; size: 13; color: Theme.error; text: root.note }
        Repeater {
            model: Config.s.dropdowns.length
            Setting {
                id: drop
                required property int index
                readonly property var app: Config.s.dropdowns[index] ?? ({ name: "", cmd: "", keys: "" })
                title: app.name; hint: app.cmd
                Row {
                    spacing: 8
                    KeyCapture {
                        keys: drop.app.keys
                        onPicked: k => {
                            const who = KeyMap.taken(k, "Own: " + drop.app.name);
                            root.note = who ? `${KeyMap.text(k)} is already used by "${who}". Change or switch that off first.` : "";
                            if (!who) Config.set("dropdowns", Config.s.dropdowns.map((d, n) => n === drop.index ? Object.assign({}, d, { keys: k }) : d));
                        }
                    }
                    Button { flat: true; icon: "󰩹"; size: 13; implicitHeight: 32; onClicked: Config.set("dropdowns", Config.s.dropdowns.filter((d, n) => n !== drop.index)) }
                }
            }
        }
        Rectangle { width: parent.width; height: 1; color: Theme.line }
        AppField {
            width: parent.width; placeholder: "Add an app or command, Enter takes it"
            onPicked: (cmd, name) => {
                if (!cmd || Config.s.dropdowns.some(d => d.name === name)) return;
                Config.set("dropdowns", [...Config.s.dropdowns, { name, cmd, class: Apps.classOf(name), keys: "" }]);
                text = "";
            }
        }
    }
    property int open: -1   // the autostart entry that shows its choices
    property string note: ""
    Component.onCompleted: KeyMap.refresh()
    Connections { target: Config.s; function onDropdownsChanged() { KeyMap.changed(); } }
    function describe(app) {
        if (app.hidden) return "Hidden";
        const how = { float: "floating", max: "maximized", full: "fullscreen" }[app.place];
        return [app.workspace > 0 ? Spaces.title(app.workspace) : "", how].filter(x => x).join(", ");
    }
    function move(at, by) {
        const list = Array.from(Config.s.autostart);
        list.splice(at + by, 0, list.splice(at, 1)[0]);
        Config.set("autostart", list);
        open = at + by;
    }
}
