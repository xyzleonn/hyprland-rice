import Quickshell
import Quickshell.Widgets
import QtQuick

// One workspace in the bar. How it looks is chosen in the settings, see WorkspaceStyles.qml.
Item {
    id: root
    property string kind: Theme.value("workspaceStyle")
    property int n: 1
    property bool active: false     // seen on its monitor
    property bool focused: active   // and that monitor is in use
    property bool used: false       // has windows
    property bool urgent: false
    property bool hovered: false
    property var icons: []          // of its windows, for "apps"
    readonly property color tint: urgent ? Theme.error : focused ? (Theme.pixel ? "#e8443c" : Theme.primary) : active ? Theme.text
        : hovered ? Theme.tertiary : Theme.alpha(Theme.muted, used ? 0.7 : 0.35)
    // how far a mark stays away from the sides of its cell, so the bar can count from what is seen
    readonly property int slack: ({ dots: 5, pills: 4, lines: 3, squares: 4, hearts: 3, stars: 3, paws: 3, pacman: 3, apps: icons.length ? 0 : 5 })[kind] ?? 0
    readonly property var signs: WorkspaceStyles.signs[kind] ?? null
    implicitWidth: Math.max(18, look.item?.implicitWidth ?? 0)
    implicitHeight: 24

    Loader {
        id: look
        anchors.centerIn: parent
        sourceComponent: ({ dots: dot, pills: pill, lines: line, squares: square, lanterns: lantern, pacman: pacman, apps: root.icons.length ? apps : dot })[root.kind] ?? (root.signs ? sign : text)
    }
    component Shape: Rectangle {
        color: root.tint
        Behavior on color { ColorAnimation { duration: Theme.fast } }
        Behavior on implicitWidth { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Theme.fast } }
    }
    Component { id: dot; Shape { implicitWidth: 8; implicitHeight: 8; radius: Theme.round(4); scale: root.focused ? 1.15 : 1 } }
    Component { id: pill; Item { implicitWidth: bit.implicitWidth + 8; implicitHeight: 8; Shape { id: bit; anchors.centerIn: parent; implicitWidth: root.active ? 26 : 8; width: implicitWidth; height: 8; radius: Theme.round(4) } } }
    Component { id: line; Item { implicitWidth: bit.implicitWidth + 6; implicitHeight: 4; Shape { id: bit; anchors.centerIn: parent; implicitWidth: root.active ? 22 : 12; width: implicitWidth; height: root.active ? 4 : 3; radius: 2 } } }
    Component { id: square; Shape { implicitWidth: 10; implicitHeight: 10; radius: 2; rotation: root.active && !Theme.pixel ? 45 : 0; Behavior on rotation { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutBack } } } }
    Component {
        id: lantern
        Item {
            implicitWidth: 22; implicitHeight: 24
            Lantern { anchors.centerIn: parent; width: 32; height: 34; lit: root.active; used: root.used; hovered: root.hovered; opacity: root.focused || !root.active ? 1 : 0.75; flame: root.urgent ? Theme.error : "#ffe3a0" }
        }
    }
    Component {
        id: text
        Rectangle {
            implicitWidth: Math.max(22, word.implicitWidth + 12); implicitHeight: 22
            radius: Theme.round(11)
            color: root.active ? root.tint : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.fast } }
            Label { id: word; anchors.centerIn: parent; text: WorkspaceStyles.word(root.kind, root.n); size: 13; font.bold: root.active; color: !root.active ? root.tint : root.focused || root.urgent ? Theme.ink : Theme.surface }
        }
    }
    Component { id: sign; Item { implicitWidth: 22; implicitHeight: 22; Icon { anchors.centerIn: parent; text: root.active || root.used ? root.signs[0] : root.signs[1]; size: root.active ? 17 : 14; color: root.tint } } }
    Component {
        id: apps
        Rectangle {
            implicitWidth: row.implicitWidth + 10; implicitHeight: 24
            radius: Theme.round(8)
            color: root.active || root.urgent ? Theme.alpha(root.tint, 0.28) : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.fast } }
            Row {
                id: row
                anchors.centerIn: parent
                spacing: 3
                opacity: root.active || root.hovered ? 1 : 0.6
                Repeater { model: root.icons.slice(0, 3); IconImage { required property string modelData; implicitSize: 16; source: modelData } }
                Label { visible: root.icons.length > 3; anchors.verticalCenter: parent.verticalCenter; text: "+" + (root.icons.length - 3); size: 11; color: Theme.muted }
            }
        }
    }
    // Pac-Man is where you are, ghosts are where windows are, the rest is still to be eaten
    Component {
        id: pacman
        Item {
            implicitWidth: 22; implicitHeight: 22
            Rectangle { visible: !root.active && !root.used; anchors.centerIn: parent; width: 5; height: 5; radius: 2.5; color: root.urgent || root.hovered ? root.tint : Theme.alpha(Theme.text, 0.6) }
            Icon { visible: !root.active && root.used; anchors.centerIn: parent; text: "󰊠"; size: 17; color: root.urgent ? Theme.error : WorkspaceStyles.ghosts[(root.n - 1) % WorkspaceStyles.ghosts.length]; opacity: root.hovered ? 1 : 0.85 }
            Canvas {
                id: pac
                visible: root.active
                anchors.centerIn: parent
                width: 16; height: 16
                property real mouth: 0.2
                readonly property color body: root.urgent ? Theme.error : "#ffd83d"
                opacity: root.focused ? 1 : 0.6
                onMouthChanged: requestPaint()
                onBodyChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d");
                    c.reset();
                    c.fillStyle = body;
                    c.beginPath();
                    c.moveTo(8, 8);
                    c.arc(8, 8, 7.5, mouth * Math.PI, (2 - mouth) * Math.PI);
                    c.closePath();
                    c.fill();
                }
                // two bites on arrival
                SequentialAnimation on mouth {
                    running: root.focused && Config.s.animations
                    loops: 2
                    NumberAnimation { to: 0.02; duration: 110 }
                    NumberAnimation { to: 0.2; duration: 110 }
                }
            }
        }
    }
}
