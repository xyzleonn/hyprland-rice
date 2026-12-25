import QtQuick

// The round corner between a bar over the whole screen and the desktop.
Canvas {
    id: root
    property color fill
    property color line: "transparent"
    property int thick: 0
    // which side of the screen it is on
    property bool mirrored: false
    property bool below: false
    transform: Scale { origin.x: root.width / 2; origin.y: root.height / 2; xScale: root.mirrored ? -1 : 1; yScale: root.below ? -1 : 1 }
    onFillChanged: requestPaint()
    onLineChanged: requestPaint()
    onThickChanged: requestPaint()
    onWidthChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"), r = width;
        c.reset();
        if (r < 1) return;
        c.fillStyle = fill;
        c.beginPath();
        c.moveTo(0, 0); c.lineTo(r, 0); c.arc(r, r, r, -Math.PI / 2, Math.PI, true); c.closePath();
        c.fill();
        if (!thick) return;
        c.strokeStyle = line;
        c.lineWidth = thick;
        c.beginPath();
        c.arc(r, r, r - thick / 2, -Math.PI / 2, Math.PI, true);
        c.stroke();
    }
}
