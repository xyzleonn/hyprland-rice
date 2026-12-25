import QtQuick
import qs

Scroll {
    Section {
        title: "Keyboard"
        width: parent.width
        Setting {
            title: "Layout"; hint: Config.s.layout === "us" && Config.s.variant === "altgr-intl" ? "Umlauts with the right Alt key: Q = ä, P = ö, Y = ü, S = ß." : ""; stacked: true
            Segments {
                width: parent.width
                options: [{ text: "US with umlauts", value: "us/altgr-intl" }, { text: "US", value: "us/" }, { text: "German", value: "de/" }, { text: "German, no dead keys", value: "de/nodeadkeys" }]
                value: Config.s.layout + "/" + Config.s.variant
                onPicked: v => { const p = v.split("/"); Config.set("layout", p[0]); Config.set("variant", p[1]); }
            }
        }
        Setting {
            title: "Another layout"; hint: "Such as fr, gb or us/dvorak. Enter takes it."
            Field {
                text: Config.s.layout + (Config.s.variant ? "/" + Config.s.variant : "")
                onAccepted: { const p = text.trim().split("/"); if (!/^[\w,-]+$/.test(p[0])) return; Config.set("layout", p[0]); Config.set("variant", p[1] ?? ""); }
            }
        }
        SettingSlider { title: "Wait before a held key repeats"; key: "repeatDelay"; from: 150; to: 800; step: 25; unit: " ms" }
        SettingSlider { title: "Repeat speed"; key: "repeatRate"; from: 10; to: 80; step: 5; unit: " / s" }
        Setting { title: "Try it"; Field { placeholder: "Type here" } }
    }
    Section {
        title: "Mouse"
        width: parent.width
        SettingSlider { title: "Mouse speed"; key: "sensitivity"; from: -1; to: 1; step: 0.05; format: v => (v > 0 ? "+" : "") + Math.round(v * 100) }
        SettingSwitch { title: "No mouse acceleration"; hint: "The pointer moves the same distance at any speed."; key: "flatMouse" }
    }
    Section {
        title: "Shortcuts"
        width: parent.width
        Setting { title: "Keyboard shortcuts"; hint: "Also with Super + /"; Button { text: "Show all"; size: 13; onClicked: UI.open("shortcuts") } }
        Setting { title: "Change shortcuts"; hint: "And add your own."; Button { text: "Open"; size: 13; onClicked: UI.settingsPage = "Shortcuts" } }
    }
}
