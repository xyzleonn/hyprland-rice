import QtQuick

// Icon, text or both. `checked` paints it in the accent color.
Rectangle {
    id: root
    property string icon: ""
    property string text: ""
    property int size: 14
    property bool checked: false
    property bool danger: false
    property bool flat: false
    property color accent: danger ? Theme.error : Theme.primary
    readonly property bool hovered: mouse.containsMouse
    signal clicked()
    signal rightClicked()

    implicitWidth: row.implicitWidth + (text ? 28 : 18)
    implicitHeight: 36
    radius: Theme.radiusSmall
    activeFocusOnTab: true
    border.width: activeFocus || (Theme.pixel && !flat) ? 2 : Theme.lantern && !flat && !checked ? 1 : 0
    border.color: Theme.pixel ? Theme.text : Theme.lantern && !activeFocus ? Theme.alpha(Theme.secondary, 0.3) : Theme.primary
    color: checked ? accent : hovered ? (danger ? Theme.alpha(Theme.error, 0.25) : Theme.cardHover) : flat ? "transparent" : Theme.card
    opacity: enabled ? 1 : 0.4
    scale: mouse.pressed ? 0.97 : 1
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Behavior on scale { NumberAnimation { duration: Theme.fast } }
    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()

    Gloss { shown: !root.flat || root.checked || root.hovered; sunken: mouse.pressed }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 9
        Icon {
            visible: root.icon !== ""
            text: root.icon
            size: root.size + 3
            color: root.checked ? Theme.ink : root.danger ? Theme.error : Theme.text
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            visible: root.text !== ""
            text: root.text
            size: root.size
            color: root.checked ? Theme.ink : Theme.text
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => e.button === Qt.RightButton ? root.rightClicked() : root.clicked()
    }
}
