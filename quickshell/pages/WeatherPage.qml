import QtQuick
import qs

Scroll {
    Card {
        width: parent.width
        Setting {
            title: "City"; hint: Weather.configured ? "Showing the weather for " + Config.s.placeName + "." : "Not set yet."
            Field { id: city; width: 280; icon: "󰍉"; placeholder: "Search a city"; onEdited: wait.restart(); onAccepted: Weather.search(text); Timer { id: wait; interval: 450; onTriggered: Weather.search(city.text) } }
        }
        Repeater {
            model: Weather.places
            Button {
                required property var modelData
                width: parent.width
                text: [modelData.name, modelData.admin1, modelData.country].filter(x => x).join(", ")
                size: 13
                onClicked: { Weather.pick(modelData); city.text = ""; }
            }
        }
        Setting { title: "Temperature"; Segments { options: [{ text: "°C", value: true }, { text: "°F", value: false }]; value: Config.s.celsius; onPicked: v => { Config.set("celsius", v); Weather.load(true); } } }
        SettingSwitch { title: "Warn before rain"; hint: Weather.configured ? "A notification when rain, snow or a storm is likely within two hours." : "Needs a city."; key: "warnRain" }
        Setting { visible: Weather.configured; title: "Remove city"; Button { text: "Remove"; danger: true; size: 13; onClicked: { Config.set("placeName", ""); Weather.data = null; } } }
    }
    Label { width: parent.width; wrapMode: Text.Wrap; size: 13; color: Theme.muted; text: "The forecast comes from open-meteo.com. It gets the coordinates of the city, nothing else." }
}
