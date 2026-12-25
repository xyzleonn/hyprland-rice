import Quickshell.Widgets
import QtQuick
import qs

Row {
    id: root
    property var widget
    property bool awake
    width: 288
    spacing: 14
    ClippingRectangle {
        width: 88; height: 88
        radius: Theme.radiusSmall
        color: Theme.card
        Icon { visible: cover.status !== Image.Ready; anchors.centerIn: parent; text: "󰝚"; size: 32; color: Theme.muted }
        TapHandler { onTapped: UI.toggle("player", UI.focusedScreen(), UI.placeOf(root)) }
        Image { id: cover; anchors.fill: parent; source: Media.player?.trackArtUrl ?? ""; sourceSize: Qt.size(176, 176); fillMode: Image.PreserveAspectCrop; asynchronous: true }
    }
    Column {
        width: root.width - 102
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Label { width: parent.width; text: Media.title || "Nothing playing"; font.bold: true }
        Label { width: parent.width; text: Media.artist || Media.player?.identity || ""; size: 12; color: Theme.muted }
        Item { width: 1; height: 6 }
        Row {
            spacing: 6
            Button { flat: true; icon: "󰒮"; implicitHeight: 32; enabled: Media.player?.canGoPrevious ?? false; onClicked: Media.player.previous() }
            Button { checked: true; icon: Media.player?.isPlaying ? "󰏤" : "󰐊"; implicitWidth: 46; implicitHeight: 32; enabled: Media.player?.canTogglePlaying ?? false; onClicked: Media.player.togglePlaying() }
            Button { flat: true; icon: "󰒭"; implicitHeight: 32; enabled: Media.player?.canGoNext ?? false; onClicked: Media.player.next() }
        }
    }
}
