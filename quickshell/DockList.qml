import Quickshell.Widgets
import QtQuick

// Which apps are in the dock or hotbar, and in which order.
Column {
    id: root
    spacing: 4
    readonly property var ids: Dock.apps.map(a => a.id)
    function move(i, by) { const l = [...ids], [x] = l.splice(i, 1); l.splice(i + by, 0, x); Dock.set(l); }
    Repeater {
        model: Dock.apps
        Rectangle {
            id: row
            required property var modelData
            required property int index
            width: root.width; height: 38; radius: Theme.radiusSmall
            color: Theme.card
            Label { x: 12; height: parent.height; text: row.index < Dock.most ? row.index + 1 : "·"; size: 13; color: Theme.muted }
            IconImage { x: 34; implicitSize: 20; anchors.verticalCenter: parent.verticalCenter; source: Apps.icon(row.modelData) }
            Label { x: 64; width: parent.width - 180; height: parent.height; text: row.modelData.name; size: 13 }
            Row {
                anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                Button { flat: true; icon: "󰅃"; size: 12; implicitHeight: 30; enabled: row.index > 0; onClicked: root.move(row.index, -1) }
                Button { flat: true; icon: "󰅀"; size: 12; implicitHeight: 30; enabled: row.index < root.ids.length - 1; onClicked: root.move(row.index, 1) }
                Button { flat: true; icon: "󰅖"; size: 12; implicitHeight: 30; enabled: root.ids.length > 1; onClicked: Dock.set(root.ids.filter(i => i !== row.modelData.id)) }
            }
        }
    }
    Field { id: search; visible: root.ids.length < Dock.limit; width: root.width; icon: "󰐕"; placeholder: "Add an app" }
    Repeater {
        model: search.visible && search.text.trim() ? Apps.search(search.text).filter(a => !root.ids.includes(a.id)).slice(0, 5) : []
        Button { required property var modelData; width: root.width; text: modelData.name; size: 13; implicitHeight: 32; onClicked: { const id = modelData.id; search.text = ""; Dock.set([...root.ids, id]); } }
    }
}
