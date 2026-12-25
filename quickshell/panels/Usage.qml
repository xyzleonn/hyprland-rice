import QtQuick
import QtQuick.Layouts
import qs

// Opens from the AI usage in the bar: plan limits per tool, tokens of the week and models.
Item {
    id: root
    readonly property int panelWidth: 360
    readonly property real most: Math.max(1, ...AiUsage.days.map(d => d.tokens))
    implicitHeight: head.height + 12 + list.contentHeight
    Component.onCompleted: AiUsage.viewers++
    Component.onDestruction: AiUsage.viewers--

    component Head: RowLayout {
        property string name
        property real updated
        width: parent.width
        spacing: 8
        ClaudeLogo { visible: parent.name === "Claude"; size: 14 }
        Label { Layout.fillWidth: true; text: parent.name; size: 13; font.bold: true }
        Label { text: AiUsage.age(parent.updated); size: 12; color: Theme.muted }
    }
    component Pair: RowLayout {
        property alias name: a.text
        property alias value: b.text
        width: parent.width
        Label { id: a; Layout.fillWidth: true; size: 13 }
        Label { id: b; size: 13; font.bold: true }
    }

    Label { id: head; height: 34; text: "AI usage"; size: 16; font.bold: true }
    Button {
        anchors { right: parent.right; verticalCenter: head.verticalCenter }
        flat: true; size: 13; implicitHeight: 32
        icon: "󰑐"; text: AiUsage.asking ? "Asking…" : "Refresh"
        enabled: !AiUsage.asking
        onClicked: AiUsage.refresh()
    }
    Scroll {
        id: list
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 12; bottom: parent.bottom }
        Card {
            width: parent.width
            spacing: 14
            Head { name: "Claude"; updated: AiUsage.updated }
            AiLimit { width: parent.width; title: "5 hours"; limit: AiUsage.fiveHour }
            AiLimit { width: parent.width; title: "Week"; limit: AiUsage.week }
            Label {
                visible: !AiUsage.fiveHour && !AiUsage.week || AiUsage.problem !== ""
                width: parent.width; wrapMode: Text.Wrap; size: 12; color: Theme.muted
                text: AiUsage.asking ? "Asking Claude Code…" : AiUsage.problem || "Shows up after the next Claude Code answer."
            }
        }
        Repeater {
            model: AiUsage.others
            Card {
                id: tool
                required property var modelData
                width: parent.width
                spacing: 14
                Head { name: tool.modelData.name; updated: tool.modelData.updated }
                Repeater {
                    model: tool.modelData.windows
                    AiLimit { required property var modelData; width: parent.width; title: modelData.title; limit: AiUsage.current(modelData) }
                }
            }
        }
        Card {
            width: parent.width
            Pair { name: "Tokens today"; value: AiUsage.days.length ? AiUsage.count(AiUsage.days[AiUsage.days.length - 1].tokens) : "–" }
            Row {
                id: chart
                width: parent.width; height: 92
                Repeater {
                    model: AiUsage.days
                    Item {
                        id: day
                        required property var modelData
                        required property int index
                        readonly property bool today: index === AiUsage.days.length - 1
                        width: chart.width / 7; height: chart.height
                        Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: bar.top; bottomMargin: 2 } visible: day.modelData.tokens > 0; text: AiUsage.count(day.modelData.tokens); size: 10; color: Theme.muted }
                        Rectangle {
                            id: bar
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 18 }
                            width: 22; radius: 4
                            height: Math.max(2, 56 * day.modelData.tokens / root.most)
                            color: day.today ? Theme.primary : Theme.alpha(Theme.primary, 0.45)
                        }
                        Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } text: day.modelData.day; size: 11; color: day.today ? Theme.text : Theme.muted }
                    }
                }
            }
            Label { text: "Last 7 days, without cache reads"; size: 12; color: Theme.muted }
        }
        Card {
            visible: AiUsage.models.length > 0
            width: parent.width
            Repeater {
                model: AiUsage.models
                Column {
                    required property var modelData
                    width: parent.width
                    spacing: 6
                    Pair { name: modelData.name; value: modelData.share < 0.01 ? "<1%" : Math.round(modelData.share * 100) + "%" }
                    Gauge { width: parent.width; value: modelData.share }
                }
            }
        }
    }
}
