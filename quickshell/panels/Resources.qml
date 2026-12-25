import QtQuick
import QtQuick.Layouts
import qs

// Opens from the pet in the bar: CPU, GPU, memory, network, disks and the busiest programs.
Item {
    id: root
    readonly property int panelWidth: 400
    property string by: "cpu"
    readonly property real load: Math.max(0, Config.s.petSource === "gpu" ? Stats.gpu : Config.s.petSource === "mem" ? Stats.mem : Stats.cpu)
    implicitHeight: head.height + 12 + list.contentHeight
    Component.onCompleted: { Stats.viewers++; Resources.viewers++; }
    Component.onDestruction: { Stats.viewers--; Resources.viewers--; }

    component Head: RowLayout {
        property alias icon: i.text
        property alias name: a.text
        property alias info: b.text
        property alias value: c.text
        width: parent.width
        spacing: 8
        Icon { id: i; size: 16; color: Theme.secondary }
        Label { id: a; size: 13; font.bold: true }
        Label { id: b; Layout.fillWidth: true; size: 12; color: Theme.muted }
        Label { id: c; size: 16; font.bold: true }
    }
    component Meter: Column {
        property alias name: n.text
        property alias info: v.text
        property alias value: g.value
        width: parent.width
        spacing: 6
        RowLayout {
            width: parent.width
            Label { id: n; Layout.fillWidth: true; size: 13 }
            Label { id: v; size: 12; color: Theme.muted }
        }
        Gauge { id: g; width: parent.width; fill: value >= 0.9 ? Theme.error : Theme.primary }
    }

    RowLayout {
        id: head
        width: parent.width
        height: 56
        spacing: 14
        Pet { size: 2; load: root.load }
        Column {
            Layout.fillWidth: true
            Label { text: "Resources"; size: 16; font.bold: true }
            Label { text: Stats.uptime ? "Up for " + Stats.uptime : ""; size: 12; color: Theme.muted }
        }
        Button { icon: "󰍛"; text: "btop"; size: 13; implicitHeight: 32; onClicked: { UI.close(); UI.run([Config.s.terminal, "-e", "btop"]); } }
        Button { icon: "󰒓"; size: 13; implicitHeight: 32; onClicked: UI.settings("Bar") }
    }
    Scroll {
        id: list
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 12; bottom: parent.bottom }
        Card {
            width: parent.width
            Head { icon: "󰻠"; name: "CPU"; info: Resources.temp === null ? "" : Resources.temp + "°"; value: Math.round(Stats.cpu * 100) + "%" }
            Graph { width: parent.width; past: Stats.cpuPast }
            // one bar per thread
            Row {
                id: cores
                width: parent.width; height: 26; spacing: 3
                Repeater {
                    model: Resources.cores.length
                    Rectangle {
                        required property int index
                        readonly property real load: Resources.cores[index] ?? 0
                        width: (cores.width - 3 * (Resources.cores.length - 1)) / Resources.cores.length; height: cores.height
                        radius: 3; color: Theme.line
                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width; height: Math.max(2, parent.height * parent.load); radius: 3
                            color: Theme.primary
                            Behavior on height { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
                        }
                    }
                }
            }
        }
        Card {
            visible: Stats.gpu >= 0
            width: parent.width
            Head { icon: "󰢮"; name: "GPU"; info: Stats.gpuTemp + "°  ·  " + Math.round(Stats.watts) + " W"; value: Math.round(Stats.gpu * 100) + "%" }
            Graph { width: parent.width; past: Stats.gpuPast }
            Meter { name: "Video memory"; info: Stats.vramUsed.toFixed(1) + " of " + Stats.vramTotal.toFixed(1) + " GB"; value: Stats.vramTotal ? Stats.vramUsed / Stats.vramTotal : 0 }
        }
        Card {
            width: parent.width
            Head { icon: "󰘚"; name: "Memory"; info: Stats.memUsed.toFixed(1) + " of " + Stats.memTotal.toFixed(1) + " GB"; value: Math.round(Stats.mem * 100) + "%" }
            Graph { width: parent.width; past: Stats.memPast }
        }
        Card {
            width: parent.width
            Head { icon: "󰛳"; name: "Network"; info: "󰁝 " + Resources.size(Resources.up) + "/s"; value: "󰁅 " + Resources.size(Resources.down) + "/s" }
            Graph { width: parent.width; past: Resources.downPast; most: Math.max(102400, ...Resources.downPast); format: v => Resources.size(v) + "/s" }
        }
        Card {
            width: parent.width
            spacing: 8
            RowLayout {
                width: parent.width
                Label { Layout.fillWidth: true; text: "Programs"; size: 13; font.bold: true }
                Segments { Layout.preferredWidth: implicitWidth; options: [{ text: "CPU", value: "cpu" }, { text: "Memory", value: "mem" }]; value: root.by; onPicked: v => root.by = v }
            }
            Repeater {
                model: 6
                RowLayout {
                    required property int index
                    readonly property var app: Resources.apps[root.by][index] ?? null
                    width: parent.width; height: 22
                    Label { Layout.fillWidth: true; text: parent.app?.name ?? ""; size: 13 }
                    Label { Layout.preferredWidth: 70; text: parent.app ? (parent.app.cpu * 100).toFixed(1) + "%" : ""; size: 13; horizontalAlignment: Text.AlignRight; font.bold: root.by === "cpu"; color: root.by === "cpu" ? Theme.text : Theme.muted }
                    Label { Layout.preferredWidth: 80; text: parent.app ? Resources.size(parent.app.mem) : ""; size: 13; horizontalAlignment: Text.AlignRight; font.bold: root.by === "mem"; color: root.by === "mem" ? Theme.text : Theme.muted }
                }
            }
        }
        Card {
            visible: Resources.disks.length > 0
            width: parent.width
            Repeater {
                model: Resources.disks
                Meter { required property var modelData; name: modelData.name; info: Resources.size(modelData.used) + " of " + Resources.size(modelData.total); value: modelData.used / modelData.total }
            }
        }
    }
}
