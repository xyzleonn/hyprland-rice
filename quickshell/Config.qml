pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// All settings live in ~/.config/rice/settings.json. The GUI writes it,
// Hyprland (settings.lua) and the scripts read it.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string configDir: home + "/.config"
    readonly property string scripts: configDir + "/hypr/scripts/"
    readonly property string stateDir: home + "/.local/state/rice"
    readonly property string wallpaperDir: home + "/Pictures/Wallpapers"
    readonly property alias s: data
    // Same values as in the adapter below, used by "Reset". Monitors, vrr, wallpapers, widgets,
    // the city, the equalizer, hubFolded and settingsFolded are not here: they are never reset or taken from a profile.
    readonly property var defaults: ({
        theme: "", themeWallpaper: false, rounding: 14, gaps: 5, border: 2, blur: true, animations: true, animSpeed: 100, opacity: 75,
        colorStyle: "scheme-vibrant", dark: true, accent: "", font: "JetBrainsMono Nerd Font", cursorTheme: "", cursorSize: 24,
        barWeather: true, barDate: true, clock24: true, clockSeconds: false, clockFormat: "",
        barShape: "pills", barFill: "glass", barRound: -1, barBorder: 0, barMargin: -1, barSpacing: 8, barLength: 100, barScale: 100, barDividers: false, barCurves: false,
        barHide: "never", barScreens: "all", barLogo: "󰣇",
        dockShow: false, dockThemes: ({}), dockSide: "bottom", dockShape: "floating", dockFill: "glass", dockRound: -1, dockBorder: 0, dockMargin: -1, dockSize: 44, dockSpacing: 6, dockZoom: 130,
        dockHide: "never", dockScreens: "all", dockMarks: "dots", dockIcons: "color", dockOpen: true, dockNames: true, dockLauncher: true,
        borderStyle: "gradient", windowShadow: "soft", dimInactive: 0, windowAnim: "pop", spaceAnim: "slidefade", toastPlace: "right",
        barBottom: false, barHeight: 34, workspaceStyle: "dots", workspaceAlways: 0, workspacePlus: false, workspaceOwn: "󰋜 󰖟 󰅩 󰉋 󰝚", barLeft: ["launcher", "workspaces", "title"], barCenter: ["clock"],
        barRight: ["media", "focus", "tray", "framegen", "usage", "status"],
        barStatus: ["network", "bluetooth", "night", "sound", "notifications"], dockApps: [],
        petKind: "cat", petColor: "theme", petSource: "cpu", petSpeed: 100, petPercent: true, petSleep: true, petWarn: true,
        night: "off", darkAuto: false, nightTemp: 4000, nightFrom: "20:30", nightTo: "07:00",
        remindBefore: 10, holidays: "", toastSeconds: 6, mutedApps: [], missedSummary: true, focusMinutes: 25, breakMinutes: 5, focusRounds: 4, gameMode: true, celsius: true,
        warnDisk: true, warnDiskAt: 90, warnHeat: true, warnCpuAt: 90, warnGpuAt: 87, warnRain: true,
        layout: "us", variant: "", repeatDelay: 250, repeatRate: 40, sensitivity: 0, flatMouse: true,
        lockAfter: 10, screenOffAfter: 11, suspendAfter: 0, lockBlur: 2, lockFont: "Inter", lockClockSize: 120, lockAvatar: true, lockWallpaper: "", lockWeather: true, lockMusic: true,
        terminal: "foot", browser: "firefox", files: "luciole", autostart: [], wallAuto: "off", wallFavorites: [], wallFavoritesOnly: false, wallDay: "", wallNight: "",
        launchHide: [], launchHidden: false, launchFolders: [], launchWeb: "https://duckduckgo.com/?q={query}",
        launchKeys: firstKeys, launchPins: [], modes: [], dropdowns: [], recordAudio: true, recordVoice: false, replay: "games", replaySeconds: 30, restoreSession: true, askModel: "sonnet",
        shotPreview: true, updatesCheck: true, riceCheck: true, lyrics: false,
        binds: {}, customBinds: [], windowRules: []
    })
    // keywords of the launcher, {query} is what follows the keyword
    readonly property var firstKeys: [
        { key: "g", name: "Google", text: "https://www.google.com/search?q={query}" },
        { key: "yt", name: "YouTube", text: "https://www.youtube.com/results?search_query={query}" },
        { key: "gh", name: "GitHub", text: "https://github.com/search?q={query}" },
        { key: "aw", name: "Arch Wiki", text: "https://wiki.archlinux.org/index.php?search={query}" },
        { key: "w", name: "Wikipedia", text: "https://en.wikipedia.org/w/index.php?search={query}" }
    ]
    readonly property bool ready: file.loaded || file.missing

    // these change Hyprland itself
    readonly property var hyprKeys: ["theme", "rounding", "gaps", "border", "blur", "animations", "monitors", "primary", "vrr",
        "layout", "variant", "repeatDelay", "repeatRate", "sensitivity", "flatMouse",
        "terminal", "browser", "files", "animSpeed", "font", "borderStyle", "windowShadow", "dimInactive", "windowAnim", "spaceAnim", "binds", "customBinds", "windowRules", "dropdowns"]
    // these are the default for links and folders in the whole system
    readonly property var mimeKeys: ["browser", "files"]

    function set(key, value) {
        data[key] = value;
        if (hyprKeys.includes(key)) file.reloadHyprland = true;
        saveTimer.restart();
        if (mimeKeys.includes(key)) scripts_.add("default-apps");
    }

    // Puts several settings in place at once and starts whatever has to follow.
    function setAll(values) {
        const changed = Object.keys(values).filter(k => JSON.stringify(data[k]) !== JSON.stringify(values[k]));
        for (const k of changed) {
            data[k] = values[k];
            if (hyprKeys.includes(k)) file.reloadHyprland = true;
        }
        if (!changed.length) return;
        flush();
        after(changed);
    }
    function reset(keys) {
        const v = {};
        for (const k of keys) v[k] = defaults[k];
        setAll(v);
    }
    // Scripts read settings.json, so give the write a moment.
    function after(keys) {
        const has = list => keys.some(k => list.includes(k));
        const recolors = has(["theme", "colorStyle", "dark", "opacity", "accent", "wallpapers", "themeWallpaper", "primary"]);
        if (recolors) Wall.recolor();
        if (has(["lockAfter", "screenOffAfter", "suspendAfter"])) scripts_.add("apply-idle");
        if (!recolors && has(["lockBlur", "lockClockSize", "lockAvatar", "lockWallpaper", "clock24", "lockFont"])) scripts_.add("apply-lock");
        if (has(["lockBlur", "lockClockSize", "lockAvatar", "clock24", "lockFont"])) scripts_.add("sync-login");
        if (has(["cursorTheme", "cursorSize"])) scripts_.add("apply-cursor");
        if (has(mimeKeys)) scripts_.add("default-apps");
    }
    Timer {
        id: scripts_
        property var names: []
        interval: 500
        function add(n) { if (!names.includes(n)) names = [...names, n]; restart(); }
        onTriggered: { for (const n of names) Quickshell.execDetached([root.scripts + n]); names = []; }
    }

    function flush() {
        saveTimer.stop();
        file.writeAdapter();
    }

    Timer { id: saveTimer; interval: 200; onTriggered: file.writeAdapter() }

    FileView {
        id: file
        property bool missing: false
        property bool reloadHyprland: false
        path: root.configDir + "/rice/settings.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: if (!saveTimer.running) reload()
        onLoadFailed: missing = true
        // these are no longer part of the rice
        onLoaded: if (/^(thunar|foot( -a yazi)? yazi)$/.test(data.files)) Qt.callLater(() => root.set("files", "luciole"))
        onSaved: if (reloadHyprland) {
            reloadHyprland = false;
            Quickshell.execDetached(["hyprctl", "reload"]);
            Quickshell.execDetached([root.scripts + "sync-login"]);
        }

        JsonAdapter {
            id: data
            // look. theme: a name from rice/themes, "" for none
            property string theme: ""
            // the picture of the theme lies over the own wallpapers, which stay as they are
            property bool themeWallpaper: false
            property int rounding: 14
            property int gaps: 5
            property int border: 2
            property bool blur: true
            property bool animations: true
            property int opacity: 75
            property int animSpeed: 100
            // windows, see hyprland.lua
            property string borderStyle: "gradient" // plain, quiet
            property string windowShadow: "soft" // off, strong
            property int dimInactive: 0 // percent
            property string windowAnim: "pop" // slide, fade
            property string spaceAnim: "slidefade" // slide, slidevert, fade
            property string accent: ""
            property string font: "JetBrainsMono Nerd Font"
            property string cursorTheme: ""
            property int cursorSize: 24
            property string colorStyle: "scheme-vibrant"
            property bool dark: true
            // displays, left to right: { name, mode, scale, rotation }
            property var monitors: []
            property string primary: ""
            property bool vrr: false
            property var wallpapers: ({})
            // changes by itself: off, 30, 60 or 1440 minutes, or sun with one picture for the day and one for the night
            property string wallAuto: "off"
            property var wallFavorites: []
            property bool wallFavoritesOnly: false
            property string wallDay: ""
            property string wallNight: ""
            // on the desktop, see Widgets.qml
            property var widgets: []
            // bar
            property bool clock24: true
            property bool barWeather: true
            property bool barDate: true
            property string clockFormat: ""
            property bool barBottom: false
            property int barHeight: 34
            // barShape: pills, groups, floating or full. barFill: glass, solid, tint or none. See BarPlate.qml.
            property string barShape: "pills"
            property string barFill: "glass"
            property int barRound: -1 // -1: like windows
            property int barBorder: 0
            property int barMargin: -1 // room to the edge of the screen, -1: like windows
            property int barSpacing: 8
            property int barLength: 100 // percent of the screen
            property int barScale: 100 // text and icons, percent
            property bool barDividers: false
            property bool barCurves: false // full: round corners below it
            // never, windows (while tiled windows are there) or always
            property string barHide: "never"
            property string barScreens: "all" // or main
            property string barLogo: "󰣇"
            // see Dock.qml. dockThemes: on or off for each theme, { theme: true }, dockShow is for no theme
            property bool dockShow: false
            property var dockThemes: ({})
            property string dockSide: "bottom" // left, right
            property string dockShape: "floating" // attached, full
            property string dockFill: "glass"
            property int dockRound: -1
            property int dockBorder: 0
            property int dockMargin: -1
            property int dockSize: 44
            property int dockSpacing: 6
            property int dockZoom: 130 // percent, under the mouse
            property string dockHide: "never"
            property string dockScreens: "all"
            property string dockMarks: "dots" // line, box, none
            property string dockIcons: "color" // or theme
            property bool dockOpen: true // open apps that are not pinned
            property bool dockNames: true
            property bool dockLauncher: true
            // see WorkspaceStyles.qml. workspaceAlways: how many show even without windows
            property string workspaceStyle: "dots"
            property int workspaceAlways: 0
            property bool workspacePlus: false
            property string workspaceOwn: "󰋜 󰖟 󰅩 󰉋 󰝚"
            property var barLeft: ["launcher", "workspaces", "title"]
            property var barCenter: ["clock"]
            property var barRight: ["media", "focus", "tray", "framegen", "usage", "status"]
            property var barStatus: ["network", "bluetooth", "night", "sound", "notifications"]
            property var dockApps: [] // ids of desktop files, empty: see Dock.qml
            property bool clockSeconds: false
            // closed sections of the dashboard: sound, usage, notifications
            property var hubFolded: []
            // closed sections of the settings: "page/title", see Section.qml
            property var settingsFolded: []
            // the pet, see Pets.qml. petSource: cpu, gpu, mem
            property string petKind: "cat"
            property string petColor: "theme"
            property string petSource: "cpu"
            property int petSpeed: 100
            property bool petPercent: true
            property bool petSleep: true
            property bool petWarn: true
            property bool bluetooth: true
            // night light: off, on, schedule, sun
            property string night: "off"
            property int nightTemp: 4000
            // dark mode from sunset to sunrise
            property bool darkAuto: false
            property string nightFrom: "20:30"
            property string nightTo: "07:00"
            // notifications and focus
            property int toastSeconds: 6
            property string toastPlace: "right" // left, middle, or below: right-bottom, left-bottom, middle-bottom
            // app names that make no popups
            property var mutedApps: []
            // minutes before an event, 0 = never
            property int remindBefore: 10
            // public holidays in the calendar: "de", "" for none
            property string holidays: ""
            // tells what came in during a game or focus time
            property bool missedSummary: true
            property int focusMinutes: 25
            property int breakMinutes: 5
            property int focusRounds: 4
            property bool gameMode: true
            // equalizer, see Equalizer.qml: { output: { on, gains } } and own presets { name: gains }
            property var equalizer: ({})
            property var eqPresets: ({})
            // weather
            property string placeName: ""
            property real placeLat: 0
            property real placeLon: 0
            property bool celsius: true
            // see Warnings.qml, disk in percent, the others in °C
            property bool warnDisk: true
            property int warnDiskAt: 90
            property bool warnHeat: true
            property int warnCpuAt: 90
            property int warnGpuAt: 87
            property bool warnRain: true
            // input
            property string layout: "us"
            property string variant: ""
            property int repeatDelay: 250
            property int repeatRate: 40
            property real sensitivity: 0
            property bool flatMouse: true
            // lock, minutes, 0 = never
            property int lockAfter: 10
            property int screenOffAfter: 11
            property int suspendAfter: 0
            property int lockBlur: 2
            property int lockClockSize: 120
            property string lockFont: "Inter"
            property bool lockAvatar: true
            property string lockWallpaper: ""
            property bool lockWeather: true
            property bool lockMusic: true
            // apps and keys, see hyprland.lua
            property string terminal: "foot"
            property string browser: "firefox"
            property string files: "luciole"
            property var autostart: [] // { name, cmd, class, on, workspace, place, hidden }, see scripts/modes
            property var dropdowns: [] // { name, cmd, class, keys }, see dropdowns.lua
            // launcher: hidden sections, hidden files, more folders to search, web search and keywords { key, name, text }
            property var launchHide: []
            property bool launchHidden: false
            property var launchFolders: []
            property string launchWeb: "https://duckduckgo.com/?q={query}"
            property var launchKeys: root.firstKeys
            property var launchPins: [] // { key, file }, file only for files
            property var modes: [] // { name, apps: [{ id, class, workspace }] }
            property bool recordAudio: true
            property bool recordVoice: false // the microphone too
            // keeps the last seconds in memory: off, games or always, see Replay.qml
            property string replay: "games"
            property int replaySeconds: 30
            property bool restoreSession: true // opens the apps of the last session after login, see Session.qml
            property string askModel: "sonnet" // for Ask.qml: haiku, sonnet or opus
            property bool shotPreview: true
            property bool updatesCheck: true
            property bool riceCheck: true
            // in the player panel, sends title and artist to lrclib.net
            property bool lyrics: false
            property var binds: ({})
            property var customBinds: []
            property var windowRules: []
            // fastfetch, see FetchConfig.qml
            property var fetch: ({})
        }
    }
}
