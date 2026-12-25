import QtQuick
import QtQuick.Dialogs
import qs

Scroll {
    id: root
    function apply(key) { Config.flush(); Config.after([key]); }
    FileDialog { id: pick; title: "Lock screen picture"; nameFilters: ["Pictures (*.jpg *.jpeg *.png *.webp)"]; onAccepted: Config.setAll({ lockWallpaper: decodeURIComponent(selectedFile.toString().replace(/^file:\/\//, "")) }) }
    Section {
        title: "Lock and sleep"
        width: parent.width
        SettingSlider { title: "Lock after"; key: "lockAfter"; from: 0; to: 60; format: v => v ? v + " min" : "never"; onApplied: root.apply(key) }
        SettingSlider { title: "Turn monitors off after"; key: "screenOffAfter"; from: 0; to: 60; format: v => v ? v + " min" : "never"; onApplied: root.apply(key) }
        SettingSlider { title: "Sleep after"; hint: "Saves power, open programs stay. Pressing a key wakes the computer up."; key: "suspendAfter"; from: 0; to: 120; step: 5; format: v => v ? v + " min" : "never"; onApplied: root.apply(key) }
        Setting { title: "Keep awake"; hint: "None of this happens until you switch it off again. Also with Super + Shift + A."; Switch { checked: Awake.on; onToggled: on => Awake.on = on } }
        Setting { title: "Lock now"; Button { text: "Lock"; icon: "󰌾"; size: 13; onClicked: UI.run(["loginctl", "lock-session"]) } }
    }
    Section {
        title: "Look"
        width: parent.width
        SettingSlider { title: "Blur"; key: "lockBlur"; from: 0; to: 4; format: v => v ? String(v) : "off"; onApplied: root.apply(key) }
        SettingFont { title: "Font"; hint: "Lock and login screen. Now: " + Config.s.lockFont; key: "lockFont" }
        SettingSlider { title: "Clock size"; key: "lockClockSize"; from: 60; to: 180; step: 5; onApplied: root.apply(key) }
        SettingSwitch { title: "Profile picture"; hint: "Choose it under Avatar. Without one it is the Arch logo."; key: "lockAvatar"; onApplied: root.apply(key) }
        SettingSwitch { title: "Weather"; hint: Weather.configured ? "" : "Needs a place, see Weather."; key: "lockWeather" }
        SettingSwitch { title: "Music"; hint: "Shows the song and lets anyone at the computer pause or skip it."; key: "lockMusic" }
        Setting {
            title: "Picture"; hint: Config.s.lockWallpaper ? Wall.name(Config.s.lockWallpaper) : "Same as the desktop"
            Row {
                spacing: 8
                Button { visible: Config.s.lockWallpaper !== ""; text: "Same as desktop"; size: 13; onClicked: Config.setAll({ lockWallpaper: "" }) }
                Button { text: "Choose"; size: 13; onClicked: pick.open() }
            }
        }
    }
}
