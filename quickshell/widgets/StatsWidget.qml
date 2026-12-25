import QtQuick
import QtQuick.Layouts
import qs

Column {
    id: root
    property var widget
    property bool awake: false
    width: 288
    spacing: 14
    // only measures while someone can see it
    property bool counted: false
    function count(on) { if (on !== counted) { counted = on; Stats.viewers += on ? 1 : -1; } }
    onAwakeChanged: count(awake)
    Component.onDestruction: count(false)

    component Meter: Column {
        id: meter
        property string name
        property real value
        property string info
        width: root.width; spacing: 6
        RowLayout {
            width: parent.width
            Label { Layout.fillWidth: true; text: meter.name; size: 13; color: Theme.muted }
            Label { text: meter.info; size: 13; font.bold: true }
        }
        Gauge { width: parent.width; value: meter.value; fill: meter.value > 0.9 ? Theme.error : Theme.primary }
    }
    Meter { name: "CPU"; value: Stats.cpu; info: Math.round(Stats.cpu * 100) + " %" }
    Meter { name: "Memory"; value: Stats.mem; info: Stats.memUsed.toFixed(1) + " GB" }
    Meter { visible: Stats.gpu >= 0; name: "GPU"; value: Stats.gpu; info: Math.round(Stats.gpu * 100) + " %  ·  " + Stats.gpuTemp + "°" }
    TapHandler { onTapped: UI.toggle("resources") }
}
