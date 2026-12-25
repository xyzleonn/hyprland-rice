import Quickshell
import QtQuick
import qs

Scroll {
    id: page
    readonly property var hides: [{ text: "Never", value: "never" }, { text: "With windows", value: "windows" }, { text: "Always", value: "always" }]
    Card {
        width: parent.width
        Label { text: "Looks"; font.bold: true }
        Flow {
            width: parent.width
            spacing: 8
            Repeater {
                model: BarLooks.all
                Rectangle {
                    id: look
                    required property var modelData
                    readonly property bool chosen: BarLooks.chosen(modelData)
                    width: Math.floor((parent.width - 24) / 4); height: 106
                    radius: Theme.radiusSmall
                    color: lookArea.containsMouse ? Theme.raised : Theme.card
                    border { width: chosen ? 2 : 0; color: Theme.primary }
                    BarLookPreview { x: 8; y: 8; width: parent.width - 16; height: 66; v: BarLooks.values(look.modelData) }
                    Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 7 } text: look.modelData.name; size: 12; color: look.chosen ? Theme.primary : Theme.muted }
                    MouseArea { id: lookArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: BarLooks.use(look.modelData) }
                }
            }
        }
    }
    Card {
        width: parent.width
        Setting { title: "Position"; themed: Theme.sets("barBottom"); Segments { options: [{ text: "Top", value: false }, { text: "Bottom", value: true }]; value: Theme.barBottom; onPicked: v => Config.set("barBottom", v) } }
        SettingSlider { title: "Height"; key: "barHeight"; from: 24; to: 60; unit: " px" }
        SettingSlider { title: "Text and icons"; key: "barScale"; from: 80; to: 150; step: 5; unit: " %" }
        Setting { title: "Hide"; hint: "Comes back when the mouse touches the edge of the screen."; Segments { options: page.hides; value: Config.s.barHide; onPicked: v => Config.set("barHide", v) } }
        Setting { visible: Quickshell.screens.length > 1; title: "Monitors"; Segments { options: [{ text: "All", value: "all" }, { text: "Only the main one", value: "main" }]; value: Config.s.barScreens; onPicked: v => Config.set("barScreens", v) } }
    }
    Card {
        width: parent.width
        Label { text: "Shape"; font.bold: true }
        Setting {
            title: "Boxes"; stacked: true
            hint: ({ pills: "Every part has its own.", groups: "One each for left, middle and right.", floating: "One for everything, with room around it.", full: "One from edge to edge." })[Config.s.barShape] ?? ""
            Segments { width: parent.width; options: [{ text: "Pills", value: "pills" }, { text: "Groups", value: "groups" }, { text: "Floating", value: "floating" }, { text: "Full width", value: "full" }]; value: Config.s.barShape; onPicked: v => Config.set("barShape", v) }
        }
        Setting {
            title: "Background"; stacked: true; hint: ({ glass: "How clear it is comes from Appearance, Transparency.", none: "Looks best on a calm wallpaper." })[Config.s.barFill] ?? ""
            Segments { width: parent.width; options: [{ text: "Glass", value: "glass" }, { text: "Solid", value: "solid" }, { text: "Accent color", value: "tint" }, { text: "None", value: "none" }]; value: Config.s.barFill; onPicked: v => Config.set("barFill", v) }
        }
        SettingSlider { visible: Config.s.barShape !== "full"; title: "Round corners"; key: "barRound"; from: -1; to: 30; format: v => v < 0 ? "Windows" : v + " px"; enabled: !Theme.pixel }
        SettingSlider { title: "Border"; key: "barBorder"; from: 0; to: 4; format: v => v ? v + " px" : "Off"; enabled: !Theme.pixel }
        SettingSlider { visible: Config.s.barShape !== "full"; title: "Room to the edge"; key: "barEdge"; from: 0; to: 24; unit: " px" }
        SettingSlider { visible: Config.s.barShape !== "full"; title: "Length"; hint: "Never shorter than what is in it."; key: "barLength"; from: 30; to: 100; step: 5; unit: " %" }
        SettingSlider { title: "Room between the parts"; key: "barSpacing"; from: 0; to: 24; unit: " px" }
        SettingSwitch { visible: Config.s.barShape !== "pills"; title: "Lines between the parts"; key: "barDividers" }
        SettingSwitch { visible: Config.s.barShape === "full"; title: "Round corners below"; hint: "The bar curves around the desktop."; key: "barCurves"; enabled: !Theme.pixel && Config.s.barFill !== "none" }
        Setting {
            title: "Dashboard button"; stacked: true; hint: "Or any Nerd Font icon, letter or emoji."
            Flow {
                width: parent.width; spacing: 6
                Repeater {
                    model: ["󰣇", "\uf359", "󰣛", "󰀻", "󰍜", "󰝥", "󰋑", "󰓎", "󰄛", "󰌪", "󰑣", "󰊠", "󰖔", "󰐥"]
                    Button { required property string modelData; icon: modelData; size: 14; implicitWidth: 38; implicitHeight: 32; checked: Config.s.barLogo === modelData; onClicked: Config.set("barLogo", modelData) }
                }
                Field { width: 90; text: Config.s.barLogo; placeholder: "󰣇"; onEdited: Config.set("barLogo", [...text.trim()].slice(0, 3).join("")) }
            }
        }
    }
    Card {
        width: parent.width
        Label { text: "Workspaces"; font.bold: true }
        Label { visible: Theme.sets("workspaceStyle"); text: "Set by the theme."; size: 12; color: Theme.muted }
        Flow {
            enabled: !Theme.sets("workspaceStyle")
            opacity: enabled ? 1 : 0.45
            width: parent.width
            spacing: 8
            Repeater {
                model: WorkspaceStyles.all
                Rectangle {
                    id: style
                    required property var modelData
                    readonly property bool chosen: Theme.value("workspaceStyle") === modelData.id
                    width: Math.floor((parent.width - 24) / 4); height: 66
                    radius: Theme.radiusSmall
                    color: area.containsMouse ? Theme.raised : Theme.card
                    border { width: chosen ? 2 : 0; color: Theme.primary }
                    Row {
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 8 }
                        Repeater {
                            model: 5
                            WorkspaceMark {
                                required property int index
                                kind: style.modelData.id; n: index + 1
                                active: index === 1; used: index < 4
                                icons: kind === "apps" && index < 4 ? [Quickshell.iconPath(["utilities-terminal", "firefox", "folder", "steam"][index], "application-x-executable")] : []
                            }
                        }
                    }
                    Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 7 } text: style.modelData.name; size: 12; color: style.chosen ? Theme.primary : Theme.muted }
                    MouseArea {
                        id: area
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        // Pac-Man needs something to eat
                        onClicked: Config.setAll(style.modelData.id === "pacman" && Config.s.workspaceAlways === 0 ? { workspaceStyle: "pacman", workspaceAlways: 5 } : { workspaceStyle: style.modelData.id })
                    }
                }
            }
        }
        Setting {
            visible: Theme.value("workspaceStyle") === "own"
            title: "Own symbols"; hint: "For 1 to 10, with spaces between them. Letters, emojis or Nerd Font icons. Missing ones show their number."
            Field { width: 260; text: Config.s.workspaceOwn; onEdited: Config.set("workspaceOwn", text) }
        }
        SettingSlider { title: "Always show"; hint: "So many per monitor, even without windows. Off shows only the ones in use."; key: "workspaceAlways"; from: 0; to: 10; format: v => v ? "1 to " + v : "Off" }
        SettingSwitch { title: "Plus button"; hint: "Opens the next free workspace on that monitor."; key: "workspacePlus" }
    }
    Card {
        width: parent.width
        Label { text: "Clock"; font.bold: true }
        SettingSwitch { title: "24 hour clock"; key: "clock24"; enabled: Config.s.clockFormat === "" }
        SettingSwitch { title: "Seconds"; key: "clockSeconds" }
        SettingSwitch { title: "Date"; key: "barDate"; enabled: Config.s.clockFormat === "" }
        SettingSwitch { title: "Weather"; key: "barWeather" }
        Setting {
            title: "Own format"; hint: "Such as ddd dd.MM. HH:mm. Empty uses the switches above."
            Field { width: 230; text: Config.s.clockFormat; placeholder: "HH:mm"; onEdited: Config.set("clockFormat", text) }
        }
    }
    Card {
        width: parent.width
        Item {
            width: parent.width; height: 56
            Label { text: "Pet"; font.bold: true; height: parent.height }
            Pet { load: 0.4; size: 2; anchors { right: parent.right; verticalCenter: parent.verticalCenter } }
        }
        Setting {
            title: "Animal"; stacked: true
            Segments { width: parent.width; options: Pets.options; value: Config.s.petKind; onPicked: v => Config.set("petKind", v) }
        }
        Setting {
            title: "Color"; stacked: true
            Segments { width: parent.width; options: Object.entries(Pets.colorNames).map(([value, text]) => ({ text, value })); value: Config.s.petColor; onPicked: v => Config.set("petColor", v) }
        }
        Setting { title: "Runs with"; Segments { options: [{ text: "CPU", value: "cpu" }, { text: "GPU", value: "gpu" }, { text: "Memory", value: "mem" }]; value: Config.s.petSource; onPicked: v => Config.set("petSource", v) } }
        SettingSlider { title: "Speed"; key: "petSpeed"; from: 50; to: 200; step: 10; unit: " %" }
        SettingSwitch { title: "Percentage"; key: "petPercent" }
        SettingSwitch { title: "Nap"; hint: "Sleeps while there is almost nothing to do."; key: "petSleep" }
        SettingSwitch { title: "Warning color"; hint: "From 90 % on."; key: "petWarn" }
    }
    Card {
        width: parent.width
        Label { text: "Parts"; font.bold: true }
        OrderList {
            width: parent.width
            sections: [{ title: "Left", key: "barLeft" }, { title: "Middle", key: "barCenter" }, { title: "Right", key: "barRight" }]
            labels: ({ launcher: "Dashboard button", workspaces: "Workspaces", title: "Window title", clock: "Clock", media: "Current song", focus: "Focus timer", tray: "Tray", framegen: "Frame generation", equalizer: "Equalizer", usage: "AI usage", pet: "Pet", status: "Status icons" })
        }
    }
    Card {
        width: parent.width
        Label { text: "Status icons"; font.bold: true }
        OrderList {
            width: parent.width
            sections: [{ title: "", key: "barStatus" }]
            labels: ({ network: "No network", bluetooth: "Bluetooth", night: "Night light", sound: "Sound", notifications: "Notifications" })
        }
    }
    Label { width: parent.width; wrapMode: Text.Wrap; size: 13; color: Theme.muted; text: "On the portrait monitor the bar leaves out window title, song and tray to save room. Without a dashboard button, Super + D still opens it." }
}
