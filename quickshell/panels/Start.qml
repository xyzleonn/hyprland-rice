import Quickshell
import Quickshell.Widgets
import QtCore
import QtQuick
import qs

// Start menu of the kawaii XP theme: apps on the left, places on the right.
// Typing searches all programs, Enter starts the first one.
FocusScope {
    id: root
    // reaches to the border of the box
    readonly property int edge: Theme.border
    readonly property int panelWidth: 450
    implicitHeight: head.height + body.height + foot.height
    focus: true

    property bool programs: false
    property string query: ""
    property string ask: "" // "off" shows the power buttons, "out" asks once more
    Timer { id: forget; interval: 4000; onTriggered: root.ask = "" }
    function sure(what) { ask = what; forget.restart(); }

    readonly property var found: Apps.search(query)
    readonly property var pinned: [{ title: "Internet", cmd: Config.s.browser }, { title: "Files", cmd: Config.s.files }, { title: "Terminal", cmd: Config.s.terminal }].filter(p => p.cmd)
    // the last ones started, filled up with some usual ones
    readonly property var recent: {
        const taken = pinned.map(p => Apps.of(p.cmd)?.id);
        const out = [];
        for (const id of [...Apps.recent, "rice-notes", "rice-calendar", "spotify-launcher", "steam", "vesktop", "discord", ...Apps.all.map(a => a.id)]) {
            const a = Apps.all.find(x => x.id === id);
            if (a && !taken.includes(id) && !out.includes(a)) out.push(a);
            if (out.length === 6) break;
        }
        return out;
    }
    function folder(where) { UI.close(); UI.run([Config.s.files || "luciole", StandardPaths.writableLocation(where).toString().replace("file://", "")]); }

    Keys.onPressed: e => {
        if (e.key === Qt.Key_Backspace) query = query.slice(0, -1);
        else if (e.key === Qt.Key_Down) { programs = true; all.incrementCurrentIndex(); }
        else if (e.key === Qt.Key_Up) all.decrementCurrentIndex();
        else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && programs) Apps.launch(found[all.currentIndex]);
        else if (/^[^\x00-\x1f\x7f]$/.test(e.text) && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) { query += e.text; programs = true; }
        else return;
        e.accepted = true;
    }
    onQueryChanged: all.currentIndex = 0

    component Entry: Rectangle {
        id: entry
        property string title
        property string hint: ""
        property string picture: ""
        property string icon: ""
        property bool strong: false
        property bool lit: false
        property int tall: 34
        signal clicked()
        signal entered()
        width: parent?.width ?? 0; height: tall; radius: 4
        readonly property bool on: area.containsMouse || lit
        color: on ? Theme.primary : "transparent"
        IconImage { id: pic; visible: entry.picture !== ""; x: 8; anchors.verticalCenter: parent.verticalCenter; implicitSize: entry.tall > 40 ? 30 : 22; source: entry.picture }
        Icon { visible: entry.icon !== ""; x: 8; width: 22; anchors.verticalCenter: parent.verticalCenter; text: entry.icon; size: 19; color: entry.on ? Theme.ink : Theme.primary }
        Column {
            anchors { left: parent.left; leftMargin: pic.visible ? pic.width + 18 : 40; right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            Label { width: parent.width; text: entry.title; size: 13; font.bold: entry.strong; color: entry.on ? Theme.ink : Theme.text }
            Label { visible: text !== ""; width: parent.width; text: entry.hint; size: 11; color: entry.on ? Theme.ink : Theme.muted }
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: entry.clicked(); onEntered: entry.entered() }
    }
    component Line: Item {
        width: parent?.width ?? 0; height: 11
        Rectangle { anchors { left: parent.left; right: parent.right; margins: 6; verticalCenter: parent.verticalCenter } height: 1; color: Theme.alpha(Theme.primary, 0.45) }
    }
    component Strip: Rectangle {
        width: root.width
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.lighter(Theme.primary, 1.2) }
            GradientStop { position: 0.15; color: Qt.lighter(Theme.primary, 1.06) }
            GradientStop { position: 0.6; color: Theme.primary }
            GradientStop { position: 1; color: Qt.darker(Theme.primary, 1.25) }
        }
    }
    component Push: Row {
        id: push
        property string icon
        property string text
        property color tone
        signal clicked()
        spacing: 7
        Rectangle {
            width: 26; height: 26; radius: 5
            border { width: 1; color: Theme.ink }
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.lighter(push.tone, pushArea.containsMouse ? 1.35 : 1.15) }
                GradientStop { position: 1; color: Qt.darker(push.tone, 1.25) }
            }
            Icon { anchors.centerIn: parent; text: push.icon; size: 16; color: Theme.ink }
            MouseArea { id: pushArea; width: push.width; height: parent.height; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: push.clicked() }
        }
        Label { text: push.text; size: 13; color: Theme.ink; font.bold: pushArea.containsMouse; anchors.verticalCenter: parent.verticalCenter }
    }

    Strip {
        id: head
        height: 72
        topLeftRadius: Math.max(0, Theme.radius - root.edge); topRightRadius: topLeftRadius
        Rectangle {
            id: frame
            x: 12; anchors.verticalCenter: parent.verticalCenter
            width: 54; height: 54; radius: 6; color: "#fffafc"
            AvatarPicture { anchors.centerIn: parent; size: 48; radius: 4 }
        }
        Label { anchors { left: frame.right; leftMargin: 14; verticalCenter: parent.verticalCenter } text: Quickshell.env("USER") ?? ""; size: 20; font.bold: true; color: Theme.ink }
        Row {
            anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            spacing: 10
            Repeater {
                model: 3
                PixelArt {
                    required property int index
                    dot: index === 1 ? 4 : 2
                    opacity: index === 1 ? 0.8 : 0.45
                    anchors.verticalCenter: parent.verticalCenter
                    rows: index === 1 ? [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."] : ["...#...", "...#...", ".#####.", "..###..", ".##.##."]
                    inks: ({ "#": index === 1 ? "#fffafc" : Theme.ink.toString() })
                }
            }
        }
    }

    Item {
        id: body
        anchors.top: head.bottom
        width: root.width
        height: Math.max(left.implicitHeight, right.implicitHeight) + more.height + 22
        Rectangle { width: Math.round(parent.width * 0.55); height: parent.height; color: Theme.surface }
        Rectangle { anchors.right: parent.right; width: parent.width - Math.round(parent.width * 0.55); height: parent.height; color: Qt.tint(Theme.raised, Theme.alpha(Theme.primary, 0.22)) }
        Column {
            id: left
            x: 6; y: 8
            width: Math.round(parent.width * 0.55) - 12
            spacing: 2
            Repeater {
                model: root.pinned
                Entry {
                    required property var modelData
                    readonly property var app: Apps.of(modelData.cmd)
                    tall: 44; strong: true; title: modelData.title; hint: app?.name ?? modelData.cmd; picture: Apps.icon(app)
                    onClicked: { if (app) Apps.launch(app); else { UI.close(); UI.sh(modelData.cmd); } }
                    onEntered: root.programs = root.query !== ""
                }
            }
            Line {}
            Repeater {
                model: root.recent
                Entry { required property var modelData; title: modelData.name; picture: Apps.icon(modelData); onClicked: Apps.launch(modelData); onEntered: root.programs = root.query !== "" }
            }
        }
        Entry {
            id: more
            anchors { left: left.left; bottom: parent.bottom; bottomMargin: 6 }
            width: left.width
            strong: true; lit: root.programs; title: "All Programs"; icon: "󰀻"
            onClicked: root.programs = true
            onEntered: root.programs = true
            PixelArt {
                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                dot: 2
                rows: ["#...", "##..", "###.", "####", "###.", "##..", "#..."]
                inks: ({ "#": (more.on ? Theme.ink : Theme.primary).toString() })
            }
        }
        Column {
            id: right
            x: Math.round(parent.width * 0.55) + 6; y: 8
            width: parent.width - x - 6
            spacing: 2
            Entry { strong: true; icon: "󰈙"; title: "My Documents"; onClicked: root.folder(StandardPaths.DocumentsLocation) }
            Entry { strong: true; icon: "󰋩"; title: "My Pictures"; onClicked: root.folder(StandardPaths.PicturesLocation) }
            Entry { strong: true; icon: "󰝚"; title: "My Music"; onClicked: root.folder(StandardPaths.MusicLocation) }
            Entry { strong: true; icon: "󰉍"; title: "Downloads"; onClicked: root.folder(StandardPaths.DownloadLocation) }
            Entry { strong: true; icon: "󰟀"; title: "My Computer"; onClicked: UI.open("dashboard", UI.screen) }
            Line {}
            Entry { icon: "󰒓"; title: "Control Panel"; onClicked: UI.settings() }
            Entry { icon: "󰸉"; title: "Wallpaper"; onClicked: UI.settings("Wallpaper") }
            Entry { icon: "󰓅"; title: "Task Manager"; onClicked: UI.open("resources", UI.screen) }
            Line {}
            Entry { icon: "󰋗"; title: "Help"; onClicked: UI.open("shortcuts", UI.screen) }
            Entry { icon: "󰜎"; title: "Run…"; onClicked: UI.open("launcher", UI.screen) }
        }
    }

    Strip {
        id: foot
        anchors.top: body.bottom
        height: 46
        bottomLeftRadius: Math.max(0, Theme.radius - root.edge); bottomRightRadius: bottomLeftRadius
        Row {
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            spacing: 18
            Push { visible: root.ask !== "off"; tone: "#ffd98a"; icon: "󰍃"; text: root.ask === "out" ? "Sure?" : "Log Off"; onClicked: root.ask === "out" ? UI.power("out") : root.sure("out") }
            Push { visible: root.ask !== "off"; tone: Theme.error; icon: "󰐥"; text: "Turn Off Computer"; onClicked: root.sure("off") }
            Push { visible: root.ask === "off"; tone: "#ffd98a"; icon: "󰌾"; text: "Lock"; onClicked: UI.power("lock") }
            Push { visible: root.ask === "off"; tone: "#b9e6b0"; icon: "󰜉"; text: "Restart"; onClicked: UI.power("boot") }
            Push { visible: root.ask === "off"; tone: Theme.error; icon: "󰐥"; text: "Turn Off"; onClicked: UI.power("off") }
        }
    }

    // flies out to the right
    Frame {
        visible: root.programs
        x: Math.round(root.width * 0.55) - 4
        y: root.height - foot.height - height + 4
        width: 300; height: body.height - 8
        Label {
            id: note
            x: 14; y: 10; width: parent.width - 28
            text: root.query ? "Search: " + root.query : "All Programs"; size: 13; font.bold: true; color: Theme.primary
        }
        ListView {
            id: all
            anchors { fill: parent; margins: 6; topMargin: 36 }
            clip: true
            model: root.found
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            delegate: Entry {
                required property var modelData
                required property int index
                width: all.width; tall: 32
                lit: ListView.isCurrentItem && root.query !== ""
                title: modelData.name; picture: Apps.icon(modelData)
                onClicked: Apps.launch(modelData)
            }
        }
        Label { visible: all.count === 0; x: 14; y: 44; text: "Nothing found."; size: 13; color: Theme.muted }
    }
}
