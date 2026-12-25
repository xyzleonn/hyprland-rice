import QtQuick
import qs

Scroll {
    id: root
    function own(i, part) { Config.set("launchKeys", Config.s.launchKeys.map((k, n) => n === i ? Object.assign({}, k, part) : k)); }
    readonly property var engines: [
        { text: "DuckDuckGo", value: "https://duckduckgo.com/?q={query}" }, { text: "Google", value: "https://www.google.com/search?q={query}" },
        { text: "Startpage", value: "https://www.startpage.com/sp/search?query={query}" }, { text: "Ecosia", value: "https://www.ecosia.org/search?q={query}" }
    ]
    Card {
        width: parent.width
        Label { text: "What the launcher finds"; font.bold: true }
        Repeater {
            model: [
                { id: "files", title: "Files and folders", hint: "From two letters on. Super + Shift + Space searches only files." }, { id: "windows", title: "Open windows" },
                { id: "commands", title: "Commands", hint: "Dark mode, screenshots, lock, power off and more." }, { id: "settings", title: "Settings pages" },
                { id: "notes", title: "Notes" }, { id: "events", title: "Calendar", hint: "The next event, with its video call." },
                { id: "calc", title: "Calculator", hint: "Also units, money, dates and colors: 100 usd to eur, time in tokyo, #ff8800." }, { id: "web", title: "Web search" },
                { id: "ask", title: "Ask Claude", hint: "A last row that sends what you typed. ask … works either way." }
            ]
            Setting {
                id: part
                required property var modelData
                title: modelData.title; hint: modelData.hint ?? ""
                Switch { checked: !Config.s.launchHide.includes(part.modelData.id); onToggled: on => Config.set("launchHide", on ? Config.s.launchHide.filter(h => h !== part.modelData.id) : [...Config.s.launchHide, part.modelData.id]) }
            }
        }
        Setting { stacked: true; title: "Search the web with"; Segments { width: parent.width; options: root.engines; value: Config.s.launchWeb; onPicked: v => Config.set("launchWeb", v) } }
        Setting {
            title: "Another address"; hint: "{query} is what you typed."
            Field { width: 420; text: Config.s.launchWeb; onAccepted: { if (/^https?:\/\/.*\{query\}/.test(text.trim())) Config.set("launchWeb", text.trim()); else text = Config.s.launchWeb; } }
        }
    }
    Card {
        width: parent.width
        Setting {
            title: "Claude"; hint: Ask.available ? "Answers through Claude Code and counts towards your limits. Marked text only goes along when you ask about it. Also with Super + I." : "Needs Claude Code. Restart the shell after installing it."
            Segments { options: [{ text: "Haiku, fast", value: "haiku" }, { text: "Sonnet", value: "sonnet" }, { text: "Opus", value: "opus" }]; value: Config.s.askModel; onPicked: v => Config.set("askModel", v) }
        }
    }
    Card {
        width: parent.width
        Label { text: "Keywords"; font.bold: true }
        Label { width: parent.width; wrapMode: Text.Wrap; size: 13; color: Theme.muted; text: "Type the keyword in the launcher. A web address opens, with {query} for what you type behind it. Any other text is copied." }
        Repeater {
            model: Config.s.launchKeys.length
            Row {
                id: mine
                required property int index
                readonly property var k: Config.s.launchKeys[index] ?? ({ key: "", name: "", text: "" })
                width: parent.width; spacing: 8
                Field { width: 80; text: mine.k.key; onAccepted: input.focus = false; input.onActiveFocusChanged: if (!input.activeFocus) { if (text.trim()) root.own(mine.index, { key: text.trim().replace(/\s+/g, "") }); } }
                Field { width: 160; text: mine.k.name; onAccepted: input.focus = false; input.onActiveFocusChanged: if (!input.activeFocus) { if (text.trim()) root.own(mine.index, { name: text.trim() }); } }
                Field { width: parent.width - 240 - del.width - 24; text: mine.k.text; onAccepted: input.focus = false; input.onActiveFocusChanged: if (!input.activeFocus) { if (text) root.own(mine.index, { text }); } }
                Button { id: del; flat: true; icon: "󰩹"; size: 13; implicitHeight: 38; onClicked: Config.set("launchKeys", Config.s.launchKeys.filter((x, n) => n !== mine.index)) }
            }
        }
        Rectangle { width: parent.width; height: 1; color: Theme.line }
        Row {
            width: parent.width; spacing: 8
            Field { id: key; width: 80; placeholder: "maps" }
            Field { id: name; width: 160; placeholder: "Name" }
            Field { id: text; width: parent.width - 240 - add.width - 24; placeholder: "https://… or a text to copy"; onAccepted: add.clicked() }
            Button {
                id: add
                text: "Add"; size: 13; implicitHeight: 38; checked: enabled
                enabled: key.text.trim() !== "" && text.text.trim() !== ""
                onClicked: {
                    if (!enabled) return;
                    const k = key.text.trim().replace(/\s+/g, "");
                    Config.set("launchKeys", [...Config.s.launchKeys.filter(x => x.key !== k), { key: k, name: name.text.trim() || k, text: text.text.trim() }]);
                    key.text = name.text = text.text = "";
                }
            }
        }
    }
    Card {
        width: parent.width
        Label { text: "Files"; font.bold: true }
        SettingSwitch { title: "Hidden files"; hint: "Off, a search such as .config or .bashrc still finds them."; key: "launchHidden" }
        Label { width: parent.width; wrapMode: Text.Wrap; size: 13; color: Theme.muted; text: "Your home folder is always searched. Add others, such as a second drive." }
        Repeater {
            model: Config.s.launchFolders.length
            Setting {
                id: place
                required property int index
                title: Config.s.launchFolders[index] ?? ""
                Button { flat: true; icon: "󰩹"; size: 13; implicitHeight: 32; onClicked: Config.set("launchFolders", Config.s.launchFolders.filter((f, n) => n !== place.index)) }
            }
        }
        Field {
            width: parent.width; placeholder: "/mnt/games, Enter takes it"
            onAccepted: { const f = text.trim(); if (/^[~\/]/.test(f) && !Config.s.launchFolders.includes(f)) { Config.set("launchFolders", [...Config.s.launchFolders, f]); text = ""; } }
        }
    }
}
