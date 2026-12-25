import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import QtQuick

Rectangle {
    id: root
    property var notif
    property bool toast: false
    readonly property bool critical: notif?.urgency === NotificationUrgency.Critical
    readonly property string picture: notif?.image || (notif?.appIcon ? Quickshell.iconPath(notif.appIcon, true) : "")
    // the choices behind the clock button
    property bool menu: false
    signal activated()

    // popups have the shapes of the theme, in the list they are plain rows
    readonly property bool lantern: toast && Theme.lantern
    readonly property bool pixel: toast && Theme.pixel
    readonly property int pad: lantern ? 20 : pixel ? 22 : 12
    readonly property int head: pixel ? 38 : pad // the name tag of the pixel theme sticks out at the top
    implicitHeight: Math.max(64, texts.implicitHeight + head + pad)
    radius: Theme.radius
    color: pixel ? "transparent" : toast ? Theme.alpha(Theme.surface, Math.min(1, Theme.glassAlpha + 0.1)) : hover.hovered ? Theme.cardHover : Theme.card
    border { width: toast && !Theme.style ? Theme.border : 0; color: critical ? Theme.error : Theme.alpha(Theme.primary, 0.6) }
    HoverHandler { id: hover }
    Loader { anchors.fill: parent; active: root.lantern; sourceComponent: Corners { size: 24 } }
    Loader {
        anchors.fill: parent
        active: root.pixel
        sourceComponent: Item {
            PixelBox { anchors { fill: parent; topMargin: 14 } }
            PixelBox {
                x: 20; width: Math.min(tag.implicitWidth, root.width - 80) + 28; height: 30
                shaded: false; fill: root.critical ? Theme.error : Theme.secondary
                Label { id: tag; x: 14; width: parent.width - 28; height: parent.height; text: root.notif?.appName || "Message"; size: 14; font.bold: true; color: "#ffffff" }
            }
            PixelArt { anchors { right: parent.right; bottom: parent.bottom; margins: 14 } dot: 3; rows: ["#######", ".#####.", "..###..", "...#..."]; inks: ({ "#": Theme.error.toString() }) }
        }
    }

    TapHandler {
        onTapped: {
            const main = root.notif.actions.find(a => a.identifier === "default");
            if (main) main.invoke(); else root.notif.dismiss();
            root.activated();
        }
    }
    ClippingRectangle {
        id: pic
        visible: root.picture !== ""
        x: root.pad; y: root.head; width: 40; height: 40; radius: Theme.round(8)
        color: "transparent"
        Image { anchors.fill: parent; source: root.picture; sourceSize: Qt.size(80, 80); fillMode: Image.PreserveAspectFit }
    }
    Column {
        id: texts
        anchors { left: pic.visible ? pic.right : parent.left; right: parent.right; top: parent.top; margins: root.pad; leftMargin: pic.visible ? 12 : root.pad; topMargin: root.head }
        spacing: 3
        Label { width: parent.width - 52; text: root.notif?.appName ?? ""; size: 11; color: Theme.muted; visible: text !== "" && !root.pixel }
        Label { width: parent.width - 52; text: root.notif?.summary ?? ""; font.bold: true }
        Label { width: parent.width; visible: text !== ""; text: (root.notif?.body ?? "").replace(/<[^>]*>/g, ""); size: 13; color: Theme.muted; wrapMode: Text.Wrap; maximumLineCount: 4 }
        Row {
            spacing: 6
            topPadding: 5
            visible: buttons.count > 0
            Repeater {
                id: buttons
                model: (root.notif?.actions ?? []).filter(a => a.identifier !== "default" && a.text)
                Button { required property var modelData; text: modelData.text; size: 12; implicitHeight: 28; onClicked: { modelData.invoke(); root.activated(); } }
            }
        }
        // a click between the buttons must not count as a click on the card
        MouseArea {
            visible: root.menu
            width: parent.width
            height: later.implicitHeight
            Column {
                id: later
                width: parent.width
                topPadding: 5
                spacing: 5
                Label { text: "Remind me later"; size: 11; color: Theme.muted }
                Flow {
                    width: parent.width
                    spacing: 6
                    Button { text: "10 min"; size: 12; implicitHeight: 28; onClicked: Notifs.snooze(root.notif, Date.now() + 600000) }
                    Button { text: "1 hour"; size: 12; implicitHeight: 28; onClicked: Notifs.snooze(root.notif, Date.now() + 3600000) }
                    Button { text: "Tomorrow 9:00"; size: 12; implicitHeight: 28; onClicked: Notifs.snooze(root.notif, Notifs.tomorrow(9)) }
                    Button {
                        readonly property bool muted: Notifs.muted(root.notif?.appName)
                        visible: (root.notif?.appName ?? "") !== ""
                        icon: muted ? "󰂚" : "󰂛"; text: muted ? "Unmute app" : "Mute app"; size: 12; implicitHeight: 28
                        onClicked: { root.menu = false; if (muted) Notifs.unmute(root.notif.appName); else Notifs.mute(root.notif.appName); }
                    }
                }
            }
        }
    }
    Row {
        anchors { right: parent.right; top: parent.top; margins: root.pixel ? 10 : 6; topMargin: root.pixel ? 22 : 6 }
        Button {
            flat: true; icon: "󰥔"; size: 11; implicitWidth: 26; implicitHeight: 26
            checked: root.menu
            opacity: hover.hovered || root.menu ? 1 : 0
            onClicked: root.menu = !root.menu
        }
        Button {
            flat: true; icon: "󰅖"; size: 11; implicitWidth: 26; implicitHeight: 26
            opacity: hover.hovered ? 1 : 0
            onClicked: root.notif.dismiss()
        }
    }
}
