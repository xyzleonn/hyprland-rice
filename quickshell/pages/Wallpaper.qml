import Quickshell
import Quickshell.Widgets
import QtQuick
import qs

Item {
    id: root
    property string target: ""  // "" = every monitor
    Component.onCompleted: Wall.refresh()

    Row {
        id: monitors
        spacing: 16
        Repeater {
            model: Quickshell.screens
            Column {
                id: mon
                required property var modelData
                spacing: 6
                ClippingRectangle {
                    height: 150
                    width: Math.round(150 * mon.modelData.width / mon.modelData.height)
                    radius: Theme.radiusSmall
                    color: Theme.raised
                    border { width: root.target === mon.modelData.name || dropArea.containsDrag ? 3 : 0; color: Theme.primary }
                    Image { anchors.fill: parent; source: Wall.url(Wall.of(mon.modelData.name)); sourceSize.height: 300; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.target = root.target === mon.modelData.name ? "" : mon.modelData.name }
                    DropArea { id: dropArea; anchors.fill: parent; onDropped: e => { e.accept(Qt.CopyAction); Wall.drop(e.urls, mon.modelData.name); } }
                }
                Label { text: mon.modelData.name; size: 12; color: Theme.muted; anchors.horizontalCenter: parent.horizontalCenter }
            }
        }
        Column {
            spacing: 10
            Label { width: 280; wrapMode: Text.Wrap; size: 13; color: Theme.muted; text: "Drag a picture onto a monitor here or straight onto the desktop. Click a monitor to pick for that one only." }
            Segments {
                width: 300
                options: [{ text: "Every monitor", value: "" }, ...Quickshell.screens.map(s => ({ text: s.name, value: s.name }))]
                value: root.target
                onPicked: v => root.target = v
            }
            Row {
                spacing: 8
                Button { icon: "󰒝"; text: "Random"; size: 13; onClicked: Wall.random(root.target) }
                Button { icon: "󰋩"; text: "Quick pick"; size: 13; onClicked: UI.open("wallpapers") }
                Button { icon: "󰉋"; text: "Open folder"; size: 13; onClicked: UI.run([Config.s.files || "luciole", Config.wallpaperDir]) }
            }
        }
    }
    Column {
        id: auto
        anchors { left: parent.left; right: parent.right; top: monitors.bottom; topMargin: 10 }
        Setting {
            title: "Change by itself"
            hint: Config.s.wallAuto === "off" ? "" : Config.s.wallAuto !== "sun" ? "Every monitor gets another one. Not during a game."
                : !Weather.configured ? "Needs a place, see Weather." : `Day: ${Wall.name(Config.s.wallDay) || "none yet"}, night: ${Wall.name(Config.s.wallNight) || "none yet"}. Set them with the sun and the moon on a picture below.`
            Segments {
                options: [{ text: "Off", value: "off" }, { text: "30 min", value: "30" }, { text: "Hourly", value: "60" }, { text: "Daily", value: "1440" }, { text: "Day and night", value: "sun" }]
                value: Config.s.wallAuto
                onPicked: v => Config.set("wallAuto", v)
            }
        }
        SettingSwitch { visible: Config.s.wallAuto !== "sun"; title: "Only favorites"; hint: "Also for the random one. Mark them with the star."; key: "wallFavoritesOnly" }
    }
    GridView {
        id: grid
        anchors { left: parent.left; right: parent.right; rightMargin: -10; top: auto.bottom; topMargin: 14; bottom: parent.bottom }
        clip: true
        readonly property int columns: Math.max(2, Math.floor(width / 190))
        cellWidth: Math.floor(width / columns)
        cellHeight: Math.round(cellWidth * 0.6)
        model: Wall.files
        delegate: Item {
            id: cell
            required property string modelData
            readonly property bool used: Quickshell.screens.some(s => (!root.target || s.name === root.target) && Wall.of(s.name) === modelData)
            width: grid.cellWidth; height: grid.cellHeight
            ClippingRectangle {
                anchors { fill: parent; rightMargin: 10; bottomMargin: 10 }
                radius: Theme.radiusSmall
                color: Theme.raised
                border { width: cell.used ? 3 : 0; color: Theme.primary }
                Image { anchors.fill: parent; source: Wall.url(cell.modelData); sourceSize.width: 360; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: 26; color: Theme.alpha(Theme.surface, 0.75)
                    visible: area.containsMouse
                    Label { anchors { fill: parent; leftMargin: 10; rightMargin: 10 } text: Wall.name(cell.modelData); size: 12 }
                }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Wall.set(cell.modelData, root.target) }
                Row {
                    anchors { top: parent.top; right: parent.right; margins: 6 }
                    spacing: 4
                    component Mark: Rectangle {
                        id: mark
                        property string icon
                        property bool on: false
                        signal clicked()
                        visible: on || area.containsMouse || markArea.containsMouse
                        width: 26; height: 26; radius: Theme.round(13)
                        color: Theme.alpha(Theme.surface, 0.8)
                        Icon { anchors.centerIn: parent; text: mark.icon; size: 14; color: mark.on ? Theme.primary : Theme.muted }
                        MouseArea { id: markArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: mark.clicked() }
                    }
                    Mark { visible: Config.s.wallAuto === "sun" && (on || area.containsMouse); icon: "󰖙"; on: Config.s.wallDay === cell.modelData; onClicked: Config.set("wallDay", on ? "" : cell.modelData) }
                    Mark { visible: Config.s.wallAuto === "sun" && (on || area.containsMouse); icon: "󰖔"; on: Config.s.wallNight === cell.modelData; onClicked: Config.set("wallNight", on ? "" : cell.modelData) }
                    Mark { icon: on ? "󰓎" : "󰓒"; on: Wall.favorites.includes(cell.modelData); onClicked: Wall.star(cell.modelData) }
                }
            }
        }
    }
}
