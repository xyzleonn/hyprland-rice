import QtQuick

// Glossy title bar of the kawaii XP theme: heart, name, stars, red button. Same shape as in NotesWindow.qml.
// The pixel theme has a flat one.
Rectangle {
    id: root
    property string text
    property var window: null // set: can be dragged
    signal closed()
    height: 30
    color: Theme.primary
    gradient: Theme.pixel ? null : shine
    Gradient {
        id: shine
        GradientStop { position: 0; color: Qt.darker(Theme.primary, 1.1) }
        GradientStop { position: 0.12; color: Qt.lighter(Theme.primary, 1.15) }
        GradientStop { position: 0.35; color: Theme.primary }
        GradientStop { position: 0.85; color: Theme.primary }
        GradientStop { position: 1; color: Qt.darker(Theme.primary, 1.3) }
    }
    DragHandler { target: null; enabled: root.window !== null; onActiveChanged: if (active) root.window.startSystemMove() }
    Row {
        anchors { left: parent.left; leftMargin: 11; verticalCenter: parent.verticalCenter }
        spacing: 8
        PixelArt {
            visible: !Theme.pixel
            dot: 2
            anchors.verticalCenter: parent.verticalCenter
            rows: [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
            inks: ({ "#": Theme.ink.toString() })
        }
        Label { text: root.text; size: 14; font.bold: true; color: Theme.ink; anchors.verticalCenter: parent.verticalCenter }
    }
    Row {
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        spacing: 9
        Repeater {
            model: root.width > 260 && !Theme.pixel ? 3 : 0
            PixelArt {
                required property int index
                dot: index === 1 ? 2 : 1
                opacity: 0.55
                anchors.verticalCenter: parent.verticalCenter
                rows: ["...#...", "...#...", ".#####.", "..###..", ".##.##."]
                inks: ({ "#": Theme.ink.toString() })
            }
        }
        Rectangle {
            width: Theme.pixel ? 24 : 21; height: Theme.pixel ? 24 : 21; radius: Theme.round(4)
            border { width: Theme.pixel ? 3 : 1; color: Theme.pixel ? Theme.text : Theme.ink }
            color: Qt.lighter(Theme.error, close.containsMouse ? 1.2 : 1)
            gradient: Theme.pixel ? null : red
            Gradient {
                id: red
                GradientStop { position: 0; color: Qt.lighter(Theme.error, close.containsMouse ? 1.25 : 1.1) }
                GradientStop { position: 1; color: Qt.darker(Theme.error, close.pressed ? 1.6 : 1.25) }
            }
            Label { anchors.centerIn: parent; text: Theme.pixel ? "x" : "✕"; size: 13; font.bold: true; color: Theme.ink }
            MouseArea { id: close; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closed() }
        }
    }
}
