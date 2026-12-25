import Quickshell.Io
import QtQuick
import QtQuick.Dialogs
import qs

Scroll {
    id: root
    property var names: []
    property string message: ""
    property bool bad: false
    property string sure: ""
    property string outgoing: ""
    Component.onCompleted: { Looks.message = ""; reader.running = true; }

    function run(args) { Config.flush(); job.exec([Config.scripts + "profile", ...args]); }
    function local(url) { return decodeURIComponent(url.toString().replace(/^file:\/\//, "")); }

    Process { id: reader; command: [Config.scripts + "profile", "list"]; stdout: StdioCollector { onStreamFinished: root.names = text.trim() ? text.trim().split("\n") : [] } }
    Process {
        id: job
        stderr: StdioCollector { id: err }
        onExited: code => { root.bad = code !== 0; root.message = code === 0 ? "Done." : err.text.trim(); reader.running = true; }
    }
    FileDialog { id: open; title: "Import a profile"; nameFilters: ["Profiles (*.json)"]; onAccepted: root.run(["import", root.local(selectedFile)]) }
    FileDialog { id: save; title: "Export"; fileMode: FileDialog.SaveFile; defaultSuffix: "json"; nameFilters: ["Profiles (*.json)"]; onAccepted: root.run(["export", root.outgoing, root.local(selectedFile)]) }

    Section {
        title: "Save"
        width: parent.width
        Setting {
            title: "Save the current setup"; hint: "Same name again overwrites it."
            Row {
                spacing: 8
                Field { id: name; width: 200; placeholder: "Work, Gaming"; onAccepted: go.clicked() }
                Button { id: go; text: "Save"; size: 13; implicitHeight: 38; enabled: name.text.trim() !== ""; onClicked: if (enabled) { root.run(["save", name.text.trim()]); name.text = ""; } }
            }
        }
        Setting { title: "From a file"; hint: "Profiles can hold commands for keys and autostart. Only import ones you trust."; Button { text: "Import"; size: 13; onClicked: open.open() } }
    }
    Label { visible: text !== ""; width: parent.width; text: root.message || Looks.message; size: 13; color: (root.message ? root.bad : Looks.bad) ? Theme.error : Theme.primary }
    Section {
        title: "Profiles"
        width: parent.width
        Label { visible: root.names.length === 0; text: "None saved yet."; size: 13; color: Theme.muted }
        Repeater {
            model: root.names
            Setting {
                id: p
                required property string modelData
                title: modelData
                Row {
                    spacing: 6
                    Button { text: "Use"; checked: true; size: 13; implicitHeight: 32; onClicked: { root.message = ""; Looks.use(p.modelData); } }
                    Button { text: "Export"; size: 13; implicitHeight: 32; onClicked: { root.outgoing = p.modelData; save.selectedFile = "file://" + encodeURI(Config.home + "/" + p.modelData + ".json"); save.open(); } }
                    Button { flat: true; danger: true; icon: root.sure === p.modelData ? "" : "󰩹"; text: root.sure === p.modelData ? "Sure?" : ""; size: 13; implicitHeight: 32; onClicked: { if (root.sure !== p.modelData) { root.sure = p.modelData; return; } root.sure = ""; root.run(["delete", p.modelData]); } }
                }
            }
        }
    }
    Label { width: parent.width; wrapMode: Text.Wrap; size: 13; color: Theme.muted; text: "A profile holds everything except monitor layout and your city." }
}
