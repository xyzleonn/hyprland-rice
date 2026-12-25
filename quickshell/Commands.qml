pragma Singleton
import Quickshell
import QtQuick

// What the launcher can do besides starting apps.
// { name, words, icon, run } and maybe: state (a function, shown on the right), sure (asks first), mode (stays open and searches there)
Singleton {
    id: root
    // the launcher has to be gone from the picture
    function shoot(mode) { return () => UI.sh(`sleep 0.35; exec "$HOME/.config/hypr/scripts/screenshot" ${mode}`); }
    function panel(name) { return () => UI.open(name, UI.screen); }
    function flip(on) { return on ? "On" : "Off"; }

    readonly property var all: [
        { name: "Search files", words: "find documents folders pictures", icon: "󰱼", mode: "files" },
        { name: "Search inside files", words: "text content grep find documents", icon: "󱎸", mode: "inside" },
        { name: "Emoji and symbols", words: "smiley arrow character umlaut", icon: "󰞅", mode: "emoji" },
        { name: "Clipboard history", words: "copy paste", icon: "󰅌", run: panel("clipboard") },
        { name: "New note", words: "write text", icon: "󱞁", run: () => { Notes.window = true; Notes.create(); } },

        { name: "To-do list", words: "todo tasks aufgaben liste", icon: "󰝖", hint: "todo buy milk adds one", run: panel("dashboard") },

        ...(Ask.available ? [{ name: "Ask Claude", words: "ai question chat ki frage", icon: "󰚩", hint: "ask … does it right away", run: () => { Ask.look(null); Ask.open(); } },
            ...Ask.tasks.map(t => ({ name: t.name + " the marked text", words: "claude ai selection " + t.words, icon: t.icon, run: () => Ask.start(t) }))] : []),

        { name: "Copy screen area", words: "screenshot capture", icon: "󰆏", run: shoot("copy") },
        { name: "Mark screen area", words: "screenshot edit draw annotate", icon: "󰏫", run: shoot("edit") },
        { name: "Copy text from the screen", words: "screenshot ocr recognize", icon: "󰊄", run: shoot("text") },
        { name: "Pick a color from the screen", words: "colour picker pipette eyedropper hex rgb farbe", icon: "󰈊", run: shoot("color") },

        { name: "Dark mode", words: "light theme appearance colors", icon: "󰔎", state: () => flip(Config.s.dark), run: () => Config.setAll({ dark: !Config.s.dark }) },
        { name: "Night light", words: "warm blue eyes", icon: "󰖔", state: () => flip(Night.active), run: () => Night.toggle() },
        { name: "Do not disturb", words: "dnd mute notifications quiet", icon: "󰂛", state: () => flip(Notifs.dnd), run: () => Notifs.dnd = !Notifs.dnd },
        { name: "Dock", words: "taskbar hotbar show hide apps", icon: "󱂩", state: () => flip(Dock.on), run: () => Dock.turn(!Dock.on) },
        { name: "Keep awake", words: "caffeine lock screen off suspend standby idle presentation", icon: "󰅶", state: () => flip(Awake.on), run: () => Awake.toggle() },
        { name: "Focus mode", words: "concentrate pomodoro timer work", icon: "󰔟", state: () => Focus.running ? (Focus.onBreak ? "Break " : "") + Focus.clock : "Off", run: () => Focus.toggle() },
        ...(Bt.adapter ? [{ name: "Bluetooth", words: "headphones wireless", icon: "󰂯", state: () => flip(Bt.on), run: () => Bt.setOn(!Bt.on) }] : []),
        { name: "Mute sound", words: "volume speaker quiet audio", icon: "󰝟", state: () => flip(Audio.muted), run: () => Audio.toggleMute(Audio.sink) },
        { name: "Mute microphone", words: "mic input audio", icon: "󰍭", state: () => flip(Audio.source?.audio?.muted ?? false), run: () => Audio.toggleMute(Audio.source) },
        ...(Media.player ? [
            { name: Media.player.isPlaying ? "Pause music" : "Play music", words: "media song spotify resume stop", icon: Media.player.isPlaying ? "󰏤" : "󰐊", state: () => Media.title, run: () => Media.player?.togglePlaying() },
            { name: "Next song", words: "media music skip spotify", icon: "󰒭", run: () => { if (Media.player?.canGoNext) Media.player.next(); } },
            { name: "Previous song", words: "media music back spotify", icon: "󰒮", run: () => { if (Media.player?.canGoPrevious) Media.player.previous(); } }
        ] : []),

        { name: "Dashboard", words: "hub overview", icon: "󰕮", run: panel("dashboard") },
        { name: "Calendar and weather", words: "date month events forecast", icon: "󰃭", run: panel("calendar") },
        { name: "System load", words: "resources cpu gpu memory ram task manager", icon: "󰍛", run: panel("resources") },
        { name: "AI usage", words: "claude codex limits", icon: "󰚩", run: panel("usage") },
        { name: "Focus statistics", words: "pomodoro rounds break time today week streak", icon: "󰄨", run: panel("focus") },
        { name: "Keyboard shortcuts", words: "keys help hotkeys", icon: "󰌌", run: panel("shortcuts") },
        { name: "Pick a wallpaper", words: "background picture change quick carousel", icon: "󰋩", run: panel("wallpapers") },
        { name: "Pick a look", words: "theme profile style retro kawaii", icon: "󰏘", run: panel("looks") },
        { name: "Workspace overview", words: "expose windows monitors desktops", icon: "󰕰", run: panel("overview") },
        { name: "Show hidden windows", words: "minimized background autostart", icon: "󰘓", run: () => { UI.close(); Hyprland.dispatch('hl.dsp.workspace.toggle_special("hidden")'); } },
        { name: "Random wallpaper", words: "background picture change", icon: "󰸉", run: () => Wall.random(UI.screen) },
        { name: "Force quit a window", words: "kill frozen hang crash close", icon: "󰚌", hint: "Click the window, right click cancels", run: () => UI.run(["hyprctl", "kill"]) },
        { name: "Switch window", words: "alt tab overview windows", icon: "󰕰", run: () => Switcher.show() },
        { name: "Update the system", words: "pacman upgrade packages software aur snapshot", icon: "󰚰", hint: Updates.count ? Updates.count + " waiting" : "", run: () => Updates.run() },
        { name: "Update the rice", words: "pull github dotfiles shell config newer undo", icon: "󰅢", hint: RiceUpdate.count ? RiceUpdate.count + " new" : "", run: () => UI.settings("System") },
        { name: "Clean up", words: "disk space cache trash orphans thumbnails recordings free delete", icon: "󰃢", run: () => UI.settings("Clean up") },
        { name: "Save the rice to GitHub", words: "backup push dotfiles commit", icon: "󰊢", run: () => Backup.save() },
        { name: Recorder.active ? "Stop recording" : "Record the screen", words: "video capture film monitor", icon: "󰑊", hint: Recorder.active ? Recorder.clock : "", run: () => Recorder.toggle() },
        { name: "Record a screen area", words: "video capture film region", icon: "󰩭", run: () => Recorder.start("area") },
        ...(Replay.running ? [{ name: "Save a clip", words: "replay last seconds game video highlight moment", icon: "󰕧", hint: `The last ${Config.s.replaySeconds} seconds`, run: () => Replay.save() }] : []),
        { name: "Record a GIF", words: "video capture film region animation", icon: "󰵸", hint: Recorder.converting ? "Converting…" : "", run: () => Recorder.start("gif") },
        { name: "Switch sound output", words: "headphones speakers audio device", icon: "󰓃", state: () => Audio.title(Audio.sink), run: () => Audio.cycle() },
        ...Modes.list.filter(m => m.apps.length).map(m => ({ name: m.name, words: "mode work start apps " + m.name, icon: "󰕰", hint: "Work mode", run: () => Modes.start(m) })),
        ...(Session.last.length ? [{ name: "Open the last session", words: "restore apps windows reopen again", icon: "󰦛", hint: Session.last.length + " apps", run: () => Session.open() }] : []),
        { name: "Empty trash", words: "delete bin", icon: "󰩹", sure: "Yes, delete everything in the trash", run: () => UI.run(["gio", "trash", "--empty"]) },
        { name: "Refresh everything", words: "reload update limits github weather calendar notes todo wallpapers", icon: "󰑐", run: () => UI.refresh() },
        { name: "Restart the desktop shell", words: "reload bar quickshell", icon: "󰑓", run: () => UI.run([Config.scripts + "restart-shell"]) },

        { name: "Lock", words: "screen session", icon: "󰌾", run: () => UI.power("lock") },
        { name: "Sleep", words: "suspend standby", icon: "󰒲", run: () => UI.run(["systemctl", "suspend"]) },
        { name: "Log off", words: "logout sign out session exit", icon: "󰍃", sure: "Yes, log off", run: () => UI.power("out") },
        { name: "Reboot", words: "restart computer", icon: "󰜉", sure: "Yes, reboot", run: () => UI.power("boot") },
        { name: "Power off", words: "shutdown shut down computer", icon: "󰐥", sure: "Yes, power off", run: () => UI.power("off") }
    ]
}
