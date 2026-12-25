import QtQuick

// Thin bar that fills from 0 to 1.
Rectangle {
    id: root
    property real value: 0
    property color fill: Theme.primary
    implicitHeight: 8
    radius: Theme.round(height / 2)
    color: Theme.line
    Rectangle {
        width: root.width * Math.max(0, Math.min(1, root.value)); height: root.height; radius: root.radius
        color: root.fill
        Gloss {}
        Behavior on width { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
    }
}
