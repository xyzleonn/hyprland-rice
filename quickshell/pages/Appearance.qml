import Quickshell.Io
import QtQuick
import qs

Scroll {
    id: root
    property var cursors: []
    property var themes: []
    Process {
        running: true
        command: [Config.scripts + "look", "themes"]
        stdout: StdioCollector { onStreamFinished: root.themes = JSON.parse(text || "[]") }
    }
    Process {
        running: true
        command: ["sh", "-c", "for d in ~/.icons ~/.local/share/icons /usr/share/icons; do for c in \"$d\"/*/cursors; do [ -d \"$c\" ] && basename \"$(dirname \"$c\")\"; done; done | sort -u"]
        stdout: StdioCollector { onStreamFinished: root.cursors = text.trim().split("\n").filter(x => x) }
    }
    Section {
        title: "Theme"
        width: parent.width
        Setting {
            title: "Theme"; stacked: true
            hint: root.themes.find(t => t.id === Config.s.theme)?.hint || "Your own look, with the settings below."
            Segments {
                width: parent.width
                options: [{ text: "Wallpaper", value: "" }, ...root.themes.map(t => ({ text: t.name, value: t.id }))]
                value: Config.s.theme
                // one with its own colors belongs to its picture
                onPicked: v => Config.setAll(root.themes.some(t => t.id === v && t.scene && t.wallpaper) ? { theme: v, themeWallpaper: true } : { theme: v })
            }
        }
        Setting {
            visible: Theme.wallpaper !== ""
            title: "Wallpaper of the theme"; hint: "Lies over your own wallpaper. Off brings yours back."
            Switch { checked: Config.s.themeWallpaper; onToggled: on => Config.setAll({ themeWallpaper: on }) }
        }
    }
    Section {
        title: "Colors"
        width: parent.width
        Setting {
            themed: Theme.sets("colorStyle") || Theme.ownColors
            title: "Colors"; hint: Config.s.accent ? "Everything takes its colors from your accent color." : "Everything takes its colors from the wallpaper on the main monitor."; stacked: true
            Segments {
                width: parent.width
                value: Config.s.colorStyle
                options: [{ text: "Vibrant", value: "scheme-vibrant" }, { text: "Calm", value: "scheme-tonal-spot" }, { text: "Playful", value: "scheme-expressive" },
                    { text: "Colorful", value: "scheme-fruit-salad" }, { text: "Rainbow", value: "scheme-rainbow" }, { text: "True to picture", value: "scheme-content" }, { text: "Gray", value: "scheme-monochrome" }]
                onPicked: v => { Config.set("colorStyle", v); Wall.recolor(); }
            }
        }
        Setting {
            themed: Theme.sets("accent") || Theme.ownColors
            title: "Accent color"; hint: "Such as #1793d1. Empty follows the wallpaper."
            Row {
                spacing: 8
                Repeater {
                    model: ["#1793d1", "#7aa2f7", "#a6e3a1", "#f9a825", "#ef5350", "#ce93d8"]
                    Rectangle {
                        required property string modelData
                        width: 26; height: 26; radius: 13; color: modelData; anchors.verticalCenter: parent.verticalCenter
                        border { width: Config.s.accent === modelData ? 3 : 0; color: Theme.text }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Config.setAll({ accent: Config.s.accent === parent.modelData ? "" : parent.modelData }) }
                    }
                }
                Field { width: 110; text: Config.s.accent; placeholder: "Wallpaper"; onEdited: if (text === "" || /^#[0-9a-fA-F]{6}$/.test(text)) Config.setAll({ accent: text.toLowerCase() }) }
            }
        }
        Setting {
            title: "Dark or light"; themed: Theme.sets("dark")
            Segments {
                options: [{ text: "Dark", icon: "󰖔", value: true }, { text: "Light", icon: "󰖙", value: false }]
                value: Theme.dark
                onPicked: v => { Config.set("dark", v); Wall.recolor(); }
            }
        }
        SettingSlider { title: "Transparency"; hint: "Terminal, bar, panels and notifications."; key: "opacity"; from: 40; to: 100; step: 5; format: v => (100 - v) + " %"; onApplied: Wall.recolor() }
        SettingSwitch { title: "Blur behind transparent windows"; key: "blur" }
    }
    Section {
        title: "Windows"
        width: parent.width
        SettingSlider { title: "Round corners"; key: "rounding"; from: 0; to: 30; unit: " px" }
        SettingSlider { title: "Gaps between windows"; key: "gaps"; from: 0; to: 20; unit: " px" }
        SettingSlider { title: "Window border"; key: "border"; from: 0; to: 6; unit: " px" }
        Setting {
            themed: Theme.titled
            title: "Border color"
            Segments { options: [{ text: "Gradient", value: "gradient" }, { text: "Plain", value: "plain" }, { text: "Quiet", value: "quiet" }]; value: Config.s.borderStyle; onPicked: v => Config.set("borderStyle", v) }
        }
        Setting { themed: Theme.pixel; title: "Shadow"; Segments { options: [{ text: "Off", value: "off" }, { text: "Soft", value: "soft" }, { text: "Strong", value: "strong" }]; value: Config.s.windowShadow; onPicked: v => Config.set("windowShadow", v) } }
        SettingSlider { title: "Dim the other windows"; hint: "All but the one in use."; key: "dimInactive"; from: 0; to: 50; step: 5; format: v => v ? v + " %" : "Off" }
    }
    Section {
        title: "Animations"
        width: parent.width
        SettingSwitch { title: "Animations"; key: "animations" }
        SettingSlider { title: "Animation speed"; key: "animSpeed"; from: 50; to: 200; step: 10; unit: " %"; enabled: Config.s.animations }
        Setting { enabled: Config.s.animations; title: "Windows open"; Segments { options: [{ text: "Pop", value: "pop" }, { text: "Slide", value: "slide" }, { text: "Fade", value: "fade" }]; value: Config.s.windowAnim; onPicked: v => Config.set("windowAnim", v) } }
        Setting { enabled: Config.s.animations; title: "Workspaces change"; Segments { options: [{ text: "Glide", value: "slidefade" }, { text: "Sideways", value: "slide" }, { text: "Up and down", value: "slidevert" }, { text: "Fade", value: "fade" }]; value: Config.s.spaceAnim; onPicked: v => Config.set("spaceAnim", v) } }
    }
    Section {
        title: "Font and cursor"
        width: parent.width
        SettingFont { title: "Font"; hint: "Bar and panels. Now: " + Config.s.font; key: "font" }
        Setting {
            title: "Cursor"; stacked: true
            Segments { width: parent.width; options: [{ text: "Default", value: "" }, ...root.cursors.map(c => ({ text: c, value: c }))]; value: Config.s.cursorTheme; onPicked: v => Config.setAll({ cursorTheme: v }) }
        }
        SettingSlider { title: "Cursor size"; key: "cursorSize"; from: 16; to: 64; step: 4; unit: " px"; onApplied: { Config.flush(); Config.after(["cursorSize"]); } }
    }
}
