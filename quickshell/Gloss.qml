import QtQuick

// Shine for themes that want it. Goes first inside a rounded box, so the content stays on top.
Rectangle {
    property bool sunken: false
    property bool shown: true
    anchors.fill: parent
    visible: Theme.gloss && shown
    radius: parent.radius
    border { width: 1; color: Qt.rgba(0, 0, 0, 0.3) }
    gradient: Gradient {
        GradientStop { position: 0; color: sunken ? Qt.rgba(0, 0, 0, 0.2) : Qt.rgba(1, 1, 1, 0.3) }
        GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.05) }
        GradientStop { position: 1; color: sunken ? Qt.rgba(1, 1, 1, 0.1) : Qt.rgba(0, 0, 0, 0.16) }
    }
}
