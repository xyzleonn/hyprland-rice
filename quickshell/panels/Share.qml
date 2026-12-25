import Quickshell
import Quickshell.Wayland
import QtQuick
import qs

// Pick a monitor, a window or an area for screen sharing.
Scroll {
    id: root
    readonly property int panelWidth: 846
    implicitHeight: contentHeight
    focus: true
    Component.onCompleted: forceActiveFocus()

    component Choice: Rectangle {
        id: choice
        property var source
        property string icon
        property string text
        property string what
        width: 274; height: 190
        radius: Theme.radius
        activeFocusOnTab: true
        color: area.containsMouse ? Theme.cardHover : Theme.card
        border { width: activeFocus || area.containsMouse ? 2 : 0; color: Theme.primary }
        Keys.onReturnPressed: Share.answer(what)
        Keys.onSpacePressed: Share.answer(what)
        Item {
            anchors { fill: parent; margins: 10; bottomMargin: 38 }
            Image {
                anchors.centerIn: parent
                visible: !view.hasContent
                width: 48; height: 48; sourceSize: Qt.size(96, 96)
                source: choice.icon
            }
            ScreencopyView {
                id: view
                anchors.centerIn: parent
                captureSource: choice.source
                constraintSize: Qt.size(parent.width, parent.height)
            }
        }
        Row {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
            spacing: 8
            Image { id: small; visible: choice.icon !== ""; width: 18; height: 18; sourceSize: Qt.size(36, 36); source: choice.icon }
            Label { width: parent.width - (small.visible ? 26 : 0); text: choice.text; size: 13 }
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Share.answer(choice.what) }
    }

    Item {
        width: parent.width; height: 36
        Label { anchors.verticalCenter: parent.verticalCenter; text: "Share your screen"; size: 18; font.weight: Font.DemiBold }
        Row {
            anchors.right: parent.right
            spacing: 8
            Button { icon: "󰩭"; text: "Pick an area"; size: 13; onClicked: Share.answer("area") }
            Button { text: "Cancel"; size: 13; onClicked: Share.answer("") }
        }
    }
    Label { text: "Monitors"; size: 13; color: Theme.muted }
    Flow {
        width: parent.width; spacing: 12
        Repeater {
            model: Share.screens
            Choice {
                required property var modelData
                source: modelData; what: "screen:" + modelData.name
                text: modelData.name + (modelData.name === Config.s.primary ? ", main monitor" : "")
            }
        }
    }
    Label { visible: Share.windows.length > 0; text: "Windows"; size: 13; color: Theme.muted }
    Flow {
        width: parent.width; spacing: 12
        Repeater {
            model: Share.windows
            Choice {
                required property var modelData
                source: modelData.toplevel; what: "window:" + modelData.id; text: modelData.title
                icon: Quickshell.iconPath(DesktopEntries.heuristicLookup(modelData.app)?.icon || modelData.app, "application-x-executable")
            }
        }
    }
    Setting { width: parent.width; title: "Remember for this app"; hint: "It may share the same thing again without asking."; Switch { checked: Share.remember; onToggled: on => Share.remember = on } }
}
