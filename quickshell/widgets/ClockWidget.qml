import Quickshell
import QtQuick
import qs

Column {
    property var widget
    property bool awake
    width: 288
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Label { width: parent.width; text: Qt.formatTime(clock.date, Config.s.clock24 ? "HH:mm" : "h:mm AP"); size: Config.s.clock24 ? 72 : 52; font.bold: true; color: Theme.primary; horizontalAlignment: Text.AlignHCenter }
    Label { width: parent.width; text: Qt.locale("en_GB").toString(clock.date, "dddd, d MMMM"); size: 16; color: Theme.muted; horizontalAlignment: Text.AlignHCenter }
    TapHandler { onTapped: Events.toggle() }
}
