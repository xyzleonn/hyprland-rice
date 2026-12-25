import QtQuick

// Rounded box that grows with its content.
Rectangle {
    default property alias content: column.data
    property alias spacing: column.spacing
    property int pad: 14
    implicitHeight: column.implicitHeight + pad * 2
    radius: Theme.radius
    color: Theme.card
    Column {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: parent.pad }
        spacing: 10
    }
}
