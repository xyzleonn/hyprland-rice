import QtQuick

// A card of the settings with a heading that folds it. Config.s.settingsFolded remembers what is closed.
Rectangle {
    id: root
    property string title
    property string hint: ""
    // stays next to the heading, also while it is closed
    property alias extra: more.data
    default property alias content: column.data
    property alias spacing: column.spacing
    // open for now, because the search found something in it
    property bool peek: false
    property bool forced: false
    readonly property bool section: true
    readonly property string key: UI.settingsPage + "/" + title
    readonly property bool open: peek || forced || !Config.s.settingsFolded.includes(key)
    function toggle() {
        const others = Array.from(Config.s.settingsFolded).filter(k => k !== key), close = open;
        peek = false;
        Config.set("settingsFolded", close ? [...others, key] : others);
    }
    Component.onCompleted: UI.sectionsMoved()
    Component.onDestruction: UI.sectionsMoved()
    function flash() { light.run(); }
    readonly property int pad: 14
    implicitHeight: head.height + pad * 2 + (open ? column.implicitHeight + 10 : 0)
    radius: Theme.radius
    color: area.containsMouse && !open ? Theme.cardHover : Theme.card
    Flash { id: light; anchors.fill: parent; radius: root.radius }
    MouseArea { id: area; width: parent.width; height: head.height + root.pad * 2; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.toggle() }
    Item {
        id: head
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: root.pad }
        height: Math.max(20, texts.implicitHeight, more.height)
        Icon { id: arrow; width: 18; anchors.verticalCenter: parent.verticalCenter; text: "󰅀"; size: 16; color: area.containsMouse ? Theme.primary : Theme.muted; rotation: root.open ? 0 : -90; Behavior on rotation { NumberAnimation { duration: Theme.fast } } }
        Column {
            id: texts
            anchors { left: arrow.right; leftMargin: 8; right: more.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            Label { width: parent.width; text: root.title; font.bold: true }
            Label { visible: text !== ""; width: parent.width; text: root.hint; size: 12; color: Theme.muted }
        }
        Row { id: more; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8 }
    }
    Column {
        id: column
        visible: root.open
        anchors { left: parent.left; right: parent.right; top: head.bottom; margins: root.pad; topMargin: 10 }
        spacing: 10
    }
}
