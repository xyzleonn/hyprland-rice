import Quickshell
import Quickshell.Wayland
import QtQuick

// One see-through window over the monitor holds whichever panel is open.
// A click next to the panel or Esc closes it.
PanelWindow {
    id: win
    required property var modelData
    readonly property bool active: UI.panel !== "" && UI.screen === modelData.name
    // stays loaded while it fades out
    property string shown: ""
    onActiveChanged: { if (active) { hide.stop(); shown = UI.panel; } else hide.restart(); }
    Connections { target: UI; function onPanelChanged() { if (win.active) win.shown = UI.panel; } }
    Timer { id: hide; interval: Theme.fast; onTriggered: win.shown = "" }

    screen: modelData
    visible: shown !== ""
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rice-panel"
    WlrLayershell.keyboardFocus: active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: UI.close() }

    readonly property var spots: ({ start: "start", wallpapers: "bottom", looks: "bottom", dashboard: "left", calendar: "top", tray: "right", notifications: "right", sound: "right", usage: "right", player: "right", resources: "right", framegen: "right", equalizer: "right", focus: "right", dockMenu: "bottom" })
    // only shown by themes with title bars
    readonly property var titles: ({ dashboard: "My Computer", calendar: "Calendar", notifications: "Notifications", sound: "Sound", usage: "AI usage", player: "Media Player",
        resources: "Task Manager", framegen: "Frame generation", equalizer: "Equalizer", focus: "Focus", launcher: "Run", wallpapers: "Wallpaper", looks: "Looks", overview: "Workspaces", switcher: "Windows", clipboard: "Clipboard", shortcuts: "Help", screenshot: "Screenshot", share: "Share", ask: "Claude" })
    readonly property var plainTitles: ({ dashboard: "Dashboard", launcher: "Launcher", resources: "Resources", player: "Player", shortcuts: "Shortcuts" })
    readonly property string spot: spots[shown] ?? "middle"

    FocusScope {
        id: scope
        focus: true
        width: box.width; height: box.height
        readonly property var near: UI.anchor && win.spots[win.shown] ? UI.beside(UI.anchor, width, height, win.width, win.height - (UI.anchor.y > win.height / 2 ? 0 : UI.taskbar)) : null
        x: win.spot === "start" ? 0 : near ? near.x : win.spot === "left" ? Dock.sideRoom("left") - 12 : win.spot === "right" ? win.width - width - Dock.sideRoom("right") + 12 : Math.round((win.width - width) / 2)
        y: win.spot === "start" ? win.height - height - UI.taskbar : near ? near.y : win.spot === "bottom" ? win.height - height - UI.taskbar - (Theme.barBottom ? UI.barRoom : 24) : win.spot === "middle" ? Math.round(Math.max(UI.barRoom, (win.height - height) / 2 - 40))
            : Theme.barBottom ? win.height - height - UI.barRoom : UI.barRoom
        opacity: win.active ? 1 : 0
        scale: win.active ? 1 : 0.97
        transformOrigin: win.spot === "start" ? Item.BottomLeft : near ? (near.y > UI.anchor.y ? Item.Top : Item.Bottom) : Theme.barBottom ? Item.Bottom : win.spot === "left" ? Item.TopLeft : win.spot === "right" ? Item.TopRight : win.spot === "top" ? Item.Top : Item.Center
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        Behavior on scale { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
        Keys.onEscapePressed: UI.close()

        Frame {
            id: box
            readonly property int head: Theme.titled && win.titles[win.shown] ? Theme.pixel ? 36 : 30 : 0
            // most panels keep some room to the border
            readonly property int edge: (loader.item?.edge ?? 16) + (Theme.lantern ? 14 : Theme.pixel ? 4 : 0)
            readonly property int room: win.height - UI.barRoom - UI.taskbar - 20
            width: loader.item ? Math.min(win.width - 24, (loader.item.panelWidth ?? loader.item.implicitWidth) + 2 * edge) : 0
            height: loader.item ? Math.min(room, loader.item.implicitHeight + 2 * edge + head) : 0
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
            XpTitle {
                visible: box.head > 0
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: box.line }
                height: box.head - box.line
                topLeftRadius: Math.max(0, box.radius - box.line); topRightRadius: topLeftRadius
                text: (Theme.pixel ? win.plainTitles[win.shown] : "") || (win.titles[win.shown] ?? "")
                onClosed: UI.close()
            }
            Loader {
                id: loader
                focus: true
                anchors { fill: parent; margins: box.edge; topMargin: box.edge + box.head }
                source: win.shown ? Qt.resolvedUrl("panels/" + win.shown.charAt(0).toUpperCase() + win.shown.slice(1) + ".qml") : ""
            }
        }
    }
}
