import QtQuick
import qs

Column {
    id: root
    property var widget
    property bool awake
    width: 288
    spacing: 12
    readonly property var now: Weather.data?.current ?? null
    Label { visible: !root.now; width: parent.width; height: 60; wrapMode: Text.Wrap; color: Theme.muted; horizontalAlignment: Text.AlignHCenter; text: !Weather.configured ? "Choose a place in the settings" : Weather.error || "Loading …" }
    Row {
        visible: root.now !== null
        spacing: 14
        Icon { text: root.now ? Weather.icon(root.now.weather_code, root.now.is_day) : ""; size: 44; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
        Label { text: root.now ? Weather.deg(root.now.temperature_2m) : ""; size: 38; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Label { width: 130; text: root.now ? Weather.text(root.now.weather_code) : ""; size: 13 }
            Label { width: 130; text: Config.s.placeName; size: 12; color: Theme.muted }
        }
    }
    Row {
        visible: root.now !== null
        Repeater {
            model: Weather.hours.slice(0, 6)
            Column {
                required property var modelData
                width: 48; spacing: 3
                Label { width: parent.width; text: modelData.time; size: 11; color: Theme.muted; horizontalAlignment: Text.AlignHCenter }
                Icon { width: parent.width; text: Weather.icon(modelData.code, modelData.day); size: 18; color: Theme.secondary }
                Label { width: parent.width; text: Weather.deg(modelData.temp); size: 12; horizontalAlignment: Text.AlignHCenter }
            }
        }
    }
    TapHandler { onTapped: if (!Weather.configured) UI.settings("Weather") }
}
