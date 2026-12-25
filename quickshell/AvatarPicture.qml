import Quickshell.Widgets
import QtQuick

// The profile picture in a circle, or the Arch logo if there is none.
ClippingRectangle {
    id: root
    property int size: 46
    implicitWidth: size; implicitHeight: size
    radius: size / 2
    color: Theme.primary
    Icon { anchors.centerIn: parent; text: "󰣇"; size: root.size * 0.52; color: Theme.ink }
    Image { anchors.fill: parent; source: Avatar.url; sourceSize: Qt.size(root.size * 2, root.size * 2); fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready }
}
