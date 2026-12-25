import QtQuick

Rectangle {
    id: root
    property alias text: input.text
    property alias input: input
    property string placeholder: ""
    property string icon: ""
    property int size: 14
    // only the text, without a box
    property bool bare: false
    // gets every key before the text does
    property Item keysFirst: null
    signal accepted()
    signal edited()

    implicitWidth: 220
    implicitHeight: 38
    radius: Theme.radiusSmall
    color: bare ? "transparent" : Theme.card
    border.width: bare ? 0 : input.activeFocus || Theme.pixel ? 2 : 0
    border.color: input.activeFocus ? Theme.primary : Theme.text
    clip: true

    Icon {
        id: glyph
        visible: root.icon !== ""
        text: root.icon
        color: root.bare ? Theme.primary : Theme.muted
        anchors { left: parent.left; leftMargin: 13; verticalCenter: parent.verticalCenter }
    }
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: root.icon ? 40 : 13; rightMargin: 13 }
        verticalAlignment: TextInput.AlignVCenter
        color: root.bare ? Theme.tertiary : Theme.text
        selectionColor: Theme.primary
        selectedTextColor: Theme.ink
        selectByMouse: true
        Keys.forwardTo: root.keysFirst ? [root.keysFirst] : []
        font.family: Theme.font
        font.pixelSize: Math.round(root.size * Theme.textScale)
        onAccepted: root.accepted()
        onTextEdited: root.edited()
        Label {
            anchors.fill: parent
            visible: input.text === ""
            text: root.placeholder
            size: root.size
            color: Theme.outline
        }
    }
}
