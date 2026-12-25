import Quickshell
import QtQuick
import QtQuick.Layouts
import qs

// Opens from the clock. Month, day and events are shared with the calendar window, see Events.qml.
Item {
    id: root
    implicitWidth: 620
    readonly property real upper: Math.max(cal.implicitHeight, weather.implicitHeight) + 14
    implicitHeight: upper + 52 + Math.min(200, agenda.contentHeight)
    readonly property var en: Events.en
    // starts at today, unless the window shows another day
    Component.onCompleted: { Weather.load(); Events.online(); if (!Events.window) Events.now(); }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    function week(d) {
        const t = new Date(d.getFullYear(), d.getMonth(), d.getDate());
        t.setDate(t.getDate() + 3 - (t.getDay() + 6) % 7);
        const first = new Date(t.getFullYear(), 0, 4);
        return 1 + Math.round(((t - first) / 86400000 - 3 + (first.getDay() + 6) % 7) / 7);
    }
    Column {
        id: cal
        width: 292
        spacing: 10
        Label { text: root.en.toString(clock.date, "dddd"); size: 14; color: Theme.primary; font.bold: true }
        Label { text: root.en.toString(clock.date, "d MMMM yyyy"); size: 22; font.bold: true }
        RowLayout {
            width: parent.width
            Label { Layout.fillWidth: true; text: root.en.toString(Events.month, "MMMM yyyy"); size: 14; color: Theme.muted }
            Button { flat: true; icon: "󰅁"; implicitHeight: 30; onClicked: Events.move(-1) }
            Button { flat: true; text: "Today"; size: 12; implicitHeight: 30; onClicked: Events.now() }
            Button { flat: true; icon: "󰅂"; implicitHeight: 30; onClicked: Events.move(1) }
        }
        Grid {
            columns: 8
            Repeater {
                model: ["", "Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                Label { required property string modelData; width: 36; height: 24; text: modelData; size: 12; color: Theme.outline; horizontalAlignment: Text.AlignHCenter }
            }
            Repeater {
                model: 48
                Rectangle {
                    required property int index
                    readonly property bool isWeek: index % 8 === 0
                    readonly property date day: Events.grid[Math.floor(index / 8) * 7 + Math.max(0, index % 8 - 1)]
                    readonly property bool today: !isWeek && day.toDateString() === clock.date.toDateString()
                    width: 36; height: 34; radius: Math.min(17, Theme.radiusSmall)
                    readonly property bool chosen: !isWeek && Events.same(day, Events.day)
                    readonly property var list: isWeek ? [] : Events.on(day)
                    color: today ? Theme.primary : !isWeek && cellArea.containsMouse ? Theme.cardHover : "transparent"
                    border { width: chosen ? 2 : 0; color: today ? Theme.text : Theme.primary }
                    Label {
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        text: parent.isWeek ? root.week(parent.day) : parent.day.getDate()
                        size: parent.isWeek ? 11 : 14
                        font.bold: parent.today
                        color: parent.today ? Theme.ink : parent.isWeek || parent.day.getMonth() !== Events.month.getMonth() ? Theme.outline : Theme.text
                    }
                    // a dot for events, in the second color when all of them are from online calendars
                    Rectangle {
                        visible: parent.list.length > 0
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 4 }
                        width: 4; height: 4; radius: 2
                        color: parent.today ? Theme.ink : parent.list.some(e => e.own) ? Theme.primary : Theme.secondary
                    }
                    MouseArea {
                        id: cellArea
                        anchors.fill: parent
                        enabled: !parent.isWeek
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Events.pick(parent.day)
                        onDoubleClicked: Events.edit(Events.blank(parent.day))
                    }
                }
            }
        }
        WheelHandler { onWheel: e => Events.move(e.angleDelta.y > 0 ? -1 : 1) }
    }

    // the chosen day, across the whole panel
    Rectangle { y: root.upper; width: parent.width; height: 1; color: Theme.line }
    RowLayout {
        id: dayHead
        y: root.upper + 12
        width: parent.width
        height: 32
        Label { Layout.fillWidth: true; text: root.en.toString(Events.day, "dddd, d MMMM"); size: 14; font.bold: true }
        Button { flat: true; icon: "󰐕"; text: "New event"; size: 12; implicitHeight: 30; onClicked: Events.edit(Events.blank(Events.day)) }
        Button { flat: true; icon: "󰃭"; text: "Open calendar"; size: 12; implicitHeight: 30; onClicked: { UI.close(); Events.window = true; } }
    }
    Scroll {
        id: agenda
        anchors { left: parent.left; right: parent.right; top: dayHead.bottom; topMargin: 8; bottom: parent.bottom }
        spacing: 6
        Label { visible: Events.today.length === 0; text: "Nothing planned."; size: 13; color: Theme.muted }
        Repeater {
            model: Events.today
            EventRow { required property var modelData; width: parent.width; event: modelData; day: Events.day; onClicked: if (event.own) Events.edit(event); else { UI.close(); Events.window = true; } }
        }
        Repeater { model: Events.problems; Label { required property string modelData; width: parent.width; text: modelData; size: 12; color: Theme.error } }
    }

    Rectangle { x: 306; width: 1; height: root.upper - 14; color: Theme.line }

    Column {
        id: weather
        x: 322
        width: root.width - x
        spacing: 14
        readonly property var now: Weather.data?.current

        Column {
            visible: !Weather.configured
            width: parent.width
            spacing: 12
            topPadding: 60
            Icon { text: "󰖕"; size: 56; color: Theme.primary; anchors.horizontalCenter: parent.horizontalCenter }
            Label { width: parent.width; text: "Set your city to see the weather here."; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; color: Theme.muted }
            Button { text: "Choose city"; checked: true; anchors.horizontalCenter: parent.horizontalCenter; onClicked: UI.settings("Weather") }
        }
        Label { visible: Weather.configured && !Weather.data; text: Weather.error || "Loading…"; color: Theme.muted }

        RowLayout {
            visible: Weather.data !== null
            width: parent.width
            spacing: 14
            Icon { text: Weather.icon(weather.now?.weather_code, weather.now?.is_day); size: 58; color: Theme.secondary }
            Column {
                Layout.fillWidth: true
                Label { text: weather.now ? Weather.deg(weather.now.temperature_2m) : ""; size: 34; font.bold: true }
                Label { width: parent.width; text: Weather.text(weather.now?.weather_code); size: 14 }
                Label { width: parent.width; text: Config.s.placeName; size: 13; color: Theme.muted }
            }
        }
        Label {
            visible: Weather.data !== null
            width: parent.width; size: 12; color: Theme.muted
            text: weather.now ? `Feels like ${Weather.deg(weather.now.apparent_temperature)}   Wind ${Math.round(weather.now.wind_speed_10m)} km/h   Humidity ${weather.now.relative_humidity_2m} %` : ""
        }
        Row {
            visible: Weather.data !== null
            Repeater {
                model: Weather.hours.filter((h, i) => i % 2 === 0)
                Column {
                    required property var modelData
                    width: weather.width / 4
                    spacing: 4
                    Label { text: modelData.time; size: 11; color: Theme.muted; anchors.horizontalCenter: parent.horizontalCenter }
                    Icon { text: Weather.icon(modelData.code, modelData.day); size: 20; anchors.horizontalCenter: parent.horizontalCenter }
                    Label { text: Weather.deg(modelData.temp); size: 13; anchors.horizontalCenter: parent.horizontalCenter }
                }
            }
        }
        Rectangle { visible: Weather.data !== null; width: parent.width; height: 1; color: Theme.line }
        Repeater {
            model: Weather.days
            RowLayout {
                required property var modelData
                width: weather.width
                spacing: 10
                Label { text: root.en.toString(modelData.date, "ddd"); size: 13; Layout.preferredWidth: 36 }
                Icon { text: Weather.icon(modelData.code, 1); size: 18; color: Theme.secondary; Layout.preferredWidth: 24 }
                Label { text: "󰖌 " + (modelData.rain ?? 0) + " %"; font.family: Theme.icons; size: 12; color: Theme.muted; Layout.fillWidth: true }
                Label { text: Weather.deg(modelData.min); size: 13; color: Theme.muted }
                Label { text: Weather.deg(modelData.max); size: 13; font.bold: true; Layout.preferredWidth: 30; horizontalAlignment: Text.AlignRight }
            }
        }
    }
}
