import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import qs

// Every workspace of every monitor in small. Drag a window to another one, click goes there.
Scroll {
    id: root
    readonly property real room: (Quickshell.screens.find(s => s.name === UI.screen)?.width ?? 1920) - 100
    readonly property int panelWidth: Math.max(420, Math.min(room, rows.implicitWidth))
    readonly property int high: 200
    implicitHeight: contentHeight
    focus: true

    // { monitor, id, n, ws } in the order they are shown, "ws: null" is a new one
    readonly property var cells: Spaces.monitors.filter(m => Hyprland.monitors.values.some(x => x.name === m)).map(name => {
        const own = Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor?.name === name).sort((a, b) => a.id - b.id)
            .map(w => ({ monitor: name, id: w.id, ws: w }));
        const next = Spaces.free(name);
        return { name, list: next > 0 ? [...own, { monitor: name, id: next, ws: null }] : own };
    })
    readonly property var flat: cells.reduce((all, c) => all.concat(c.list), [])
    property int chosen: 0
    Component.onCompleted: {
        Hyprland.refreshToplevels(); Hyprland.refreshMonitors();
        chosen = Math.max(0, flat.findIndex(c => c.id === Hyprland.focusedWorkspace?.id));
        forceActiveFocus();
    }
    // sizes and places come from Hyprland and only when asked
    Connections { target: Hyprland; function onRawEvent(e) { if (/^(movewindow|openwindow|closewindow|changefloating|fullscreen)/.test(e.name)) again.restart(); } }
    Timer { id: again; interval: 120; onTriggered: Hyprland.refreshToplevels() }

    function open(cell) { const id = cell.id, monitor = cell.monitor; UI.close(); Spaces.later(() => Spaces.go(id, monitor)); }
    function row(by) {
        const c = flat[chosen], r = cells.findIndex(x => x.name === c?.monitor), next = cells[r + by];
        if (!next) return;
        const at = cells[r].list.findIndex(x => x.id === c.id);
        chosen = flat.indexOf(next.list[Math.min(at, next.list.length - 1)]);
    }
    Keys.onPressed: e => {
        const by = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Tab]: 1, [Qt.Key_Backtab]: -1 }[e.key];
        if (by && flat.length) chosen = (chosen + by + flat.length) % flat.length;
        else if (e.key === Qt.Key_Up) row(-1);
        else if (e.key === Qt.Key_Down) row(1);
        else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) && flat[chosen]) open(flat[chosen]);
        else if (e.key >= Qt.Key_0 && e.key <= Qt.Key_9) {
            const name = flat[chosen]?.monitor ?? UI.screen;
            open({ monitor: name, id: Spaces.id(Math.max(0, Spaces.monitors.indexOf(name)), e.key === Qt.Key_0 ? 10 : e.key - Qt.Key_0) });
        } else return;
        e.accepted = true;
    }

    Column {
        id: rows
        spacing: 14
        Repeater {
            model: root.cells
            Column {
                id: mon
                required property var modelData
                readonly property var screen: Quickshell.screens.find(s => s.name === modelData.name)
                readonly property real scale_: root.high / (screen?.height ?? 1080)
                spacing: 6
                Label { visible: root.cells.length > 1; text: Spaces.monitorTitle(Spaces.monitors.indexOf(mon.modelData.name)); size: 13; color: Theme.muted }
                Flow {
                    width: Math.min(root.room, implicitWidth_)
                    readonly property real implicitWidth_: mon.modelData.list.length * (Math.round((mon.screen?.width ?? 1920) * mon.scale_) + spacing) - spacing
                    spacing: 10
                    Repeater {
                        model: ScriptModel { values: mon.modelData.list; objectProp: "id" }
                        Rectangle {
                            id: cell
                            required property var modelData
                            readonly property bool chosen: (root.flat[root.chosen]?.id ?? 0) === modelData.id
                            readonly property var windows: modelData.ws?.toplevels.values ?? []
                            width: Math.round((mon.screen?.width ?? 1920) * mon.scale_); height: root.high
                            radius: Theme.radiusSmall
                            color: Theme.raised
                            z: dragged ? 5 : 0
                            property bool dragged: false
                            ClippingRectangle {
                                anchors.fill: parent
                                radius: parent.radius
                                color: "transparent"
                                Image { anchors.fill: parent; opacity: cell.modelData.ws ? 0.55 : 0.2; source: Wall.url(Wall.of(mon.modelData.name)); sourceSize.height: root.high * 2; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                            }
                            Icon { visible: !cell.modelData.ws; anchors.centerIn: parent; text: "󰐕"; size: 30; color: Theme.text }
                            MouseArea {
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onPositionChanged: root.chosen = root.flat.findIndex(c => c.id === cell.modelData.id)
                                onClicked: root.open(cell.modelData)
                            }
                            DropArea { id: drop; anchors.fill: parent; keys: ["rice-window"]; onDropped: e => { if (e.source.home !== cell.modelData.id) Spaces.send(e.source.address, cell.modelData.id); } }
                            Repeater {
                                model: ScriptModel { values: cell.windows.filter(w => !w.lastIpcObject?.hidden) } // of tabs only the one in front
                                Item {
                                    id: slot
                                    required property var modelData
                                    readonly property var o: modelData.lastIpcObject
                                    x: ((o?.at?.[0] ?? 0) - (mon.screen?.x ?? 0)) * mon.scale_; y: ((o?.at?.[1] ?? 0) - (mon.screen?.y ?? 0)) * mon.scale_
                                    width: Math.max(24, (o?.size?.[0] ?? 400) * mon.scale_); height: Math.max(18, (o?.size?.[1] ?? 300) * mon.scale_)
                                    z: hold.drag.active ? 10 : o?.floating ? 2 : 1
                                    Rectangle {
                                        id: win
                                        readonly property string address: slot.modelData.address
                                        readonly property int home: cell.modelData.id
                                        width: parent.width; height: parent.height
                                        radius: 4
                                        color: Theme.surface
                                        border { width: hold.containsMouse || hold.drag.active ? 2 : 1; color: hold.containsMouse || hold.drag.active ? Theme.primary : Theme.outline }
                                        opacity: hold.drag.active ? 0.85 : 1
                                        ScreencopyView { id: view; anchors { fill: parent; margins: 1 } captureSource: slot.modelData.wayland }
                                        IconImage { anchors.centerIn: parent; implicitSize: Math.min(32, parent.height - 6); source: Apps.windowIcon(slot.modelData.wayland?.appId ?? slot.o?.class, slot.modelData.title) }
                                        Drag.active: hold.drag.active
                                        Drag.keys: ["rice-window"]
                                        Drag.source: win
                                        Drag.hotSpot: Qt.point(width / 2, height / 2)
                                        MouseArea {
                                            id: hold
                                            anchors.fill: parent; hoverEnabled: true; cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                            drag.target: win
                                            preventStealing: true
                                            drag.onActiveChanged: cell.dragged = drag.active
                                            onReleased: { if (drag.active) win.Drag.drop(); win.x = 0; win.y = 0; }
                                            onClicked: e => { if (e.button === Qt.MiddleButton) slot.modelData.wayland?.close(); else { const w = slot.modelData.wayland; UI.close(); Spaces.later(() => w?.activate()); } }
                                        }
                                    }
                                }
                            }
                            Rectangle { anchors.fill: parent; radius: parent.radius; color: "transparent"; border { width: cell.chosen || drop.containsDrag ? 3 : 0; color: drop.containsDrag ? Theme.tertiary : Theme.primary } }
                            Rectangle {
                                z: 8
                                anchors { left: parent.left; top: parent.top; margins: 6 }
                                width: 22; height: 22; radius: Theme.round(11); color: Theme.alpha(Theme.surface, 0.8)
                                Label { anchors.centerIn: parent; text: Spaces.place(cell.modelData.id).n; size: 12; font.bold: cell.modelData.ws?.active ?? false }
                            }
                        }
                    }
                }
            }
        }
        Label { text: "Drag moves a window, middle click closes it, 1 to 0 goes to a workspace of the monitor"; size: 12; color: Theme.muted }
    }
}
