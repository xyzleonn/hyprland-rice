import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import QtQuick

PanelWindow {
    screen: Quickshell.screens.find(s => s.name === UI.focusedScreen()) ?? UI.primaryScreen
    visible: Notifs.toasts.length > 0
    // the pixel theme talks from below, like in a game
    readonly property string place: Theme.pixel ? "left-bottom" : Config.s.toastPlace
    readonly property bool below: place.endsWith("bottom")
    readonly property bool fromLeft: place.startsWith("left")
    anchors { top: !below; bottom: below; left: fromLeft; right: place.startsWith("right") }
    margins { top: 8; right: 12; bottom: Theme.pixel ? 20 : 8; left: Theme.pixel ? 20 : 12 }
    implicitWidth: Theme.style ? 440 : 380
    implicitHeight: Math.max(1, list.implicitHeight)
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rice-toast"

    Column {
        id: list
        width: parent.width
        spacing: 8
        Repeater {
            model: ScriptModel { values: Notifs.toasts }
            NotifCard {
                id: card
                required property var modelData
                notif: modelData
                toast: true
                width: list.width
                onActivated: Notifs.hide(modelData)
                Timer {
                    interval: Config.s.toastSeconds * 1000
                    running: !area.hovered && card.notif?.urgency !== NotificationUrgency.Critical
                    onTriggered: Notifs.hide(card.modelData)
                }
                HoverHandler { id: area }
                NumberAnimation on x { from: place.startsWith("middle") ? 0 : fromLeft ? -60 : 60; to: 0; duration: Theme.slow; easing.type: Easing.OutCubic }
            }
        }
    }
}
