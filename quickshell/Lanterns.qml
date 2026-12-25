import Quickshell
import Quickshell.Wayland
import QtQuick

// The workspaces of the lantern theme, at the bottom of the free desktop. Once windows cover it, they are in the bar.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    visible: !Spaces.covered(modelData.name)
    anchors.bottom: true
    margins.bottom: 10
    implicitWidth: row.implicitWidth + 40 // room for the light
    implicitHeight: 104
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "rice-lanterns"

    WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: e => Spaces.step(win.modelData.name, e.angleDelta.y > 0 ? -1 : 1) }
    Row {
        id: row
        anchors.horizontalCenter: parent.horizontalCenter
        Repeater {
            model: ScriptModel { values: Spaces.shown(win.modelData.name, 4); objectProp: "id" }
            MouseArea {
                id: spot
                required property var modelData
                readonly property var ws: modelData.ws
                width: 58; height: win.height
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ws ? ws.activate() : Spaces.go(modelData.id, win.modelData.name)
                Lantern {
                    // wider than its place, so the light is not cut off
                    anchors.centerIn: parent
                    width: 92; height: 98
                    lit: spot.ws?.active ?? false
                    used: (spot.ws?.toplevels.values.length ?? 0) > 0
                    hovered: spot.containsMouse
                    flame: spot.ws?.urgent ? Theme.error : Theme.tertiary
                }
            }
        }
    }
}
