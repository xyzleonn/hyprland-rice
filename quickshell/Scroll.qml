import QtQuick

Flickable {
    id: root
    default property alias content: column.data
    property alias spacing: column.spacing
    contentHeight: column.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    Column { id: column; width: root.width; spacing: 12 }
    Rectangle {
        // in the margin next to the list, not on top of the cards
        parent: root.parent
        visible: root.visible && root.contentHeight > root.height + 1
        x: root.x + root.width + 5
        width: 4; radius: 2
        color: Theme.line
        y: root.y + root.visibleArea.yPosition * root.height
        height: root.visibleArea.heightRatio * root.height
    }
}
