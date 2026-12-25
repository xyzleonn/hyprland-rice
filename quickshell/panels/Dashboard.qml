import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs

Item {
    id: root
    implicitWidth: 440
    implicitHeight: body.implicitHeight + power.implicitHeight + 12
    Component.onCompleted: { Stats.viewers++; AiUsage.viewers++; GitHub.refresh(); Todos.refresh(); }
    Component.onDestruction: { Stats.viewers--; AiUsage.viewers--; }

    property string confirm: ""
    Timer { id: forget; interval: 3000; onTriggered: root.confirm = "" }
    // log off, reboot and power off ask once more
    function ask(what) {
        if (confirm === what) { UI.power(what); return; }
        confirm = what;
        forget.restart();
    }

    // to-dos ticked here stay, struck through, until the dashboard is closed
    property var ticked: []
    readonly property var todos: Todos.items.filter(t => !t.done || ticked.includes(t.line))
    function tick(t) {
        if (!t.done) ticked = [...ticked, t.line];
        Todos.toggle(t);
    }

    // The boxes below the header: two by two, all square.
    readonly property real gap: 10
    readonly property real box: (width - gap) / 2
    component Tile: Rectangle {
        id: tile
        property string icon
        property string title
        property string sub
        property bool on: false
        signal clicked()
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 1
        Layout.preferredHeight: 1
        radius: Theme.radius
        color: on ? Theme.primary : area.containsMouse ? Theme.cardHover : Theme.card
        Behavior on color { ColorAnimation { duration: Theme.fast } }
        Icon { x: 11; y: 11; text: tile.icon; size: 22; color: tile.on ? Theme.ink : Theme.primary }
        Column {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 11; rightMargin: 6; bottomMargin: 10 }
            Label { width: parent.width; text: tile.title; size: 12; font.bold: true; color: tile.on ? Theme.ink : Theme.text }
            Label { width: parent.width; text: tile.sub; size: 11; color: tile.on ? Theme.alpha(Theme.ink, 0.8) : Theme.muted }
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tile.clicked() }
    }
    // Heading that folds the section below it. Config.s.hubFolded remembers what is closed.
    component Fold: Item {
        id: fold
        property string key
        property string title
        property string info: ""
        readonly property bool open: !Config.s.hubFolded.includes(key)
        default property alias extra: line.data
        width: parent?.width ?? 0
        implicitHeight: 28
        function toggle() { Config.set("hubFolded", open ? [...Config.s.hubFolded, key] : Config.s.hubFolded.filter(k => k !== key)); }
        MouseArea { id: head; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: fold.toggle() }
        RowLayout {
            id: line
            anchors.fill: parent
            spacing: 8
            Icon { text: "󰅀"; size: 16; color: head.containsMouse ? Theme.primary : Theme.muted; rotation: fold.open ? 0 : -90; Behavior on rotation { NumberAnimation { duration: Theme.fast } } }
            Label { Layout.fillWidth: true; text: fold.title; font.bold: true }
            Label { visible: text !== ""; text: fold.info; size: 12; color: Theme.muted }
        }
    }
    component Meter: Column {
        id: meter
        property string name
        property real value
        property string info
        property string extra: ""
        width: parent?.width ?? 0
        spacing: 6
        RowLayout {
            width: parent.width
            spacing: 8
            Label { Layout.fillWidth: true; text: meter.name; size: 12; color: Theme.muted }
            Label { visible: text !== ""; text: meter.extra; size: 12; color: Theme.muted }
            Label { text: meter.info; size: 16; font.bold: true }
        }
        Rectangle {
            width: parent.width; height: 8; radius: Theme.round(4); color: Theme.line
            Rectangle {
                height: 8; radius: Theme.round(4); color: meter.value > 0.9 ? Theme.error : Theme.primary
                width: Math.max(8, parent.width * Math.min(1, meter.value))
                Behavior on width { NumberAnimation { duration: Theme.slow } }
            }
        }
    }
    component Volume: RowLayout {
        id: vol
        property var node
        property string icon
        property string name: ""
        readonly property bool muted: node?.audio?.muted ?? false
        width: parent?.width ?? 0
        spacing: 10
        Button { icon: vol.icon; flat: true; implicitWidth: 34; implicitHeight: 30; onClicked: Audio.toggleMute(vol.node) }
        Label { visible: vol.name !== ""; text: vol.name; size: 13; Layout.preferredWidth: 110 }
        Slider { Layout.fillWidth: true; value: (vol.node?.audio?.volume ?? 0) * 100; dimmed: vol.muted; onMoved: v => Audio.setVolume(vol.node, v / 100) }
        Label { text: Math.round((vol.node?.audio?.volume ?? 0) * 100); size: 12; color: Theme.muted; Layout.preferredWidth: 26; horizontalAlignment: Text.AlignRight }
    }

    Scroll {
        id: body
        implicitHeight: contentHeight
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: power.top; bottomMargin: 12 }

        RowLayout {
            width: parent.width
            spacing: 12
            AvatarPicture {
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: UI.settings("Avatar") }
            }
            Column {
                Layout.fillWidth: true
                Label { text: "Hello " + Quickshell.env("USER"); size: 18; font.bold: true }
                Label { text: Stats.uptime ? "Up for " + Stats.uptime : ""; size: 13; color: Theme.muted }
            }
            Button {
                id: again
                flat: true
                enabled: !busy
                readonly property bool busy: UI.refreshing || AiUsage.asking
                icon: busy ? "󰦖" : "󰑐"
                onClicked: UI.refresh()
            }
            Button { icon: "󰒓"; text: "Settings"; onClicked: UI.settings() }
        }

        Grid {
            columns: 2
            spacing: root.gap

            // quick switches
            GridLayout {
                width: root.box; height: root.box
                columns: 2
                columnSpacing: root.gap; rowSpacing: root.gap
                Tile { icon: "󰔛"; title: "Focus"; sub: Focus.running ? (Focus.onBreak ? "Break " : "") + Focus.clock : Config.s.focusMinutes + " min"; on: Focus.running; onClicked: Focus.toggle() }
                Tile { icon: Notifs.dnd ? "󰂛" : "󰂚"; title: "DND"; sub: Notifs.dnd ? "On" : "Off"; on: Notifs.dnd; onClicked: Notifs.dnd = !Notifs.dnd }
                Tile { icon: "󰖔"; title: "Night light"; sub: Night.active ? "On" : Night.timed ? "Scheduled" : "Off"; on: Night.active; onClicked: Night.toggle() }
                Tile {
                    icon: Bt.connected.length ? "󰂱" : Bt.on ? "󰂯" : "󰂲"
                    title: "Bluetooth"
                    sub: !Bt.adapter ? "No adapter" : !Bt.on ? "Off" : Bt.connected.length > 1 ? Bt.connected.length + " devices" : Bt.connected[0]?.name ?? "No device"
                    on: Bt.connected.length > 0
                    onClicked: UI.settings("Bluetooth")
                }
            }

            // media player on top of its cover
            ClippingRectangle {
                width: root.box; height: root.box
                radius: Theme.radius
                color: Theme.card
                Icon { visible: cover.status !== Image.Ready; anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 42 } text: "󰝚"; size: 44; color: Theme.muted }
                Image { id: cover; anchors.fill: parent; source: Media.player?.trackArtUrl ?? ""; sourceSize: Qt.size(430, 430); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: UI.open("player", UI.screen, UI.placeOf(parent)) }
                // keeps the text readable on any cover
                Rectangle {
                    visible: cover.status === Image.Ready
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.2; color: Theme.alpha(Theme.surface, 0) }
                        GradientStop { position: 0.6; color: Theme.alpha(Theme.surface, 0.85) }
                        GradientStop { position: 1; color: Theme.alpha(Theme.surface, 0.95) }
                    }
                }
                Column {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12 }
                    spacing: 2
                    Label { width: parent.width; text: Media.title || "Nothing playing"; font.bold: true }
                    Label { width: parent.width; text: Media.artist || Media.player?.identity || ""; size: 12; color: Theme.muted }
                    Item { width: 1; height: 4 }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 8
                        Button { flat: true; icon: "󰒮"; implicitHeight: 34; enabled: Media.player?.canGoPrevious ?? false; onClicked: Media.player.previous() }
                        Button { checked: true; icon: Media.player?.isPlaying ? "󰏤" : "󰐊"; implicitWidth: 52; implicitHeight: 34; enabled: Media.player !== null; onClicked: Media.player.togglePlaying() }
                        Button { flat: true; icon: "󰒭"; implicitHeight: 34; enabled: Media.player?.canGoNext ?? false; onClicked: Media.player.next() }
                    }
                }
            }

            Rectangle {
                width: root.box; height: root.box
                radius: Theme.radius
                color: Theme.card
                Column {
                    anchors { left: parent.left; right: parent.right; margins: 14; verticalCenter: parent.verticalCenter }
                    spacing: 22
                    Meter { name: "CPU"; value: Stats.cpu; info: Math.round(Stats.cpu * 100) + " %" }
                    Meter { name: "Memory"; value: Stats.mem; info: Stats.memUsed.toFixed(1) + " GB" }
                    Meter { visible: Stats.gpu >= 0; name: "GPU"; value: Stats.gpu; info: Math.round(Stats.gpu * 100) + " %"; extra: Stats.gpuTemp + "°" }
                }
            }

            Rectangle {
                width: root.box; height: root.box
                radius: Theme.radius
                color: Theme.card
                Heatmap { anchors { left: parent.left; right: parent.right; margins: 14; verticalCenter: parent.verticalCenter } }
            }
        }

        // everything below folds, an empty to-do list is only its field
        Fold {
            id: todoFold
            visible: root.todos.length > 0
            key: "todo"; title: "To-do"
            info: !open && Todos.open.length > 0 ? Todos.open.length : ""
            Button { visible: Todos.items.some(t => t.done); flat: true; text: "Clear done"; size: 13; implicitHeight: 28; onClicked: { root.ticked = []; Todos.clearDone(); } }
        }
        Card {
            visible: todoFold.visible && todoFold.open
            width: parent.width
            spacing: 2
            Repeater {
                model: root.todos
                Item {
                    id: task
                    required property var modelData
                    width: parent.width
                    implicitHeight: Math.max(28, what.implicitHeight + 8)
                    Icon { y: 6; text: task.modelData.done ? "󰄲" : "󰄱"; size: 16; color: task.modelData.done || pick.containsMouse ? Theme.primary : Theme.muted }
                    Label {
                        id: what
                        x: 28; width: parent.width - 28; height: parent.height
                        text: task.modelData.text; size: 13
                        wrapMode: Text.Wrap; maximumLineCount: 3
                        font.strikeout: task.modelData.done
                        color: task.modelData.done ? Theme.muted : Theme.text
                    }
                    MouseArea { id: pick; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.tick(task.modelData) }
                }
            }
        }
        Field {
            visible: !todoFold.visible || todoFold.open
            width: parent.width
            implicitHeight: 34
            size: 13
            icon: "󰐕"
            placeholder: "Add a to-do"
            onAccepted: { Todos.add(text); text = ""; }
        }

        Fold { id: soundFold; key: "sound"; title: "Sound"; info: open ? "" : Audio.muted ? "Muted" : Math.round(Audio.volume * 100) + " %" }
        Card {
            visible: soundFold.open
            width: parent.width
            spacing: 6
            Volume { node: Audio.sink; icon: Audio.icon(Audio.volume, Audio.muted) }
            Volume { visible: Audio.source !== null; node: Audio.source; icon: muted ? "󰍭" : "󰍬" }
            Repeater {
                model: Audio.streams
                Volume { required property var modelData; node: modelData; icon: muted ? "󰝟" : "󰲸"; name: Audio.title(modelData) }
            }
        }

        // AI limits, a click on the card opens the full panel
        Fold { id: usageFold; key: "usage"; title: "AI usage"; info: AiUsage.days.length ? AiUsage.count(AiUsage.days[AiUsage.days.length - 1].tokens) + " tokens today" : "" }
        Card {
            visible: usageFold.open
            width: parent.width
            color: usage.containsMouse ? Theme.cardHover : Theme.card
            MouseArea { id: usage; parent: limits.parent.parent; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: UI.open("usage", UI.screen) }
            Grid {
                id: limits
                width: parent.width
                columns: 2
                columnSpacing: 18; rowSpacing: 12
                readonly property real cell: (width - 18) / 2
                AiLimit { width: limits.cell; title: AiUsage.others.length ? "Claude 5 hours" : "5 hours"; limit: AiUsage.fiveHour }
                AiLimit { width: limits.cell; title: AiUsage.others.length ? "Claude Week" : "Week"; limit: AiUsage.week }
                Repeater {
                    model: [].concat(...AiUsage.others.map(t => t.windows.map(w => ({ title: t.name === "Codex" ? "Codex " + w.title : w.title, limit: w }))))
                    AiLimit { required property var modelData; width: limits.cell; title: modelData.title; limit: AiUsage.current(modelData.limit) }
                }
            }
        }

        Fold {
            id: notifFold
            key: "notifications"; title: "Notifications"
            info: !open && Notifs.count > 0 ? Notifs.count : ""
            Button { visible: Notifs.count > 0; flat: true; text: "Clear all"; size: 13; implicitHeight: 28; onClicked: Notifs.clear() }
        }
        Label { visible: notifFold.open && Notifs.count === 0; text: "Nothing new."; size: 13; color: Theme.muted }
        Repeater {
            model: ScriptModel { values: notifFold.open ? Notifs.all : [] }
            NotifCard { required property var modelData; width: parent.width; notif: modelData }
        }
    }

    RowLayout {
        id: power
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        spacing: 8
        uniformCellSizes: true
        Button { Layout.fillWidth: true; icon: "󰌾"; text: "Lock"; size: 13; implicitHeight: 42; onClicked: UI.power("lock") }
        Button { Layout.fillWidth: true; icon: "󰍃"; text: root.confirm === "out" ? "Sure?" : "Log off"; checked: root.confirm === "out"; size: 13; implicitHeight: 42; onClicked: root.ask("out") }
        Button { Layout.fillWidth: true; icon: "󰜉"; text: root.confirm === "boot" ? "Sure?" : "Reboot"; checked: root.confirm === "boot"; size: 13; implicitHeight: 42; onClicked: root.ask("boot") }
        Button { Layout.fillWidth: true; danger: true; icon: "󰐥"; text: root.confirm === "off" ? "Sure?" : "Power off"; checked: root.confirm === "off"; size: 13; implicitHeight: 42; onClicked: root.ask("off") }
    }
}
