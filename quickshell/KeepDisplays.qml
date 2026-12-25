import Quickshell
import Quickshell.Wayland
import QtQuick

// "Keep these settings?" on every monitor, so it is seen even if one stays black.
PanelWindow {
    required property var modelData
    screen: modelData
    visible: Displays.asking
    color: "transparent"
    implicitWidth: 420
    implicitHeight: 160
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rice-panel"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    Rectangle {
        anchors.fill: parent
        radius: Theme.radius + 6
        color: Theme.surface
        border { width: 2; color: Theme.primary }
        Column {
            anchors.centerIn: parent
            spacing: 12
            Label { text: "Keep these display settings?"; size: 18; font.bold: true; anchors.horizontalCenter: parent.horizontalCenter }
            Label { text: `Going back in ${Displays.countdown} seconds.`; color: Theme.muted; anchors.horizontalCenter: parent.horizontalCenter }
            Row {
                spacing: 10
                anchors.horizontalCenter: parent.horizontalCenter
                Button { text: "Keep"; checked: true; onClicked: Displays.keep() }
                Button { text: "Go back"; onClicked: Displays.revert() }
            }
        }
    }
}
