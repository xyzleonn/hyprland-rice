import QtQuick

// Wrought iron in the four corners of a box, for the lantern theme.
Item {
    id: root
    property int size: Math.max(18, Math.min(46, Math.round(Math.min(width, height) / 5)))
    Repeater {
        model: 4
        Canvas {
            required property int index
            readonly property string ink: Theme.secondary.toString()
            width: root.size; height: root.size
            x: index % 2 ? root.width - width : 0
            y: index > 1 ? root.height - height : 0
            transform: Scale { origin.x: root.size / 2; origin.y: root.size / 2; xScale: index % 2 ? -1 : 1; yScale: index > 1 ? -1 : 1 }
            onInkChanged: requestPaint()
            onPaint: {
                const c = getContext("2d"), s = width / 46;
                c.reset();
                c.scale(s, s);
                c.strokeStyle = ink;
                c.lineWidth = 1.5 / s;
                c.beginPath();
                c.moveTo(1, 46); c.lineTo(1, 13); c.quadraticCurveTo(1, 1, 13, 1); c.lineTo(46, 1);
                c.moveTo(9, 46); c.lineTo(9, 22); c.quadraticCurveTo(9, 9, 22, 9); c.lineTo(46, 9);
                c.moveTo(1, 1); c.lineTo(16, 16);
                c.moveTo(22.5, 19); c.arc(19, 19, 3.5, 0, 2 * Math.PI);
                c.stroke();
            }
        }
    }
}
