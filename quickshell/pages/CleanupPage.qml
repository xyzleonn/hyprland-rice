import Quickshell
import QtQuick
import qs

Scroll {
    id: page
    // the row that waits for the second click
    property string sure: ""
    property double armed: 0
    Component.onCompleted: { Cleanup.message = ""; Cleanup.scan(); }
    Connections { target: Cleanup; function onItemsChanged() { page.sure = ""; } }

    readonly property var about: ({
        cache: { title: "Package cache", hint: "Old package files, the last two versions of each stay. Asks for your password in a terminal.", verb: "delete", one: "old file", unit: "old files" },
        orphans: { title: "Orphaned packages", hint: "Installed for something that is gone. pacman shows the list in a terminal and asks.", verb: "remove", one: "package", unit: "packages" },
        trash: { title: "Trash", hint: "The trash of other drives is emptied too, it is not counted here.", verb: "delete", one: "entry", unit: "entries" },
        recordings: { title: "Old recordings", hint: "In ~/Videos/Recordings, older than 30 days. They go to the trash.", verb: "trash", one: "video", unit: "videos" },
        thumbnails: { title: "Thumbnails", hint: "Small previews of pictures and films, made again when needed.", verb: "delete", one: "file", unit: "files" },
        yay: { title: "yay build cache", hint: "yay asks in a terminal what to delete.", verb: "clean", one: "file", unit: "files" },
        paru: { title: "paru build cache", hint: "paru asks in a terminal what to delete.", verb: "clean", one: "file", unit: "files" }
    })

    function act(item) {
        if (sure !== item.id) { sure = item.id; armed = Date.now(); return; }
        // a double click is not a yes
        if (Date.now() - armed < 500) return;
        sure = "";
        if (item.id === "cache" || item.id === "yay" || item.id === "paru") Cleanup.terminal(item.id, []);
        else if (item.id === "orphans") Cleanup.terminal(item.id, item.names);
        else Cleanup.remove(item.id, item.id === "recordings" ? item.names : []);
    }

    Label {
        width: parent.width; wrapMode: Text.Wrap; size: 13
        color: Cleanup.failed ? Theme.error : Theme.muted
        text: Cleanup.message || "Nothing is removed until you confirm it."
    }
    Card {
        width: parent.width
        Label { visible: Cleanup.items.length === 0; text: "Looking…"; color: Theme.muted }
        Repeater {
            model: Cleanup.items
            Column {
                id: entry
                required property var modelData
                readonly property var info: page.about[modelData.id]
                readonly property bool waiting: page.sure === modelData.id
                readonly property bool empty: !modelData.size && !modelData.count
                width: parent.width
                spacing: 4
                Setting {
                    title: entry.info.title + (entry.modelData.note ? "" : "  ·  " + (entry.empty ? "nothing" : Cleanup.size(entry.modelData.size)))
                    hint: entry.modelData.note || entry.info.hint + (entry.modelData.count ? " " + entry.modelData.count + " " + (entry.modelData.count === 1 ? entry.info.one : entry.info.unit) + "." : "")
                    Row {
                        spacing: 8
                        Button { visible: entry.waiting; text: "Cancel"; size: 13; flat: true; onClicked: page.sure = "" }
                        Button {
                            visible: entry.modelData.id !== "yay" && entry.modelData.id !== "paru" || entry.modelData.command !== ""
                            enabled: !entry.empty && !entry.modelData.note && !Cleanup.removing && !Cleanup.scanning
                            danger: entry.waiting
                            size: 13
                            text: entry.waiting ? "Yes, " + entry.info.verb + " " + Cleanup.size(entry.modelData.size) : entry.info.verb.charAt(0).toUpperCase() + entry.info.verb.slice(1)
                            onClicked: page.act(entry.modelData)
                        }
                    }
                }
                Label {
                    visible: entry.modelData.names.length > 0
                    width: parent.width; wrapMode: Text.Wrap; size: 12; color: Theme.muted
                    text: entry.modelData.names.join(", ")
                }
            }
        }
    }
    Button { text: Cleanup.scanning ? "Looking…" : "Scan again"; icon: "󰑐"; size: 13; enabled: !Cleanup.scanning && !Cleanup.removing; onClicked: { Cleanup.message = ""; Cleanup.failed = false; Cleanup.scan(); } }
}
