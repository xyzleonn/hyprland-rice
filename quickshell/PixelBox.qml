import QtQuick

// A box out of big pixels: hard outline with open corners, light on top and shade below.
Item {
    id: root
    property color fill: Theme.surface
    property color line: Theme.text
    property int dot: 4
    property bool shaded: true
    Rectangle { x: root.dot; width: parent.width - 2 * root.dot; height: parent.height; color: root.line }
    Rectangle { y: root.dot; width: parent.width; height: parent.height - 2 * root.dot; color: root.line }
    Rectangle {
        anchors { fill: parent; margins: root.dot }
        color: root.fill
        Rectangle { visible: root.shaded; width: parent.width; height: root.dot; color: Qt.tint(root.fill, "#b0ffffff") }
        Rectangle { visible: root.shaded; anchors.bottom: parent.bottom; width: parent.width; height: root.dot; color: Qt.darker(root.fill, 1.22) }
    }
}
