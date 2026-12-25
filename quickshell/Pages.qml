pragma Singleton
import Quickshell
import QtQuick

// The pages of the settings window. The launcher finds them too.
Singleton {
    // "keys" is what the reset button puts back, "words" helps the search
    readonly property var all: [
        { name: "Wallpaper", icon: "󰸉", file: "Wallpaper", words: "picture background monitor random favorite star automatic change day night slideshow", keys: ["wallAuto", "wallFavoritesOnly"] },
        { name: "Appearance", icon: "󰏘", file: "Appearance", words: "colors theme accent dark light transparency blur round corners gaps border animations speed font cursor shadow dim inactive gradient slide fade",
          keys: ["theme", "themeWallpaper", "colorStyle", "dark", "accent", "opacity", "blur", "rounding", "gaps", "border", "borderStyle", "windowShadow", "dimInactive", "animations", "animSpeed", "windowAnim", "spaceAnim", "font", "cursorTheme", "cursorSize"] },
        { name: "Avatar", icon: "󰀄", file: "AvatarPage", words: "profile picture face photo user lock login" },
        { name: "Displays", icon: "󰍹", file: "Displays", words: "monitor resolution scale rotation refresh rate vrr gsync freesync" },
        { name: "Bar", icon: "󰘔", file: "BarPage", words: "pet cat rabbit dino runner runcat cpu clock seconds date weather position top bottom height parts order tray workspaces status icons format symbols dots numbers pills pacman ghosts hearts plus lanterns shape pills islands groups floating full width continuous background glass solid border length spacing dividers curves hide autohide looks logo button size",
          keys: ["barShape", "barFill", "barRound", "barBorder", "barMargin", "barSpacing", "barLength", "barScale", "barDividers", "barCurves", "barHide", "barScreens", "barLogo", "barBottom", "barHeight", "workspaceStyle", "workspaceAlways", "workspacePlus", "workspaceOwn", "barDate", "barWeather", "clock24", "clockSeconds", "clockFormat", "barLeft", "barCenter", "barRight", "barStatus", "petKind", "petColor", "petSource", "petSpeed", "petPercent", "petSleep", "petWarn"] },
        { name: "Dock", icon: "󱂩", file: "DockPage", words: "hotbar apps pin pinned icons zoom magnify grow hide autohide left right bottom position size slots taskbar launcher shape",
          keys: ["dockShow", "dockThemes", "dockSide", "dockHide", "dockScreens", "dockShape", "dockFill", "dockSize", "dockZoom", "dockSpacing", "dockRound", "dockBorder", "dockMargin", "dockIcons", "dockMarks", "dockLauncher", "dockOpen", "dockNames", "dockApps"] },
        { name: "Shortcuts", icon: "󰌌", file: "ShortcutsPage", words: "keys keybinds keyboard hotkeys own command", keys: ["binds", "customBinds"] },
        { name: "Apps & autostart", icon: "󰀻", file: "AppsPage", words: "default terminal browser files start login hidden workspace monitor drop-down dropdown scratchpad session restore reopen", keys: ["terminal", "browser", "files", "autostart", "dropdowns", "restoreSession"] },
        { name: "Launcher", icon: "󰍉", file: "LauncherPage", words: "search files apps web calculator keywords snippets quicklinks raycast spotlight claude ai ask",
          keys: ["launchHide", "launchHidden", "launchFolders", "launchWeb", "launchKeys", "askModel"] },
        { name: "Work modes", icon: "󰕰", file: "ModesPage", words: "layout session coding gaming apps workspaces open all", keys: ["modes"] },
        { name: "Window rules", icon: "󰖲", file: "WindowRules", words: "floating workspace transparency class app", keys: ["windowRules"] },
        { name: "Network", icon: "󰈀", file: "NetworkPage", words: "wifi wi-fi lan cable vpn wireguard connection autostart login" },
        { name: "Sound", icon: "󰕾", file: "Sound", words: "volume output microphone apps equalizer bass treble presets player music lyrics songtext" },
        { name: "Bluetooth", icon: "󰂯", file: "BluetoothPage", words: "headphones devices pair" },
        { name: "Notifications & focus", icon: "󰂚", file: "Notifications", words: "do not disturb popup timer game mode gaming mute muted apps snooze remind later pomodoro break rounds statistics corner position", keys: ["toastSeconds", "toastPlace", "mutedApps", "focusMinutes", "breakMinutes", "focusRounds", "gameMode", "missedSummary"] },
        { name: "Night light", icon: "󰖔", file: "NightLight", words: "warm temperature schedule sun sunset sunrise dark light automatic", keys: ["night", "darkAuto", "nightTemp", "nightFrom", "nightTo"] },
        { name: "Weather", icon: "󰖕", file: "WeatherPage", words: "city temperature celsius fahrenheit rain warning", keys: ["warnRain"] },
        { name: "Calendar", icon: "󰃭", file: "CalendarPage", words: "events appointments google outlook icloud ical ics link online reminder public holidays germany", keys: ["remindBefore", "holidays"] },
        { name: "Fastfetch", icon: "󰆍", file: "Fastfetch", words: "terminal greeting system info" },
        { name: "Keyboard & mouse", icon: "󰍽", file: "Input", words: "layout umlauts repeat speed acceleration sensitivity",
          keys: ["layout", "variant", "repeatDelay", "repeatRate", "sensitivity", "flatMouse"] },
        { name: "Lock & screen off", icon: "󰌾", file: "LockPage", words: "lock screen password blur font clock avatar profile picture idle sleep suspend standby awake caffeine",
          keys: ["lockAfter", "screenOffAfter", "suspendAfter", "lockBlur", "lockFont", "lockClockSize", "lockAvatar", "lockWallpaper"] },
        { name: "Profiles", icon: "󰆓", file: "Profiles", words: "save export import backup setup work gaming" },
        { name: "Recording & clips", icon: "󰑊", file: "RecordPage", words: "video replay highlight game microphone voice sound screenshot preview", keys: ["recordAudio", "recordVoice", "replay", "replaySeconds", "shotPreview"] },
        { name: "Clean up", icon: "󰃢", file: "CleanupPage", words: "disk space cache trash orphans packages thumbnails recordings free delete" },
        { name: "System", icon: "󰣇", file: "System", words: "update restart shell config files rice github undo warning disk full temperature heat hot arch news",
          keys: ["warnDisk", "warnDiskAt", "warnHeat", "warnCpuAt", "warnGpuAt"] }
    ]
}
