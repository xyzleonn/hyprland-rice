import QtQuick

// A thin line with a small diamond in the middle, for the lantern theme.
Canvas {
    id: root
    property color color: Theme.secondary
    readonly property string ink: color.toString()
    implicitHeight: 18
    onInkChanged: requestPaint()
    onPaint: {
        const c = getContext("2d"), m = width / 2;
        c.reset();
        c.strokeStyle = ink;
        c.lineWidth = 1.4;
        c.beginPath();
        c.moveTo(0, 9); c.lineTo(m - 50, 9); c.quadraticCurveTo(m - 28, 0, m - 8, 9);
        c.moveTo(width, 9); c.lineTo(m + 50, 9); c.quadraticCurveTo(m + 28, 0, m + 8, 9);
        c.moveTo(m, 2); c.lineTo(m + 8, 9); c.lineTo(m, 16); c.lineTo(m - 8, 9); c.closePath();
        c.stroke();
    }
}
