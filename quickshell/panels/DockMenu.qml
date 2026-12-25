import QtQuick
import qs

// Right click on an app in the dock.
Column {
    id: root
    width: parent?.width ?? 0
    readonly property int panelWidth: 230
    readonly property int edge: 10
    readonly property var app: Dock.menuApp
    readonly property var windows: Dock.windows(app)
    spacing: 2

    component Entry: Rectangle {
        id: entry
        property string icon
        property string text
        property color tint: Theme.text
        signal clicked()
        width: parent.width; height: 34
        radius: Theme.radiusSmall
        color: area.containsMouse ? Theme.cardHover : "transparent"
        Icon { x: 10; width: 18; height: parent.height; text: entry.icon; size: 15; color: entry.tint }
        Label { x: 38; width: parent.width - 46; height: parent.height; text: entry.text; size: 13; color: entry.tint }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { UI.close(); entry.clicked(); } }
    }
    component Line: Item { width: parent.width; height: 9; Rectangle { y: 4; width: parent.width; height: 1; color: Theme.line } }

    Label { x: 10; width: parent.width - 20; height: 30; text: root.app?.name ?? ""; font.bold: true; color: Theme.primary }
    // its windows, a click goes there
    Repeater {
        model: root.windows.slice(0, 8)
        Entry { required property var modelData; icon: "󰖲"; text: modelData.title; onClicked: Spaces.later(() => modelData.wayland?.activate()) }
    }
    Line { visible: root.windows.length > 0 }
    Entry { icon: "󰐕"; text: root.windows.length ? "New window" : "Open"; onClicked: Apps.launch(root.app) }
    // what the app offers itself, such as a private window
    Repeater {
        model: Array.from(root.app?.actions ?? []).filter(a => !/^(open a )?new window$/i.test(a.name)).slice(0, 6)
        Entry { required property var modelData; icon: "󰁔"; text: modelData.name; onClicked: modelData.execute() }
    }
    Line {}
    Entry {
        readonly property bool pinned: Dock.pinned(root.app)
        visible: pinned ? Dock.apps.length > 1 : Dock.apps.length < Dock.limit
        icon: pinned ? "󰐄" : "󰐃"; text: pinned ? "Unpin" : "Pin to the dock"
        onClicked: pinned ? Dock.unpin(root.app) : Dock.pin(root.app)
    }
    Entry { icon: "󰒓"; text: "Dock settings"; onClicked: UI.settings("Dock") }
    Entry { visible: root.windows.length > 0; icon: "󰅖"; text: root.windows.length > 1 ? `Close ${root.windows.length} windows` : "Close"; tint: Theme.error; onClicked: root.windows.forEach(w => w.wayland?.close()) }
}
