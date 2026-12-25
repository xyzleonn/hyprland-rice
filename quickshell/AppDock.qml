import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import "DockWave.js" as Wave

// Dock for every theme that has no taskbar or hotbar of its own. Which apps it holds is in Dock.qml, how it looks in the settings (Dock).
PanelWindow {
    id: dock
    required property var modelData
    readonly property string name: modelData.name
    readonly property string side: Dock.side
    readonly property bool tall: side !== "bottom"
    readonly property bool full: Config.s.dockShape === "full"
    readonly property bool attached: Config.s.dockShape === "attached"
    readonly property real most: Math.max(1, Math.min(2, Config.s.dockZoom / 100))
    // room for a bar that hides below it
    readonly property int lift: Dock.overBar && UI.onScreen(Config.s.barScreens, name) ? Config.s.barHeight + UI.barEdge : 0
    readonly property int edge: Dock.edge + lift
    // along the edge
    readonly property real length: tall ? height : width

    // what is in it, in order: the launcher, pinned apps, a line, what else is open
    readonly property var others: Config.s.dockOpen ? Dock.others : []
    readonly property var items: [...(Config.s.dockLauncher ? [{ id: ".launcher", app: null }] : []),
        ...Dock.apps.map(a => ({ id: a.id, app: a })),
        ...(others.length ? [{ id: ".line", app: null }, ...others.map(a => ({ id: a.id, app: a }))] : [])]
    // smaller if it would not fit
    readonly property int spacing: Math.max(0, Math.min(24, Config.s.dockSpacing))
    readonly property int size: Math.max(16, Math.min(Dock.size, Math.floor((length - 2 * Dock.pad - 40) / Math.max(1, items.length) - spacing)))
    readonly property int bar: size + 2 * Dock.pad
    // icons grow into this, and the names stand there
    readonly property int above: Math.ceil(size * (most - 1)) + (Config.s.dockNames ? tall ? 230 : 40 : 6)

    screen: modelData
    visible: UI.onScreen(Config.s.dockScreens, name)
    // The window spans the edge, so growing icons never resize it. Only the dock itself takes the mouse.
    anchors { bottom: true; top: tall; left: side !== "right"; right: side !== "left" }
    implicitWidth: bar + dock.edge + above
    implicitHeight: bar + dock.edge + above
    exclusiveZone: hiding.mode === "never" ? bar + dock.edge : 0
    color: "transparent"
    WlrLayershell.namespace: "rice-dock"
    mask: Region { item: hiding.shown ? reach : brim }
    HoverHandler { id: over; onHoveredChanged: UI.onDock = hovered ? dock.name : UI.onDock === dock.name ? "" : UI.onDock }
    EdgeHide { id: hiding; mode: Config.s.dockHide; screenName: dock.name; hovered: over.hovered; held: (dock.lift > 0 && UI.onBar === dock.name) || UI.panel === "dockMenu" && UI.screen === dock.name }

    // ---- where everything is ----
    // The mouse makes a wave: what is under it grows, its neighbours a bit less. All places come out of one sum,
    // so the icon under the mouse stays there while the dock gets longer.
    property real mouse: 0
    readonly property bool waving: over.hovered && hiding.shown && most > 1
    property real wave: waving ? 1 : 0
    Behavior on wave { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
    Connections { target: over; function onPointChanged() { if (over.hovered) dock.mouse = dock.tall ? over.point.position.y : over.point.position.x; } }
    readonly property var layout: Wave.layout(items.map(i => i.id === ".line"), length, size, spacing, most * wave + 1 - wave, mouse)

    Item { id: brim; width: dock.lift ? 0 : dock.tall ? 2 : parent.width; height: dock.tall ? parent.height : 2; x: dock.side === "right" ? parent.width - width : 0; y: dock.tall ? 0 : parent.height - height }
    // the plate and the room the grown icons take, down to the edge of the screen
    Item {
        id: reach
        readonly property real deep: dock.bar + dock.edge + (over.hovered ? Math.ceil(dock.size * (dock.most - 1)) : 0)
        x: !dock.tall ? plate.x : dock.side === "right" ? dock.width - deep : 0
        y: dock.tall ? plate.y : dock.height - deep
        width: dock.tall ? deep : plate.width
        height: dock.tall ? plate.height : deep - dock.lift
    }

    Item {
        id: body
        anchors.fill: parent
        opacity: hiding.part > 0 ? 1 : 0
        readonly property real gone: (1 - hiding.part) * (dock.bar + dock.edge + 4)
        transform: Translate { x: dock.side === "left" ? -body.gone : dock.side === "right" ? body.gone : 0; y: dock.tall ? 0 : body.gone }

        Plate {
            id: plate
            fill: Config.s.dockFill
            line: Math.max(0, Config.s.dockBorder)
            readonly property real long: dock.full ? dock.length : dock.layout.total + 2 * Dock.pad - dock.spacing + 4
            readonly property real start: dock.full ? 0 : dock.layout.start - Dock.pad + dock.spacing / 2 - 2
            // sides that lie on the edge of the screen have no round corners
            readonly property int bend: dock.full ? 0 : Math.min(dock.bar / 2, Config.s.dockRound >= 0 ? Config.s.dockRound : Theme.radius + 8)
            readonly property int flat: dock.attached ? 0 : bend
            // and their border is past it
            readonly property int past: dock.attached || dock.full ? line : 0
            readonly property int ends: dock.full ? line : 0
            x: dock.side === "left" ? dock.edge - past : dock.side === "right" ? dock.width - dock.bar - dock.edge : start - ends
            y: dock.tall ? start - ends : dock.height - dock.bar - dock.edge
            width: dock.tall ? dock.bar + past : long + 2 * ends
            height: dock.tall ? long + 2 * ends : dock.bar + past
            topLeftRadius: dock.side === "left" ? flat : bend
            topRightRadius: dock.side === "right" ? flat : bend
            bottomLeftRadius: dock.side === "right" ? bend : flat
            bottomRightRadius: dock.side === "left" ? bend : flat
        }
        Repeater {
            model: ScriptModel { values: dock.items; objectProp: "id" }
            MouseArea {
                id: cell
                required property var modelData
                required property int index
                readonly property var app: modelData.app
                readonly property bool start: modelData.id === ".launcher"
                readonly property bool gap: modelData.id === ".line"
                readonly property var spot: dock.layout.cells[index] ?? ({ start: 0, size: 0, by: 1 })
                readonly property var windows: Dock.windows(app)
                readonly property bool active: windows.includes(Hyprland.activeToplevel)
                readonly property bool urgent: windows.some(w => w.urgent)
                readonly property int side: Math.round(dock.size * spot.by)
                // along the dock, and down to its edge
                x: dock.side === "left" ? dock.edge : dock.side === "right" ? dock.width - dock.edge - width : dock.layout.start + spot.start
                y: dock.tall ? dock.layout.start + spot.start : dock.height - dock.edge - height
                width: dock.tall ? side + 2 * Dock.pad : spot.size
                height: dock.tall ? spot.size : side + 2 * Dock.pad
                enabled: !gap
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                // the middle button opens another window
                onClicked: e => {
                    if (start) { if (e.button === Qt.RightButton) UI.settings("Dock"); else UI.toggle("launcher", dock.name); }
                    else if (e.button === Qt.RightButton) { Dock.menuApp = app; UI.toggle("dockMenu", dock.name, dock.place(cell), dock.tall ? dock.side : ""); }
                    else if (e.button === Qt.MiddleButton) Apps.launch(app);
                    else Dock.show(app);
                }
                Rectangle { visible: cell.gap; anchors.centerIn: parent; width: dock.tall ? Math.round(dock.size * 0.6) : 1; height: dock.tall ? 1 : Math.round(dock.size * 0.6); color: Theme.alpha(Theme.text, 0.25) }
                Item {
                    id: face
                    visible: !cell.gap
                    width: cell.side; height: cell.side
                    // towards the edge, the growth goes the other way
                    x: dock.side === "left" ? Dock.pad : dock.side === "right" ? parent.width - width - Dock.pad : (parent.width - width) / 2
                    y: dock.tall ? (parent.height - height) / 2 : parent.height - height - Dock.pad
                    scale: cell.pressed ? 0.9 : 1
                    Behavior on scale { NumberAnimation { duration: Theme.fast } }
                    Rectangle {
                        visible: Config.s.dockMarks === "box" && cell.windows.length > 0
                        anchors { fill: parent; margins: -Math.max(0, Math.min(3, dock.spacing / 2 - 1)) }
                        radius: Math.min(width / 4, Theme.radiusSmall)
                        color: Theme.alpha(cell.urgent ? Theme.error : cell.active ? Theme.primary : Theme.text, cell.active || cell.urgent ? 0.3 : 0.1)
                    }
                    Icon { visible: cell.start; anchors.centerIn: parent; text: "󰀻"; size: Math.round(cell.side * 0.62); color: cell.containsMouse ? Theme.tertiary : Theme.primary }
                    IconImage {
                        visible: !cell.start
                        // drawn once, as large as it can get, so it stays sharp and is not loaded again while it grows
                        width: Math.ceil(dock.size * dock.most); height: width
                        anchors.centerIn: parent
                        scale: cell.side / width
                        mipmap: true
                        source: cell.app ? Apps.icon(cell.app) : ""
                        layer.enabled: Config.s.dockIcons === "theme"
                        layer.effect: MultiEffect { colorization: 1; colorizationColor: cell.active ? Theme.primary : Theme.secondary; brightness: 0.3 }
                    }
                }
                // open windows, on the side of the edge
                Grid {
                    id: marks
                    visible: cell.windows.length > 0 && ["dots", "line"].includes(Config.s.dockMarks)
                    columns: dock.tall ? 1 : 3
                    spacing: 3
                    x: dock.side === "left" ? 2 : dock.side === "right" ? parent.width - width - 2 : Math.round((parent.width - width) / 2)
                    y: dock.tall ? Math.round((parent.height - height) / 2) : parent.height - height - 2
                    readonly property bool line: Config.s.dockMarks === "line"
                    readonly property int long: line ? cell.active ? Math.round(dock.size * 0.45) : Math.round(dock.size * 0.2) : 4
                    Repeater {
                        model: marks.line ? 1 : Math.min(3, cell.windows.length)
                        Rectangle {
                            width: dock.tall ? marks.line ? 3 : 4 : marks.long; height: dock.tall ? marks.long : marks.line ? 3 : 4
                            radius: Theme.round(2)
                            color: cell.urgent ? Theme.error : cell.active ? Theme.primary : Theme.alpha(Theme.text, 0.6)
                            Behavior on width { NumberAnimation { duration: Theme.fast } }
                            Behavior on height { NumberAnimation { duration: Theme.fast } }
                        }
                    }
                }
                Rectangle {
                    visible: Config.s.dockNames && cell.containsMouse && !cell.pressed && UI.panel !== "dockMenu"
                    width: Math.min(220, word.implicitWidth + 20); height: 28
                    radius: Math.min(Theme.radiusSmall, 14)
                    color: Theme.alpha(Theme.surface, 0.95)
                    border { width: 1; color: Theme.line }
                    x: dock.side === "left" ? parent.width : dock.side === "right" ? -width : Math.round(Math.max(4 - cell.x, Math.min(dock.width - 4 - width - cell.x, (parent.width - width) / 2)))
                    y: dock.tall ? (parent.height - height) / 2 : -height
                    Label { id: word; anchors { fill: parent; leftMargin: 10; rightMargin: 10 } horizontalAlignment: Text.AlignHCenter; size: 13; text: cell.start ? "Launcher" : cell.app?.name ?? "" }
                }
            }
        }
    }
    // where something is on the screen: the bar was there first, so this window ends next to it
    function place(item) {
        const under = Theme.barBottom && Config.s.barHide === "never" && UI.onScreen(Config.s.barScreens, name) ? Config.s.barHeight + UI.barEdge : 0;
        return UI.placeOf(item, side === "right" ? screen.width - width : 0, screen.height - height - under);
    }
}
