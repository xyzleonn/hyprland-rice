import QtQuick

// One value over time, the newest on the right. The mouse shows an earlier one.
Item {
    id: root
    property var past: []
    property int kept: Stats.kept
    // the value at the top
    property real most: 1
    property var format: v => Math.round(v * 100) + "%"
    property color ink: Theme.primary
    implicitHeight: 56

    readonly property real gap: width / (kept - 1)
    readonly property int first: kept - past.length
    readonly property int at: mouse.containsMouse && past.length ? Math.max(0, Math.min(past.length - 1, Math.round(mouse.mouseX / gap) - first)) : -1
    function py(v) { return 2 + (height - 3) * (1 - Math.max(0, Math.min(1, v / most))); }

    Rectangle { width: parent.width; height: 1; anchors.bottom: parent.bottom; color: Theme.line }
    Canvas {
        id: canvas
        anchors.fill: parent
        Connections { target: root; function onPastChanged() { canvas.requestPaint(); } function onMostChanged() { canvas.requestPaint(); } function onInkChanged() { canvas.requestPaint(); } }
        onPaint: {
            const c = getContext("2d");
            c.clearRect(0, 0, width, height);
            if (root.past.length < 2) return;
            const x = i => (root.first + i) * root.gap;
            c.beginPath();
            root.past.forEach((v, i) => i ? c.lineTo(x(i), root.py(v)) : c.moveTo(x(i), root.py(v)));
            c.strokeStyle = root.ink; c.lineWidth = 2; c.lineJoin = "round";
            c.stroke();
            c.lineTo(width, height); c.lineTo(x(0), height); c.closePath();
            c.fillStyle = Theme.alpha(root.ink, 0.14);
            c.fill();
        }
    }
    Rectangle {
        visible: root.at >= 0
        x: Math.round((root.first + root.at) * root.gap); width: 1; height: parent.height; color: Theme.outline
        Rectangle { x: -4; y: root.py(root.past[root.at] ?? 0) - 4; width: 9; height: 9; radius: 5; color: root.ink; border { width: 2; color: Theme.surface } }
    }
    Rectangle {
        visible: root.at >= 0
        x: Math.max(0, Math.min(root.width - width, (root.first + root.at) * root.gap - width / 2)); y: -height - 2; z: 2
        width: tip.implicitWidth + 14; height: 22; radius: Theme.round(6); color: Theme.high
        Label { id: tip; anchors.centerIn: parent; size: 12; text: root.at < 0 ? "" : root.format(root.past[root.at]) + (root.at === root.past.length - 1 ? "  now" : "  " + (root.past.length - 1 - root.at) * 2 + " s ago") }
    }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
}
