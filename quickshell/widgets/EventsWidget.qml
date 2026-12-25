import Quickshell
import QtQuick
import qs

Column {
    id: root
    property var widget
    property bool awake
    width: 288
    spacing: 8
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property string today: Events.key(clock.date)
    onTodayChanged: Events.refreshNext()
    Component.onCompleted: { Events.watchers++; Events.refreshNext(); }
    Component.onDestruction: Events.watchers--
    readonly property var list: Events.next.filter(e => e.end > clock.date || e.start >= clock.date).slice(0, 4)
    // the day it is shown under: one that already runs counts as today
    function when(e) { return e.start < clock.date ? clock.date : e.start; }
    function name(d) {
        const n = clock.date;
        return Events.same(d, n) ? "Today" : Events.same(d, new Date(n.getFullYear(), n.getMonth(), n.getDate() + 1)) ? "Tomorrow" : Events.en.toString(d, "ddd d MMM");
    }
    Label { text: "Next events"; font.bold: true; color: Theme.primary }
    Label { visible: root.list.length === 0; text: "Nothing in the next two weeks."; size: 13; color: Theme.muted }
    Repeater {
        model: root.list
        Item {
            id: line
            required property var modelData
            readonly property date day: root.when(modelData)
            width: root.width; height: 38
            Rectangle { y: 3; width: 3; height: 32; radius: 1.5; color: line.modelData.own ? Theme.primary : Theme.secondary }
            Label { x: 14; width: parent.width - 14; text: line.modelData.title; size: 13; font.bold: true }
            Label { x: 14; y: 20; width: parent.width - 14; text: root.name(line.day) + "  ·  " + Events.span(line.modelData, line.day); size: 12; color: Theme.muted }
            TapHandler { onTapped: { Events.pick(line.day); Events.window = true; } }
        }
    }
}
