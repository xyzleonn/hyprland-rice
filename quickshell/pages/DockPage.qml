import Quickshell
import QtQuick
import qs

Scroll {
    id: page
    readonly property bool on: Dock.shown
    Card {
        width: parent.width
        Setting {
            title: Theme.pixel ? "Show the hotbar" : Theme.xp ? "Show the taskbar" : "Show the dock"
            hint: (Theme.pixel ? "The dock of this theme, with the apps below." : Theme.xp ? "The dock of this theme. Without it, clock and window title are in the bar." : "Apps at the edge of the screen. Right click on one for more.")
                + (Dock.theme ? " Every theme remembers its own choice." : "")
            Switch { checked: Dock.on; onToggled: v => Dock.turn(v) }
        }
        Setting { visible: page.on; title: "Position"; Segments { options: [{ text: "Left", value: "left" }, { text: "Bottom", value: "bottom" }, { text: "Right", value: "right" }]; value: Dock.side; onPicked: v => Config.set("dockSide", v) } }
        Setting { visible: page.on; title: "Hide"; hint: "Comes back when the mouse touches the edge of the screen."; Segments { options: [{ text: "Never", value: "never" }, { text: "With windows", value: "windows" }, { text: "Always", value: "always" }]; value: Config.s.dockHide; onPicked: v => Config.set("dockHide", v) } }
        Setting { visible: page.on && Quickshell.screens.length > 1; title: "Monitors"; Segments { options: [{ text: "All", value: "all" }, { text: "Only the main one", value: "main" }]; value: Config.s.dockScreens; onPicked: v => Config.set("dockScreens", v) } }
    }
    Card {
        width: parent.width
        visible: page.on
        Label { text: "Look"; font.bold: true }
        Setting {
            title: "Shape"; stacked: true
            Segments { width: parent.width; options: [{ text: "Floating", value: "floating" }, { text: "Attached to the edge", value: "attached" }, { text: "Full width", value: "full" }]; value: Config.s.dockShape; onPicked: v => Config.set("dockShape", v) }
        }
        Setting {
            title: "Background"; stacked: true
            Segments { width: parent.width; options: [{ text: "Glass", value: "glass" }, { text: "Solid", value: "solid" }, { text: "Accent color", value: "tint" }, { text: "None", value: "none" }]; value: Config.s.dockFill; onPicked: v => Config.set("dockFill", v) }
        }
        SettingSlider { title: "Icon size"; hint: "Gets smaller by itself when there is no room."; key: "dockSize"; from: 24; to: 80; step: 2; unit: " px" }
        SettingSlider { title: "Grow under the mouse"; key: "dockZoom"; from: 100; to: 200; step: 10; format: v => v > 100 ? v + " %" : "Off" }
        SettingSlider { title: "Room between the icons"; key: "dockSpacing"; from: 0; to: 24; unit: " px" }
        SettingSlider { visible: Config.s.dockShape !== "full"; title: "Round corners"; key: "dockRound"; from: -1; to: 40; format: v => v < 0 ? "Windows" : v + " px" }
        SettingSlider { title: "Border"; key: "dockBorder"; from: 0; to: 4; format: v => v ? v + " px" : "Off" }
        SettingSlider { visible: Config.s.dockShape === "floating"; title: "Room to the edge"; key: "dockEdge"; from: 0; to: 32; unit: " px" }
        Setting { title: "Icons"; Segments { options: [{ text: "Colorful", value: "color" }, { text: "Theme color", value: "theme" }]; value: Config.s.dockIcons; onPicked: v => Config.set("dockIcons", v) } }
        Setting { title: "Open apps have"; Segments { options: [{ text: "Dots", value: "dots" }, { text: "A line", value: "line" }, { text: "A box", value: "box" }, { text: "Nothing", value: "none" }]; value: Config.s.dockMarks; onPicked: v => Config.set("dockMarks", v) } }
    }
    Card {
        width: parent.width
        visible: page.on
        Label { text: "What it shows"; font.bold: true }
        SettingSwitch { title: "Launcher button"; key: "dockLauncher" }
        SettingSwitch { title: "Other open apps"; hint: "Behind a line, as long as they are open."; key: "dockOpen" }
        SettingSwitch { title: "Names under the mouse"; key: "dockNames" }
    }
    Card {
        width: parent.width
        Label { text: "Apps"; font.bold: true }
        Label { width: parent.width; wrapMode: Text.Wrap; size: 12; color: Theme.muted; text: "Super + Alt + 1 to 8 opens the first eight, with or without a dock." }
        DockList { width: parent.width }
    }
}
