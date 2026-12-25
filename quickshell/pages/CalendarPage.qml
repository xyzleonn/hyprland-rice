import QtQuick
import qs

Scroll {
    id: root
    property string sure: ""
    Component.onCompleted: Events.error = ""
    // clears the fields once it worked
    Connections { target: Events; function onSaved() { name.text = ""; link.text = ""; } }

    Card {
        width: parent.width
        Setting { title: "Calendar window"; hint: "Also opens from the clock in the bar."; Button { text: "Open"; size: 13; onClicked: Events.window = true } }
        Setting {
            title: "Reminder before an event"; hint: "With a button to join, if it has a video call. Not for whole days."
            Segments {
                options: [{ text: "Off", value: 0 }, ...[5, 10, 15, 30].map(n => ({ text: n + " min", value: n }))]
                value: Config.s.remindBefore
                onPicked: v => Config.set("remindBefore", v)
            }
        }
        Setting {
            title: "Public holidays"; hint: "For other countries add an online calendar below."
            Segments {
                options: [{ text: "Off", value: "" }, { text: "Germany", value: "de" }]
                value: Config.s.holidays
                // the script reads settings.json, so it has to be written first
                onPicked: v => { Config.set("holidays", v); Config.flush(); again.restart(); }
            }
            Timer { id: again; interval: 300; onTriggered: Events.refresh() }
        }
    }
    Card {
        width: parent.width
        Label { text: "Online calendars"; font.bold: true }
        Label { visible: Events.links.length === 0; text: "None yet."; size: 13; color: Theme.muted }
        Repeater {
            model: Events.links
            Setting {
                id: entry
                required property var modelData
                title: modelData.name
                hint: modelData.problem ? "Last try: " + modelData.problem : "Read every 15 minutes"
                Button {
                    flat: true; danger: true; size: 13; implicitHeight: 32
                    icon: root.sure === entry.modelData.id ? "" : "󰩹"; text: root.sure === entry.modelData.id ? "Sure?" : ""
                    onClicked: { if (root.sure !== entry.modelData.id) { root.sure = entry.modelData.id; return; } root.sure = ""; Events.removeLink(entry.modelData.id); }
                }
            }
        }
    }
    Card {
        width: parent.width
        Label { text: "Add one"; font.bold: true }
        Field { id: name; width: parent.width; placeholder: "Name, such as Google"; input.maximumLength: 40 }
        Field { id: link; width: parent.width; placeholder: "Private link, https:// or webcal://"; input.echoMode: TextInput.PasswordEchoOnEdit; onAccepted: add.clicked() }
        Label { visible: Events.error !== ""; width: parent.width; text: Events.error; size: 13; color: Theme.error; wrapMode: Text.Wrap }
        Button {
            id: add
            checked: true; size: 13
            text: Events.saving ? "Reading…" : "Add"
            enabled: !Events.saving && name.text.trim() !== "" && link.text.trim() !== ""
            onClicked: if (enabled) Events.addLink(name.text, link.text)
        }
        Label {
            width: parent.width; wrapMode: Text.Wrap; size: 12; color: Theme.muted
            text: "Google: calendar.google.com, settings of the calendar, \"Secret address in iCal format\".\nOutlook: Settings, Shared calendars, publish a calendar, ICS link.\niCloud: share the calendar as a public calendar.\n\nAnyone with such a link can read the calendar. It stays on this computer and is not part of profiles."
        }
    }
}
