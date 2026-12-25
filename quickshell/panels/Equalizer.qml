import QtQuick
import QtQuick.Layouts
import qs

// Opens from the equalizer in the bar.
Item {
    readonly property int panelWidth: 440
    implicitHeight: head.height + 12 + list.contentHeight

    RowLayout {
        id: head
        width: parent.width
        height: 34
        spacing: 10
        Column {
            Layout.fillWidth: true
            Label { text: "Equalizer"; size: 16; font.bold: true }
            Label { width: parent.width; text: Audio.sink?.description ?? "No output"; size: 12; color: Theme.muted }
        }
        Switch { checked: Equalizer.on; onToggled: on => Equalizer.setOn(on) }
        Button { icon: "󰒓"; size: 13; implicitHeight: 32; onClicked: UI.settings("Sound") }
    }
    Scroll {
        id: list
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 12; bottom: parent.bottom }
        EqControls { width: parent.width }
    }
}
