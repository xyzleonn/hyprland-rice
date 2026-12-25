import Quickshell
import Quickshell.Wayland
import QtQuick

// Above the hotbar of the pixel theme: free memory as hearts and how far the day is. Only on the free desktop.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    visible: !Spaces.covered(modelData.name)
    anchors.bottom: true
    margins.bottom: 10
    implicitWidth: 616
    implicitHeight: 58
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "rice-hearts"

    // the numbers are only read while someone sees them, and without asking the GPU
    property bool counted: false
    function count(on) { if (on !== counted) { counted = on; Stats.pets += on ? 1 : -1; } }
    onVisibleChanged: count(visible)
    Component.onCompleted: count(visible)
    Component.onDestruction: count(false)

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property real day: (clock.date.getHours() * 60 + clock.date.getMinutes()) / 1440
    readonly property int full: Stats.memTotal ? Math.max(1, Math.round((1 - Stats.mem) * 10)) : 0

    Rectangle {
        width: parent.width; height: 34
        color: Theme.text
        Row {
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 5
            Repeater {
                model: 10
                PixelArt {
                    required property int index
                    dot: 3
                    anchors.verticalCenter: parent.verticalCenter
                    rows: [".##.##.", "#w#####", "#######", ".#####.", "..###..", "...#..."]
                    inks: index < win.full ? ({ "#": "#ff5a50", w: "#ffffff" }) : ({ "#": "#6b6276", w: "#8f869a" })
                }
            }
            Item { width: 4; height: 1 }
            Label { text: Stats.memTotal ? `RAM ${Math.round(Stats.memTotal - Stats.memUsed)} GB free` : ""; size: 16; color: "#ffffff"; anchors.verticalCenter: parent.verticalCenter }
        }
        Label { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: `Day ${Math.round(win.day * 100)}%`; size: 16; color: "#ffffff" }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: UI.toggle("resources", win.modelData.name) }
    }
    PixelBox {
        y: 40; width: parent.width; height: 18
        shaded: false; fill: Theme.text
        Rectangle { x: 4; y: 4; width: Math.round((parent.width - 8) * win.day / 4) * 4; height: 10; color: "#b4dc74" }
    }
}
