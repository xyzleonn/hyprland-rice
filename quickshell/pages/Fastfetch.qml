import QtQuick
import qs

Scroll {
    id: root
    readonly property var st: FetchConfig.state
    Component.onCompleted: FetchConfig.preview()

    Rectangle {
        width: parent.width
        height: Math.max(120, shown.implicitHeight + 28)
        radius: Theme.radius
        color: Theme.surface
        clip: true
        Image { id: pic; x: 16; y: 16; height: 150; width: visible ? 150 : 0; visible: root.st.logo === "picture" && root.st.picture !== ""; source: visible ? Wall.url(root.st.picture) : ""; sourceSize.height: 300; fillMode: Image.PreserveAspectFit }
        Text { id: shown; x: pic.visible ? 190 : 14; y: 14; text: FetchConfig.html; textFormat: Text.RichText; font.family: Theme.mono; font.pixelSize: 12; color: Theme.text }
    }
    Section {
        title: "Logo and greeting"
        width: parent.width
        Setting {
            title: "Logo"; stacked: true
            Segments {
                width: parent.width
                options: [{ text: "CachyOS small", value: "CachyOS_small" }, { text: "CachyOS", value: "CachyOS" }, { text: "Arch small", value: "arch_small" }, { text: "Arch", value: "arch" }, { text: "Picture", value: "picture" }, { text: "Own text", value: "art" }, { text: "None", value: "none" }]
                value: root.st.logo
                onPicked: v => FetchConfig.change({ logo: v })
            }
        }
        Setting {
            visible: root.st.logo === "picture"
            title: "Picture"; hint: "Drop a picture on the field or type its path."
            Field {
                id: path
                width: 380; text: root.st.picture ?? ""; placeholder: "/home/…/picture.png"
                onAccepted: FetchConfig.change({ picture: text.replace(/^~/, Config.home) })
                DropArea { anchors.fill: parent; onDropped: e => { if (!e.hasUrls) return; e.accept(Qt.CopyAction); FetchConfig.change({ picture: decodeURIComponent(e.urls[0].toString().replace("file://", "")) }); } }
            }
        }
        Setting {
            visible: root.st.logo === "art"
            title: "Own text"; hint: "ASCII art works best. $1, $2 and $3 switch between the wallpaper colors."; stacked: true
            Rectangle {
                width: parent.width; height: 150; radius: Theme.radiusSmall; color: Theme.card
                border { width: art.activeFocus ? 2 : 0; color: Theme.primary }
                Flickable {
                    anchors { fill: parent; margins: 10 }
                    contentHeight: art.implicitHeight; clip: true
                    TextEdit {
                        id: art
                        width: parent.width; height: Math.max(130, implicitHeight)
                        color: Theme.text; font.family: Theme.mono; font.pixelSize: 12; selectByMouse: true
                        selectionColor: Theme.primary
                        Component.onCompleted: text = root.st.art ?? ""
                        onTextChanged: if (activeFocus) artWait.restart()
                        Timer { id: artWait; interval: 500; onTriggered: FetchConfig.change({ art: art.text }) }
                    }
                }
            }
        }
        Setting { title: "Greeting"; hint: "Hello and the name of the computer on top."; Switch { checked: root.st.greeting; onToggled: on => FetchConfig.change({ greeting: on }) } }
    }
    Section {
        title: "Lines"
        width: parent.width
        spacing: 4
        Repeater {
            model: root.st.items.length
            Item {
                id: line
                required property int index
                readonly property var item: root.st.items[index] ?? ({ type: "break", label: "", color: "34", on: true })
                readonly property bool bare: item.type === "break" || item.type === "colors"
                width: parent.width; height: 40
                Row {
                    spacing: 10
                    anchors.verticalCenter: parent.verticalCenter
                    Switch { checked: line.item.on; anchors.verticalCenter: parent.verticalCenter; onToggled: on => FetchConfig.changeItem(line.index, { on }) }
                    Icon { width: 22; text: FetchConfig.kinds[line.item.type]?.icon ?? ""; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                    Label { width: 104; text: FetchConfig.kinds[line.item.type]?.label ?? line.item.type; size: 13; color: Theme.muted; anchors.verticalCenter: parent.verticalCenter }
                    Field { visible: !line.bare; width: 190; implicitHeight: 32; size: 13; text: line.item.label; input.onEditingFinished: if (text !== line.item.label) FetchConfig.changeItem(line.index, { label: text }) }
                    Repeater {
                        model: line.bare ? [] : [["34", Theme.primary], ["35", Theme.tertiary], ["36", Theme.text], ["33", "#e0be82"], ["32", "#9ec28f"], ["31", "#e0787a"]]
                        Rectangle {
                            required property var modelData
                            width: 18; height: 18; radius: 9; color: modelData[1]
                            anchors.verticalCenter: parent.verticalCenter
                            border { width: line.item.color === modelData[0] ? 3 : 0; color: Theme.surface }
                            scale: line.item.color === modelData[0] ? 1.25 : 1
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: FetchConfig.changeItem(line.index, { color: parent.modelData[0] }) }
                        }
                    }
                }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    Button { flat: true; icon: "󰁝"; size: 13; implicitHeight: 32; enabled: line.index > 0; onClicked: FetchConfig.move(line.index, -1) }
                    Button { flat: true; icon: "󰁅"; size: 13; implicitHeight: 32; enabled: line.index < root.st.items.length - 1; onClicked: FetchConfig.move(line.index, 1) }
                    Button { flat: true; icon: "󰩹"; size: 13; implicitHeight: 32; danger: true; onClicked: FetchConfig.remove(line.index) }
                }
            }
        }
    }
    Section {
        title: "Add"
        width: parent.width
        Setting {
            title: "Add a line"; stacked: true
            Segments { width: parent.width; options: Object.keys(FetchConfig.kinds).map(k => ({ text: FetchConfig.kinds[k].label, icon: FetchConfig.kinds[k].icon, value: k })); value: null; onPicked: v => FetchConfig.add(v) }
        }
        Setting { title: "Start over"; hint: "Back to the layout that came with the rice."; Button { text: "Reset"; danger: true; size: 13; onClicked: FetchConfig.reset() } }
    }
}
