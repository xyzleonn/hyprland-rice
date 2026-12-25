import QtQuick
import qs

Scroll {
    Card {
        width: parent.width
        Setting {
            title: "Night light"; hint: Config.s.night !== "sun" ? "Warmer colors, easier on the eyes in the evening." : Weather.configured ? "From sunset to sunrise." + Sun.times : "Needs a place, see Weather. Until then the times below count."
            Segments {
                options: [{ text: "Off", value: "off" }, { text: "On", value: "on" }, { text: "Schedule", value: "schedule" }, { text: "Sun", value: "sun" }]
                value: Config.s.night
                onPicked: v => Config.set("night", v)
            }
        }
        Setting {
            title: "From and to"; enabled: Config.s.night === "schedule" || Config.s.night === "sun" && !Sun.known
            Row {
                spacing: 10
                TimeField { key: "nightFrom" }
                Label { text: "to"; anchors.verticalCenter: parent.verticalCenter; color: Theme.muted }
                TimeField { key: "nightTo" }
            }
        }
        Setting {
            title: "Dark mode from sunset to sunrise"; hint: Weather.configured ? "Light during the day." + (Config.s.night === "sun" ? "" : Sun.times) + " You can still switch by hand, until the sun does." : "Needs a place, see Weather."
            Switch { checked: Config.s.darkAuto; onToggled: on => Config.set("darkAuto", on) }
        }
        SettingSlider { title: "Warmth"; key: "nightTemp"; from: 2500; to: 6000; step: 100; unit: " K" }
    }
}
