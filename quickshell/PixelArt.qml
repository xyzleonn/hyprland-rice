import QtQuick

// A picture out of letters: every letter is a square in the color `inks` gives it.
Canvas {
    id: root
    property var rows: []
    property var inks: ({})
    property int dot: 3
    implicitWidth: (rows[0]?.length ?? 0) * dot
    implicitHeight: rows.length * dot
    onRowsChanged: requestPaint()
    onInksChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        rows.forEach((row, y) => [...row].forEach((c, x) => {
            if (!inks[c]) return;
            ctx.fillStyle = inks[c];
            ctx.fillRect(x * dot, y * dot, dot, dot);
        }));
    }
}
