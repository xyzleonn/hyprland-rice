import Quickshell
import QtQuick

// What lies on the wallpaper of one monitor: widgets, the right click menu and the edit mode.
Item {
    id: root
    property string screenName
    // false while windows cover the desktop
    property bool seen: true
    readonly property bool editing: Widgets.editing === screenName && screenName !== ""

    function menu(x, y) { popup.x = Math.min(x, width - popup.width - 8); popup.y = Math.min(y, height - popup.height - 8); popup.visible = true; }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => e.button === Qt.RightButton ? root.menu(e.x, e.y) : popup.visible = false
    }

    Item {
        id: room
        anchors {
            fill: parent; margins: 24
            topMargin: Theme.barBottom ? 24 : UI.barRoom + 12
            bottomMargin: (Theme.barBottom ? UI.barRoom + 12 : 24) + UI.taskbar
            leftMargin: Dock.sideRoom("left"); rightMargin: Dock.sideRoom("right")
        }
        // the big clock of some themes, where the widgets leave room for it
        Loader {
            id: big
            active: Widgets.bigClock(root.screenName) && root.seen
            source: Theme.lantern ? "LanternClock.qml" : "PixelClock.qml"
            onLoaded: item.screenName = Qt.binding(() => root.screenName)
            readonly property var spot: {
                const w = width, h = height, r = room.width - w, wide = room.width > room.height;
                const spots = !Theme.lantern ? [[r, 0], [0, 0], [r / 2, 0]] : wide ? [[Math.max(0, room.width * 0.265 - w / 2), room.height * 0.05], [r / 2, room.height * 0.05], [r, room.height * 0.05]] : [[r / 2, room.height * 0.06], [r / 2, room.height * 0.4]];
                const boxes = Array.from({ length: lying.count }, (_, i) => lying.itemAt(i)).filter(b => b);
                const lap = ([x, y]) => boxes.reduce((sum, b) => sum + Math.max(0, Math.min(x + w, b.x + b.width) - Math.max(x, b.x)) * Math.max(0, Math.min(y + h, b.y + b.height) - Math.max(y, b.y)), 0);
                return spots.reduce((best, s) => lap(s) < lap(best) ? s : best);
            }
            x: Math.round(spot[0]); y: Math.round(spot[1])
        }
        Repeater {
            id: lying
            model: ScriptModel { values: Widgets.ids(root.screenName) }
            Frame {
                id: box
                required property string modelData
                readonly property var entry: Widgets.get(modelData)
                readonly property string kind: entry?.kind ?? ""
                readonly property real freeX: Math.max(0, room.width - width)
                readonly property real freeY: Math.max(0, room.height - height)
                // while it is dragged
                property bool moving: false
                property real px
                property real py
                width: (part.item?.width ?? 0) + 32
                height: (part.item?.implicitHeight ?? 0) + 32
                x: moving ? px : Math.round(Widgets.part(entry?.x) * freeX)
                y: moving ? py : Math.round(Widgets.part(entry?.y) * freeY)
                z: moving ? 1 : 0
                // there is no blur behind it, so it never gets too thin to read
                fill: Theme.alpha(Theme.surface, Math.max(0.7, Theme.glassAlpha))
                border.width: root.editing ? 2 : Theme.style ? 0 : Theme.border
                border.color: root.editing ? Theme.primary : Theme.alpha(Theme.primary, 0.6)

                Loader {
                    id: part
                    enabled: !root.editing
                    x: 16; y: 16
                    source: box.kind ? Qt.resolvedUrl("widgets/" + box.kind.charAt(0).toUpperCase() + box.kind.slice(1) + "Widget.qml") : ""
                    onLoaded: {
                        item.widget = Qt.binding(() => box.entry);
                        item.awake = Qt.binding(() => root.seen && !Game.open);
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    visible: root.editing
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property point grip
                    onPressed: e => { grip = Qt.point(e.x, e.y); box.px = box.x; box.py = box.y; box.moving = true; }
                    onPositionChanged: e => {
                        if (!pressed) return;
                        const p = mapToItem(room, e.x - grip.x, e.y - grip.y);
                        const snap = (v, most) => v > most - 8 ? most : Math.max(0, Math.round(v / 8) * 8);
                        box.px = snap(p.x, box.freeX);
                        box.py = snap(p.y, box.freeY);
                    }
                    onReleased: {
                        Widgets.change(box.modelData, { x: box.freeX ? box.px / box.freeX : 0, y: box.freeY ? box.py / box.freeY : 0 });
                        box.moving = false;
                    }
                    onCanceled: box.moving = false
                }
                Button {
                    visible: root.editing
                    anchors { right: parent.right; top: parent.top; margins: 6 }
                    implicitWidth: 28; implicitHeight: 28
                    checked: true; danger: true; icon: "󰅖"; size: 11
                    onClicked: Widgets.remove(box.modelData)
                }
                Button {
                    visible: root.editing && box.kind === "note"
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; margins: 6 }
                    implicitHeight: 28
                    checked: true; icon: "󰑐"; size: 12
                    text: box.kind === "note" ? part.item?.choice ?? "" : ""
                    onClicked: part.item.turn()
                }
            }
        }
    }

    // ---- edit mode ----
    Frame {
        visible: root.editing
        x: Math.round((parent.width - width) / 2); y: Math.round((parent.height - height) / 2)
        z: 2
        width: tools.width + 32; height: tools.height + 32
        DragHandler {} // it may lie on a widget
        fill: Theme.surface
        Column {
            id: tools
            x: 16; y: 16
            spacing: 12
            Label { text: "Drag the widgets, or add more"; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
            Grid {
                columns: 3; spacing: 8
                Repeater {
                    model: Object.keys(Widgets.kinds)
                    Button {
                        required property string modelData
                        width: 130
                        icon: Widgets.kinds[modelData].icon; text: Widgets.kinds[modelData].name; size: 13
                        onClicked: Widgets.add(modelData, root.screenName)
                    }
                }
            }
            Button { text: "Done"; checked: true; anchors.horizontalCenter: parent.horizontalCenter; onClicked: Widgets.editing = "" }
        }
    }

    // ---- right click ----
    Frame {
        id: popup
        visible: false
        z: 3
        width: 220; height: items.height + 16
        fill: Theme.alpha(Theme.surface, Math.max(0.9, Theme.glassAlpha))
        HoverHandler { id: over }
        // a click into a window does not reach the desktop, so it also goes by itself
        Timer { interval: 3000; running: popup.visible && !over.hovered; onTriggered: popup.visible = false }
        component Entry: Rectangle {
            property string icon
            property string text
            signal clicked()
            width: parent.width; height: 36
            radius: Theme.radiusSmall
            color: area.containsMouse ? Theme.cardHover : "transparent"
            Icon { x: 12; height: parent.height; text: parent.icon; color: Theme.secondary }
            Label { x: 40; width: parent.width - 48; height: parent.height; text: parent.text; size: 13 }
            MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { popup.visible = false; parent.clicked(); } }
        }
        Column {
            id: items
            x: 8; y: 8; width: parent.width - 16
            Entry { icon: root.editing ? "󰄬" : "󰕮"; text: root.editing ? "Done" : "Edit widgets"; onClicked: Widgets.editing = root.editing ? "" : root.screenName }
            Entry { icon: "󰸉"; text: "Change wallpaper"; onClicked: UI.settings("Wallpaper") }
            Entry { icon: "󰒝"; text: "Random wallpaper"; onClicked: Wall.random(root.screenName) }
            Entry { icon: "󰒓"; text: "Settings"; onClicked: UI.settings("Appearance") }
        }
    }
}
