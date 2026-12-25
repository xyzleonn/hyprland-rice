import QtQuick

Item {
    id: root
    property real from: 0
    property real to: 100
    property real step: 1
    property real value: 0
    property bool dimmed: false
    // only emitted for changes by the person, `live` while dragging
    signal moved(real value)
    signal released(real value)
    readonly property bool dragging: mouse.pressed
    property real shown: value
    onValueChanged: if (!dragging) shown = value

    implicitWidth: 200
    implicitHeight: 24
    activeFocusOnTab: true

    function apply(v, done) {
        const n = Math.max(from, Math.min(to, Math.round(v / step) * step));
        shown = Number(n.toFixed(4));
        moved(shown);
        if (done) released(shown);
    }
    Keys.onLeftPressed: apply(shown - step, true)
    Keys.onRightPressed: apply(shown + step, true)

    Rectangle {
        id: track
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 8; radius: Theme.round(4)
        color: Theme.line
        Rectangle {
            height: parent.height; radius: Theme.round(4)
            width: Math.max(8, parent.width * (root.shown - root.from) / (root.to - root.from))
            color: root.dimmed ? Theme.outline : Theme.primary
            Gloss {}
        }
    }
    Rectangle {
        readonly property int d: mouse.containsMouse || root.activeFocus ? 18 : 14
        width: d; height: d; radius: Theme.round(d / 2)
        color: root.dimmed ? Theme.outline : Theme.primary
        border.width: 3
        border.color: Theme.surface
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(root.width - width, root.width * (root.shown - root.from) / (root.to - root.from) - width / 2))
        Behavior on width { NumberAnimation { duration: Theme.fast } }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        function at(x, done) { root.apply(root.from + (root.to - root.from) * x / width, done); }
        onPressed: e => at(e.x, false)
        onPositionChanged: e => { if (pressed) at(e.x, false); }
        onReleased: e => at(e.x, true)
        onWheel: w => root.apply(root.shown + (w.angleDelta.y > 0 ? 1 : -1) * Math.max(root.step, (root.to - root.from) / 50), true)
    }
}
