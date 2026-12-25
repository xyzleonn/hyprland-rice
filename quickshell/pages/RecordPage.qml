import QtQuick
import qs

Scroll {
    Component.onCompleted: Replay.again()
    Card {
        width: parent.width
        Label { text: "Clips"; font.bold: true }
        Setting {
            title: "Keep the last seconds"; hint: Replay.state
            Segments { options: [{ text: "Off", value: "off" }, { text: "In games", value: "games" }, { text: "Always", value: "always" }]; value: Config.s.replay; onPicked: v => Config.set("replay", v) }
        }
        SettingSlider { title: "Length"; hint: `Takes about ${Config.s.replaySeconds * 5} MB of memory.`; key: "replaySeconds"; from: 10; to: 180; step: 10; unit: " s"; enabled: Config.s.replay !== "off" }
        Setting { title: "Save a clip"; hint: "Super + Shift + G. Clips go to ~/Videos/Clips."; Button { text: "Save now"; size: 13; enabled: Replay.running; onClicked: Replay.save() } }
    }
    Card {
        width: parent.width
        Label { text: "Sound"; font.bold: true }
        SettingSwitch { title: "What the computer plays"; hint: "For recordings and clips."; key: "recordAudio" }
        SettingSwitch { title: "Your voice"; hint: "The microphone set under Sound. Needs gpu-screen-recorder."; key: "recordVoice" }
    }
    Card {
        width: parent.width
        Setting { title: "Record the screen"; hint: "Super + Shift + C starts and stops, films go to ~/Videos/Recordings."; Button { text: Recorder.active ? "Stop" : "Start"; size: 13; onClicked: Recorder.toggle() } }
        SettingSwitch { title: "Screenshot preview"; hint: "A small picture in the corner to drag, edit, copy or delete."; key: "shotPreview" }
    }
}
