import Quickshell
import QtQuick
import QtQuick.Layouts
import qs

// Opens from the bell in the bar: only notifications, nothing else.
Item {
    id: root
    readonly property int panelWidth: 400
    property var expanded: ({})
    function toggleGroup(name) { const next = Object.assign({}, expanded); next[name] = !next[name]; expanded = next; }
    implicitHeight: head.height + 12 + list.contentHeight

    RowLayout {
        id: head
        width: parent.width
        height: 34
        spacing: 6
        Label { Layout.fillWidth: true; text: "Notifications"; size: 16; font.bold: true }
        Button { visible: Notifs.count > 0; flat: true; text: "Clear all"; size: 13; implicitHeight: 32; onClicked: Notifs.clear() }
        Button { icon: Notifs.dnd ? "󰂛" : "󰂚"; checked: Notifs.dnd; size: 13; implicitHeight: 32; onClicked: Notifs.dnd = !Notifs.dnd }
    }
    Scroll {
        id: list
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 12; bottom: parent.bottom }
        spacing: 8
        Item {
            visible: Notifs.count === 0
            width: parent.width
            height: 110
            Column {
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 16 }
                spacing: 8
                Icon { anchors.horizontalCenter: parent.horizontalCenter; text: Notifs.dnd ? "󰂛" : "󰂚"; size: 32; color: Theme.outline }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: Notifs.dnd ? "Do not disturb is on" : "Nothing new"; size: 13; color: Theme.muted }
            }
        }
        // one block per app: the newest, the rest behind "more"
        Repeater {
            model: ScriptModel { values: Notifs.apps }
            Column {
                id: group
                required property var modelData
                readonly property var items: Notifs.all.filter(n => n.appName === modelData)
                readonly property bool open: Boolean(root.expanded[modelData])
                width: parent.width
                spacing: 6
                Repeater {
                    model: ScriptModel { values: group.open ? group.items : group.items.slice(0, 1) }
                    NotifCard { required property var modelData; width: group.width; notif: modelData }
                }
                RowLayout {
                    visible: group.items.length > 1
                    width: parent.width
                    Button { flat: true; icon: group.open ? "󰅃" : "󰅀"; text: group.open ? "Show less" : (group.items.length - 1) + " more"; size: 12; implicitHeight: 28; onClicked: root.toggleGroup(group.modelData) }
                    Item { Layout.fillWidth: true }
                    Button { flat: true; text: "Clear group"; size: 12; implicitHeight: 28; onClicked: { for (const n of group.items.slice()) n.dismiss(); } }
                }
            }
        }
        Label { visible: Notifs.snoozed.length > 0; topPadding: 6; text: "Remind me later"; size: 13; font.bold: true }
        Repeater {
            model: Notifs.snoozed
            Card {
                id: waiting
                required property var modelData
                width: parent.width
                pad: 8
                RowLayout {
                    width: parent.width
                    spacing: 10
                    Icon { Layout.leftMargin: 4; text: "󰥔"; size: 16; color: Theme.muted }
                    Column {
                        Layout.fillWidth: true
                        Label { width: parent.width; text: waiting.modelData.summary || waiting.modelData.app || "Notification"; size: 13 }
                        Label { width: parent.width; text: [Notifs.when(waiting.modelData.time), waiting.modelData.app].filter(x => x).join(" · "); size: 11; color: Theme.muted }
                    }
                    Button { flat: true; icon: "󰅖"; size: 11; implicitWidth: 26; implicitHeight: 26; onClicked: Notifs.cancel(waiting.modelData.id) }
                }
            }
        }
    }
}
