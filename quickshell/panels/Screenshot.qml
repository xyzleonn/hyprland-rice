import Quickshell
import QtQuick
import qs

Column {
    id: root
    spacing: 12
    readonly property int panelWidth: row.implicitWidth
    readonly property var modes: [
        { key: "1", icon: "󰆏", text: "Copy area", mode: "copy" },
        { key: "2", icon: "󰏫", text: "Mark area", mode: "edit" },
        { key: "3", icon: "󰊄", text: "Copy text", mode: "text" },
        { key: "4", icon: "󰆓", text: "Save area", mode: "save" },
        { key: "5", icon: "󰍹", text: "Save monitor", mode: "screen" }
    ]
    // waits until this panel is gone from the picture
    function shoot(mode) { const s = UI.screen; UI.close(); UI.sh(`sleep 0.35; exec "$HOME/.config/hypr/scripts/screenshot" ${mode} '${s}'`); }
    focus: true
    Component.onCompleted: forceActiveFocus()
    Keys.onPressed: e => { const m = modes.find(m => m.key === e.text); if (m) { shoot(m.mode); e.accepted = true; } }

    Row {
        id: row
        spacing: 10
        Repeater {
            model: root.modes
            Rectangle {
                required property var modelData
                width: 118; height: 104
                radius: Theme.radius
                color: area.containsMouse ? Theme.cardHover : Theme.card
                Column {
                    anchors.centerIn: parent
                    spacing: 7
                    Icon { text: modelData.icon; size: 28; color: Theme.primary; anchors.horizontalCenter: parent.horizontalCenter }
                    Label { text: modelData.text; size: 13; anchors.horizontalCenter: parent.horizontalCenter }
                    Label { text: modelData.key; size: 11; color: Theme.outline; anchors.horizontalCenter: parent.horizontalCenter }
                }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.shoot(modelData.mode) }
            }
        }
    }
}
