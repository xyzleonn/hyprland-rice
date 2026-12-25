import Quickshell
import QtQuick
import QtQuick.Effects

// Time and date of the lantern theme on the wallpaper, a click opens the calendar.
Item {
    id: root
    property string screenName
    readonly property real f: Math.min(1.5, (parent?.parent?.width ?? 1920) / 1500)
    implicitWidth: Math.round(620 * f)
    implicitHeight: column.implicitHeight
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Column {
        id: column
        width: parent.width
        spacing: Math.round(10 * root.f)
        layer.enabled: true
        layer.effect: MultiEffect { autoPaddingEnabled: true; shadowEnabled: true; shadowColor: "#82d2e6"; shadowBlur: 1; blurMax: 48; shadowOpacity: 0.6; shadowVerticalOffset: 0; shadowHorizontalOffset: 0 }
        Text {
            width: parent.width; height: Math.round(150 * root.f)
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            text: Qt.formatTime(clock.date, Config.s.clock24 ? "HH:mm" : "h:mm")
            color: Theme.text
            renderType: Text.CurveRendering // sharp at this size
            font { family: "Cormorant Unicase"; pixelSize: Math.round(172 * root.f); weight: Font.Medium }
        }
        Ornament { width: parent.width }
        Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Qt.locale("en_GB").toString(clock.date, "dddd, d MMMM"); size: Math.round(25 * root.f) }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: UI.toggle("calendar", root.screenName, UI.placeOf(root)) }
}
