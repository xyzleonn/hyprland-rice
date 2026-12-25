import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick

// Dock of the pixel theme: the apps as slots of a game. Which ones is up to the settings (Bar), see Dock.qml.
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    anchors.bottom: true
    margins.bottom: 8
    implicitWidth: row.implicitWidth + 16
    implicitHeight: UI.taskbar - 8
    exclusiveZone: UI.taskbar - 8
    color: "transparent"
    WlrLayershell.namespace: "rice-hotbar"

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 14
        Repeater {
            model: Dock.slots(Math.floor((bar.modelData.width - 40) / 78))
            MouseArea {
                id: slot
                required property var modelData
                required property int index
                readonly property var windows: Dock.windows(modelData)
                readonly property bool active: windows.includes(Hyprland.activeToplevel)
                width: 64; height: 64
                hoverEnabled: true
                enabled: modelData !== null
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                // the middle button opens another window
                onClicked: e => e.button === Qt.RightButton ? UI.settings("Bar") : e.button === Qt.MiddleButton ? Apps.launch(modelData) : Dock.show(modelData)
                // white frame around the one in use
                Rectangle { visible: slot.active; anchors { fill: parent; margins: -4 } color: "#ffffff" }
                PixelBox { anchors.fill: parent; fill: slot.active ? "#ffe58a" : slot.containsMouse ? "#fffbe6" : Theme.surface }
                IconImage {
                    anchors { centerIn: parent; verticalCenterOffset: slot.pressed ? 2 : 0 }
                    visible: slot.modelData !== null
                    implicitSize: 40
                    source: slot.modelData ? Apps.icon(slot.modelData) : ""
                    // big pixels, like everything here
                    layer.enabled: true
                    layer.smooth: false
                    layer.textureSize: Qt.size(20, 20)
                }
                Label { visible: slot.index < Dock.most; x: 7; y: 3; text: slot.index + 1; size: 13; color: Theme.muted }
                Row {
                    anchors { right: parent.right; bottom: parent.bottom; margins: 8 }
                    spacing: 3
                    Repeater { model: Math.min(3, slot.windows.length); Rectangle { width: 6; height: 6; color: Theme.primary } }
                }
            }
        }
    }
}
