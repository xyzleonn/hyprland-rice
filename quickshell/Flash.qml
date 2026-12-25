import QtQuick

// Lights up once behind what the search of the settings jumped to.
Rectangle {
    id: root
    function run() { glow.restart(); }
    radius: Theme.radiusSmall
    color: Theme.primary
    opacity: 0
    SequentialAnimation {
        id: glow
        NumberAnimation { target: root; property: "opacity"; to: 0.35; duration: 150 }
        PauseAnimation { duration: 700 }
        NumberAnimation { target: root; property: "opacity"; to: 0; duration: 900 }
    }
}
