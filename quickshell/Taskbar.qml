import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick

// Taskbar of the kawaii XP theme: start, quick launch, open windows, clock.
// The bar at the top leaves out what is already here.
PanelWindow {
    id: bar
    required property var modelData
    readonly property string name: modelData.name
    readonly property bool compact: width < 1400

    screen: modelData
    anchors { bottom: true; left: true; right: true }
    implicitHeight: UI.taskbar
    color: "transparent"
    WlrLayershell.namespace: "rice-taskbar"

    function place(item) { return UI.placeOf(item, 0, bar.screen.height - bar.height); }

    component Shine: Gradient {
        id: shine
        property color base
        property bool down: false
        GradientStop { position: 0; color: shine.down ? Qt.darker(shine.base, 1.4) : Qt.lighter(shine.base, 1.45) }
        GradientStop { position: 0.12; color: shine.down ? Qt.darker(shine.base, 1.2) : Qt.lighter(shine.base, 1.12) }
        GradientStop { position: 0.55; color: shine.base }
        GradientStop { position: 1; color: shine.down ? Qt.lighter(shine.base, 1.05) : Qt.darker(shine.base, 1.3) }
    }
    readonly property color base: Qt.tint(Theme.raised, Theme.alpha(Theme.primary, Theme.dark ? 0.5 : 0.6))
    Rectangle { anchors.fill: parent; gradient: Shine { base: bar.base } }

    Rectangle {
        id: start
        readonly property bool open: UI.panel === "start" && UI.screen === bar.name
        width: face.implicitWidth + 32; height: parent.height
        topRightRadius: 16; bottomRightRadius: 16
        gradient: Shine { base: startArea.containsMouse && !start.open ? Qt.lighter(Theme.primary, 1.1) : Theme.primary; down: start.open || startArea.pressed }
        border { width: 1; color: Qt.darker(Theme.primary, 1.6) }
        Row {
            id: face
            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 9
            PixelArt {
                anchors.verticalCenter: parent.verticalCenter
                dot: 2
                // the bunny of the notes, only the head
                rows: ["..##.....##..", ".#ww#...#ww#.", ".#wp#...#pw#.", ".#wp#...#pw#.", ".#wwwwwwwww#.", "#wwwwwwwwwww#", "#wwewwwwweww#", "#wwewwwwweww#", "#wppwwmwwppw#", ".#wwwwwwwww#.", "..#########.."]
                inks: ({ "#": Qt.darker(Theme.primary, 2.2).toString(), w: "#fffafc", e: "#4a4466", p: "#ffa9c4", m: "#e07a9b" })
            }
            Label { text: "start"; size: 19; font { bold: true; italic: true } color: Theme.ink; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea {
            id: startArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: e => e.button === Qt.RightButton ? UI.settings() : UI.toggle("start", bar.name)
        }
    }

    // browser, files and terminal from the settings
    Row {
        id: quick
        anchors { left: start.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 2
        Repeater {
            model: [Config.s.browser, Config.s.files, Config.s.terminal].filter(c => c)
            Rectangle {
                id: pin
                required property string modelData
                readonly property var app: Apps.of(modelData)
                width: 30; height: 30; radius: 4
                color: pinArea.containsMouse ? Theme.alpha(Theme.text, 0.2) : "transparent"
                IconImage { anchors.centerIn: parent; implicitSize: 22; source: Apps.icon(pin.app) }
                MouseArea { id: pinArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pin.app ? Apps.launch(pin.app) : UI.sh(pin.modelData) }
            }
        }
    }
    Row {
        id: grip
        anchors { left: quick.right; leftMargin: 8; verticalCenter: parent.verticalCenter }
        Rectangle { width: 1; height: 26; color: Theme.alpha("#000000", 0.35) }
        Rectangle { width: 1; height: 26; color: Theme.alpha("#ffffff", 0.35) }
    }

    // windows on this monitor: left goes there, the middle button closes
    Row {
        id: tasks
        anchors { left: grip.right; leftMargin: 8; right: tray.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 4
        clip: true
        readonly property real cell: Math.min(bar.compact ? 160 : 200, Math.max(34, (width + spacing) / Math.max(1, list.count) - spacing))
        Repeater {
            id: list
            model: ScriptModel {
                values: Hyprland.toplevels.values.filter(t => t.monitor?.name === bar.name && t.workspace?.id > 0)
                    .sort((a, b) => a.workspace.id - b.workspace.id || a.address.localeCompare(b.address))
            }
            Rectangle {
                id: task
                required property var modelData
                readonly property bool active: Hyprland.activeToplevel === modelData
                width: tasks.cell; height: 31; radius: 4
                gradient: Shine {
                    base: task.modelData.urgent ? Theme.error : Qt.tint(bar.base, Theme.alpha(Theme.primary, taskArea.containsMouse ? 0.4 : 0.2))
                    down: task.active
                }
                border { width: 1; color: Theme.alpha("#000000", 0.3) }
                IconImage { id: ico; anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter } implicitSize: 18; source: Apps.windowIcon(task.modelData.wayland?.appId, task.modelData.title) }
                Label {
                    visible: width > 14
                    anchors { left: ico.right; leftMargin: 7; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    text: task.modelData.title; size: 13; font.bold: task.active
                }
                MouseArea {
                    id: taskArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: e => e.button === Qt.MiddleButton ? task.modelData.wayland?.close() : task.modelData.wayland?.activate()
                }
            }
        }
    }

    Rectangle {
        id: tray
        anchors.right: parent.right
        width: texts.implicitWidth + 28; height: parent.height
        gradient: Shine { base: Qt.tint(bar.base, Theme.alpha(Theme.primary, trayArea.containsMouse ? 0.5 : 0.35)) }
        Rectangle { width: 1; height: parent.height; color: Theme.alpha("#000000", 0.4) }
        Rectangle { x: 1; width: 1; height: parent.height; color: Theme.alpha("#ffffff", 0.35) }
        Column {
            id: texts
            anchors.centerIn: parent
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(clock.date, UI.clockFormat); size: 14; font.bold: true }
            Label { visible: Config.s.barDate && Config.s.clockFormat === ""; anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale("en_GB").toString(clock.date, "ddd d MMM"); size: 11 }
        }
        SystemClock { id: clock; precision: Config.s.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }
        MouseArea { id: trayArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: UI.toggle("calendar", bar.name, bar.place(tray)) }
    }
}
