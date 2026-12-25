import QtQuick

// A workspace as a lantern: lit where you are, embers where windows are, dark where nothing is.
Canvas {
    id: root
    property bool lit: false
    property bool used: false
    property bool hovered: false
    property color flame: Theme.tertiary
    readonly property string state_: [lit, used, hovered, flame, width].join(" ")
    implicitWidth: 40; implicitHeight: 66
    onState_Changed: requestPaint()
    onPaint: {
        // room around it for the light
        const c = getContext("2d"), s = height / 90;
        c.reset();
        c.translate(width / 2, 12 * s);
        c.scale(s, s);
        const fire = a => Qt.rgba(flame.r, flame.g, flame.b, a).toString(), rgba = a => `rgba(${Math.round(flame.r * 255)},${Math.round(flame.g * 255)},${Math.round(flame.b * 255)},${a})`;
        if (lit) {
            const g = c.createRadialGradient(0, 38, 4, 0, 38, 40);
            g.addColorStop(0, rgba(0.55)); g.addColorStop(0.5, rgba(0.2)); g.addColorStop(1, rgba(0));
            c.fillStyle = g;
            c.beginPath(); c.arc(0, 38, 40, 0, 2 * Math.PI); c.fill();
        }
        c.strokeStyle = lit || hovered ? "#cfe6ea" : "#9fc3cc";
        c.lineWidth = Math.max(2, 1.2 / s);
        c.fillStyle = "#0a1a2e";
        c.beginPath();
        c.moveTo(0, 0); c.lineTo(0, 12);
        c.moveTo(-14, 24); c.lineTo(0, 12); c.lineTo(14, 24); c.closePath();
        c.moveTo(-10, 52); c.lineTo(10, 52); c.lineTo(6, 60); c.lineTo(-6, 60); c.closePath();
        c.fill(); c.stroke();
        c.fillStyle = lit ? fire(1) : used ? "#7a6a4c" : "#12304a";
        c.beginPath(); c.moveTo(-11, 24); c.lineTo(11, 24); c.lineTo(8, 52); c.lineTo(-8, 52); c.closePath();
        c.fill(); c.stroke();
        if (lit) c.strokeStyle = "#0a1a2e";
        c.beginPath(); c.moveTo(0, 25); c.lineTo(0, 51); c.stroke();
    }
}
