import QtQuick
import QtQuick.Layouts

// Presets and the ten bands, in the panel and on the Sound page.
Column {
    id: root
    spacing: 12

    component Band: Item {
        id: band
        required property int modelData
        required property int index
        readonly property real gain: Equalizer.gains[index]
        readonly property int knob: 14
        readonly property real way: rail.height - knob
        implicitHeight: 190
        activeFocusOnTab: true
        Keys.onUpPressed: put(gain + 1)
        Keys.onDownPressed: put(gain - 1)
        function put(v) {
            const n = Math.max(-12, Math.min(12, Math.round(v * 2) / 2));
            if (n !== gain) Equalizer.setBand(index, n);
        }

        Label {
            width: parent.width; height: 18
            horizontalAlignment: Text.AlignHCenter
            text: (band.gain > 0 ? "+" : "") + band.gain
            size: 11; color: band.gain ? Theme.text : Theme.outline
        }
        Item {
            id: rail
            y: 22; width: parent.width; height: parent.height - 44
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 6; height: parent.height; radius: Theme.round(3); color: Theme.line }
            // from 0 dB to the knob
            Rectangle {
                readonly property real middle: rail.height / 2
                readonly property real at: handle.y + band.knob / 2
                anchors.horizontalCenter: parent.horizontalCenter
                width: 6; radius: Theme.round(3)
                y: Math.min(middle, at); height: Math.abs(middle - at)
                color: handle.color
            }
            Rectangle {
                id: handle
                anchors.horizontalCenter: parent.horizontalCenter
                width: band.knob; height: band.knob; radius: Theme.round(band.knob / 2)
                y: (12 - band.gain) / 24 * band.way
                color: Equalizer.on ? Theme.primary : Theme.outline
                Gloss {}
                border { width: band.activeFocus || area.containsMouse ? 2 : 0; color: Theme.text }
            }
        }
        Label {
            anchors.bottom: parent.bottom
            width: parent.width; height: 18
            horizontalAlignment: Text.AlignHCenter
            text: band.modelData >= 1000 ? band.modelData / 1000 + "k" : band.modelData
            size: 11; color: Theme.muted
        }
        MouseArea {
            id: area
            anchors.fill: rail
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            function at(y) { band.put(12 - (y - band.knob / 2) / band.way * 24); }
            // a click on the knob itself does not move it
            onPressed: e => { band.forceActiveFocus(); if (Math.abs(e.y - handle.y - band.knob / 2) > band.knob / 2) at(e.y); }
            onPositionChanged: e => { if (pressed) at(e.y); }
            onDoubleClicked: band.put(0)
            onWheel: w => band.put(band.gain + (w.angleDelta.y > 0 ? 1 : -1))
        }
    }

    Label { visible: Equalizer.error !== ""; width: parent.width; text: Equalizer.error; size: 13; color: Theme.error; wrapMode: Text.Wrap }
    Segments {
        width: parent.width
        options: Equalizer.names.map(n => ({ text: n, value: n }))
        value: Equalizer.preset
        onPicked: n => Equalizer.use(n)
    }
    RowLayout {
        width: parent.width
        spacing: 0
        uniformCellSizes: true
        Repeater { model: Equalizer.bands; Band { Layout.fillWidth: true } }
    }
    RowLayout {
        width: parent.width
        spacing: 8
        visible: Equalizer.preset === ""
        Field { id: name; Layout.fillWidth: true; implicitHeight: 34; size: 13; placeholder: "Name for this preset"; input.maximumLength: 24; onAccepted: keep.clicked() }
        Button { id: keep; text: "Save"; size: 13; implicitHeight: 34; enabled: Equalizer.canSave(name.text); onClicked: if (enabled) { Equalizer.save(name.text); name.text = ""; } }
    }
    Button {
        visible: Equalizer.preset !== "" && !Equalizer.fixed[Equalizer.preset]
        flat: true; danger: true; icon: "󰩹"; text: `Delete "${Equalizer.preset}"`; size: 13; implicitHeight: 32
        onClicked: Equalizer.remove(Equalizer.preset)
    }

    // known curves, apart from the buttons above
    Label { text: "Audiophile"; size: 13; font.bold: true }
    Grid {
        id: curves
        width: parent.width
        columns: 2
        spacing: 6
        Repeater {
            model: Equalizer.audiophile
            Rectangle {
                id: curve
                required property var modelData
                readonly property bool on: Equalizer.preset === modelData.name
                width: (curves.width - curves.spacing) / 2; height: 46; radius: Theme.radiusSmall
                color: on ? Theme.primary : pick.containsMouse ? Theme.cardHover : Theme.card
                Column {
                    anchors { left: parent.left; right: parent.right; leftMargin: 12; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    Label { width: parent.width; text: curve.modelData.name; size: 13; color: curve.on ? Theme.ink : Theme.text }
                    Label { width: parent.width; text: curve.modelData.text; size: 11; color: curve.on ? Theme.alpha(Theme.ink, 0.8) : Theme.muted }
                }
                MouseArea { id: pick; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Equalizer.use(curve.modelData.name) }
            }
        }
    }
}
