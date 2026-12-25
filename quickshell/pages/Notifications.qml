import QtQuick
import qs

Scroll {
    Section {
        title: "Notifications"
        width: parent.width
        Setting { title: "Do not disturb"; hint: "New notifications only show up in the dashboard."; Switch { checked: Notifs.dnd; onToggled: on => Notifs.dnd = on } }
        SettingSlider { title: "Show notifications for"; key: "toastSeconds"; from: 2; to: 20; unit: " s" }
        Setting {
            themed: Theme.pixel
            title: "Place"; stacked: true
            Segments {
                width: parent.width
                options: [{ text: "Top left", value: "left" }, { text: "Top", value: "middle" }, { text: "Top right", value: "right" }, { text: "Bottom left", value: "left-bottom" }, { text: "Bottom", value: "middle-bottom" }, { text: "Bottom right", value: "right-bottom" }]
                value: Config.s.toastPlace
                onPicked: v => Config.set("toastPlace", v)
            }
        }
        Setting { title: "Try it"; Button { text: "Send a test"; size: 13; onClicked: Notifs.send("Hello", "This is what a notification looks like.") } }
    }
    Section {
        title: "Mute"
        width: parent.width
        Setting { title: "Muted apps"; hint: Config.s.mutedApps.length ? "No popups, they still land with the other notifications. Critical ones still pop up." : "None yet. Mute an app with the clock button on one of its notifications." }
        Repeater {
            model: Config.s.mutedApps
            Setting {
                id: app
                required property var modelData
                title: modelData
                Button { text: "Unmute"; size: 13; onClicked: Notifs.unmute(app.modelData) }
            }
        }
    }
    Section {
        title: "Focus"
        width: parent.width
        SettingSlider { title: "Focus time"; hint: "Focus mode mutes notifications and counts down in the bar."; key: "focusMinutes"; from: 5; to: 120; step: 5; unit: " min" }
        SettingSlider { title: "Break"; hint: "Between two rounds, with notifications."; key: "breakMinutes"; from: 0; to: 30; format: v => v ? v + " min" : "None" }
        SettingSlider { title: "Rounds"; key: "focusRounds"; from: 1; to: 8 }
        Setting { title: "Focused"; hint: `Today ${Focus.text(Focus.today)}, this week ${Focus.text(Focus.week)}.` }
        Setting { title: Focus.running ? (Focus.onBreak ? "Break, " : "") + Focus.clock + " left" : "Focus mode"; Button { text: Focus.running ? "Stop" : "Start"; checked: !Focus.running; size: 13; onClicked: Focus.toggle() } }
    }
    Section {
        title: "Games"
        width: parent.width
        SettingSwitch { title: "Game mode"; hint: Game.running ? "On right now." : "While a game is open: no popups, blur, shadows or animations."; key: "gameMode" }
        SettingSwitch { title: "What you missed"; hint: "One notification after a game or focus time, if something came in."; key: "missedSummary" }
    }
}
