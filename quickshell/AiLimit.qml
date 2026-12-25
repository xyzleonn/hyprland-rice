import QtQuick

// One plan limit: name, percent, bar, when it resets and when it runs out if that is sooner.
Column {
    id: root
    property string title
    property var limit
    readonly property real used: limit?.used ?? -1
    spacing: 6
    Item {
        width: parent.width; height: name.implicitHeight
        Label { id: name; text: root.title; size: 13 }
        Label { anchors.right: parent.right; text: AiUsage.percent(root.used); size: 13; font.bold: true; color: AiUsage.color(root.used, Theme.text) }
    }
    Gauge { width: parent.width; value: root.used / 100; fill: AiUsage.color(root.used, Theme.primary) }
    Label { width: parent.width; text: AiUsage.resets(root.limit); size: 12; color: Theme.muted }
    Label { visible: text !== ""; width: parent.width; text: AiUsage.forecast(root.limit); size: 12; color: Theme.tertiary }
}
