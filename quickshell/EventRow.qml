import QtQuick

// One event in a list of the chosen day.
Rectangle {
    id: root
    property var event
    property date day
    property bool chosen: false
    signal clicked()
    implicitHeight: texts.implicitHeight + 14
    radius: Theme.radiusSmall
    color: chosen || area.containsMouse ? Theme.cardHover : Theme.card
    Rectangle { x: 8; y: 8; width: 3; height: parent.height - 16; radius: 1.5; color: root.event.own ? Theme.primary : Theme.secondary }
    Column {
        id: texts
        anchors { left: parent.left; leftMargin: 20; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        Label { width: parent.width; text: root.event.title; size: 13; font.bold: true }
        // a holiday says here where it applies
        Label { visible: root.event.holiday; width: parent.width; text: root.event.note; size: 12; color: Theme.muted; wrapMode: Text.Wrap }
        Label { visible: !root.event.holiday; width: parent.width; text: [Events.span(root.event, root.day), root.event.where.replace(/\n/g, ", "), root.event.calendar].filter(x => x).join("  ·  "); size: 12; color: Theme.muted }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
