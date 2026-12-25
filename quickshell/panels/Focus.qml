import QtQuick
import QtQuick.Layouts
import qs

// Opens from the focus time in the bar: clock, rounds and statistics. Focus is the singleton, not this file.
Item {
    id: root
    readonly property int panelWidth: 360
    readonly property real most: Math.max(1, ...Focus.last7.map(d => d.minutes))
    implicitHeight: head.height + 12 + list.contentHeight

    component Pair: RowLayout {
        property alias name: a.text
        property alias value: b.text
        width: parent.width
        Label { id: a; Layout.fillWidth: true; size: 13 }
        Label { id: b; size: 13; font.bold: true }
    }

    RowLayout {
        id: head
        width: parent.width
        height: 34
        Label { Layout.fillWidth: true; text: "Focus"; size: 16; font.bold: true }
        Button { icon: "󰒓"; size: 13; implicitHeight: 32; onClicked: UI.settings("Notifications & focus") }
    }
    Scroll {
        id: list
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 12; bottom: parent.bottom }
        Card {
            width: parent.width
            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Focus.running ? Focus.clock : Config.s.focusMinutes + ":00"; size: 48; font.bold: true; color: Focus.onBreak ? Theme.tertiary : Theme.text }
            Label {
                width: parent.width; horizontalAlignment: Text.AlignHCenter; size: 13; color: Theme.muted
                text: Focus.onBreak ? "Break" : Focus.running ? `Round ${Focus.round} of ${Math.max(Focus.round, Focus.rounds)}` : Focus.rounds === 1 ? "1 round" : Focus.rounds + " rounds"
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                Button { visible: !Focus.running; icon: "󰐊"; text: "Start"; checked: true; onClicked: Focus.start(Config.s.focusMinutes) }
                Button { visible: Focus.running; icon: "󰒭"; text: "Skip"; onClicked: Focus.skip() }
                Button { visible: Focus.running; icon: "󰓛"; text: "Stop"; onClicked: Focus.stop() }
            }
        }
        Card {
            visible: !Focus.running
            width: parent.width
            SettingSlider { stacked: true; title: "Focus time"; key: "focusMinutes"; from: 5; to: 120; step: 5; unit: " min" }
            SettingSlider { stacked: true; title: "Break"; key: "breakMinutes"; from: 0; to: 30; format: v => v ? v + " min" : "None" }
            SettingSlider { stacked: true; title: "Rounds"; key: "focusRounds"; from: 1; to: 8 }
        }
        Card {
            width: parent.width
            Pair { name: "Today"; value: Focus.text(Focus.today) }
            Pair { name: "This week"; value: Focus.text(Focus.week) }
            Row {
                id: chart
                width: parent.width; height: 92
                Repeater {
                    model: Focus.last7
                    Item {
                        id: day
                        required property var modelData
                        width: chart.width / 7; height: chart.height
                        Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: bar.top; bottomMargin: 2 } visible: day.modelData.minutes > 0; text: day.modelData.minutes; size: 10; color: Theme.muted }
                        Rectangle {
                            id: bar
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 18 }
                            width: 22; radius: Theme.round(4)
                            height: Math.max(2, 56 * day.modelData.minutes / root.most)
                            color: day.modelData.today ? Theme.primary : Theme.alpha(Theme.primary, 0.45)
                        }
                        Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } text: day.modelData.label; size: 11; color: day.modelData.today ? Theme.text : Theme.muted }
                    }
                }
            }
            Label { text: "Minutes of the last 7 days"; size: 12; color: Theme.muted }
            Pair { name: "Streak"; value: Focus.streak === 1 ? "1 day" : Focus.streak + " days" }
        }
    }
}
