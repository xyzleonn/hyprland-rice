import QtQuick

// One line in the settings: name and hint on the left, control on the right.
Item {
    id: root
    property string title
    property string hint: ""
    // wide controls go below the text
    property bool stacked: false
    // the theme decides it, so it cannot be changed here
    property bool themed: false
    default property alias control: slot.data
    width: parent?.width ?? 0
    implicitHeight: stacked ? texts.implicitHeight + slot.implicitHeight + 22 : Math.max(44, texts.implicitHeight + 12, slot.implicitHeight + 8)
    opacity: enabled && !themed ? 1 : 0.45

    function flash() { light.run(); }
    Flash { id: light; anchors { fill: parent; leftMargin: -8; rightMargin: -8 } }
    Column {
        id: texts
        anchors { left: parent.left; verticalCenter: root.stacked ? undefined : parent.verticalCenter; top: root.stacked ? parent.top : undefined; topMargin: 6 }
        width: root.stacked ? parent.width : parent.width - slot.width - 20
        spacing: 1
        Label { width: parent.width; text: root.title; size: 14 }
        Label { width: parent.width; visible: text !== ""; text: root.themed ? "Set by the theme." : root.hint; size: 12; color: Theme.muted; wrapMode: Text.Wrap }
    }
    Item {
        id: slot
        enabled: !root.themed
        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
        width: root.stacked ? parent.width : implicitWidth
        height: implicitHeight
        anchors { right: parent.right; verticalCenter: root.stacked ? undefined : parent.verticalCenter; top: root.stacked ? texts.bottom : undefined; topMargin: 8 }
    }
}
