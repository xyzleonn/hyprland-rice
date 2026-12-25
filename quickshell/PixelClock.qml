import Quickshell
import QtQuick

// Time, date and weather of the pixel theme on the wallpaper, a click opens the calendar.
Item {
    id: root
    property string screenName
    readonly property var now: Config.s.barWeather ? Weather.data?.current ?? null : null
    implicitWidth: Math.max(270, line.implicitWidth + 56)
    implicitHeight: 124
    SystemClock { id: clock; precision: SystemClock.Minutes }
    PixelBox { anchors.fill: parent }
    Text {
        x: 26; y: 14; height: 56
        verticalAlignment: Text.AlignVCenter
        text: Qt.formatTime(clock.date, Config.s.clock24 ? "HH:mm" : "h:mm")
        color: Theme.text
        font { family: Theme.font; pixelSize: 60; bold: true }
    }
    PixelWeather { visible: root.now !== null; anchors { right: parent.right; rightMargin: 24; top: parent.top; topMargin: 20 } dot: 4; code: root.now?.weather_code ?? 0; day: root.now?.is_day ?? 1 }
    Label { id: line; x: 26; y: 76; height: 28; size: 19; text: Qt.locale("en_GB").toString(clock.date, "ddd d MMM") + (root.now ? ", " + Weather.deg(root.now.temperature_2m) : "") }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: UI.toggle("calendar", root.screenName, UI.placeOf(root)) }
}
