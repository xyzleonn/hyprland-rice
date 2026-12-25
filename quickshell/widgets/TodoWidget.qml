import QtQuick
import qs

Column {
    id: root
    property var widget
    property bool awake
    width: 288
    spacing: 6
    Component.onCompleted: Todos.refresh()
    Label { text: "To-do"; font.bold: true; color: Theme.primary }
    Label { visible: Todos.open.length === 0; text: "Nothing to do."; size: 13; color: Theme.muted }
    Repeater {
        model: Todos.open.slice(0, 8)
        Item {
            id: line
            required property var modelData
            width: root.width; height: 24
            Icon { id: box; height: parent.height; text: "󰄱"; size: 16; color: over.hovered ? Theme.primary : Theme.muted }
            Label { x: 26; width: parent.width - 26; height: parent.height; text: line.modelData.text; size: 13 }
            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: Todos.toggle(line.modelData) }
        }
    }
    Label { visible: Todos.open.length > 8; text: `${Todos.open.length - 8} more`; size: 12; color: Theme.muted }
}
