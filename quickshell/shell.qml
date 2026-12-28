//@ pragma IconTheme Papirus-Dark
//@ pragma AppId rice-shell
// File dialogs come from the desktop portal, so they follow the GTK theme. Needs a shell restart.
//@ pragma Env QT_QPA_PLATFORMTHEME=xdgdesktopportal
import Quickshell
import Quickshell.Io
import QtQuick

ShellRoot {
    readonly property bool gaming: Game.running // loads it, so it watches from the start
    readonly property int timers: Timers.list.length // brings back the ones from before a restart

    // these work without anyone looking at them
    readonly property var watching: [Switcher, Reminders, Sun, Wall, RiceUpdate, Replay, Session, Warnings, Focus]

    Variants { model: Quickshell.screens; Background {} }
    // scripts/restart-shell sets this if the bar in shell/ is built
    Variants { model: Quickshell.env("RICE_BLOOD_BAR") === "1" ? [] : Quickshell.screens; Bar {} }
    Variants { model: Dock.shown ? Quickshell.screens : []; AppDock {} }
    Variants { model: Dock.taskbar ? Quickshell.screens : []; Taskbar {} }
    Variants { model: Theme.lantern ? Quickshell.screens : []; Lanterns {} }
    Variants { model: Dock.hotbar ? Quickshell.screens : []; Hotbar {} }
    Variants { model: Theme.pixel ? Quickshell.screens : []; Hearts {} }
    Variants { model: Quickshell.screens; Overlay {} }
    Toasts {}
    ShotPreview { id: preview }
    Osd {}
    Prompt {}
    Variants { model: Quickshell.screens; KeepDisplays {} }
    LazyLoader { active: UI.settingsOpen; Settings {} }

    // keys in hyprland.lua call these: qs ipc call ui toggle launcher
    IpcHandler {
        target: "ui"
        function toggle(panel: string): void { UI.toggle(panel); }
        function open(panel: string): void { UI.open(panel, UI.focusedScreen()); }
        function ask(): void { Ask.toggle(); }
        function clip(): void { Replay.save(); }
        function launcher(mode: string): void { UI.launcher(mode); }
        function slot(n: int): void { Dock.use(n - 1); }
        function settings(page: string): void { UI.settings(page); }
        function close(): void { UI.close(); }
        function refresh(): void { UI.refresh(); }
        function audio(): void { Audio.cycle(); }
        function record(): void { Recorder.toggle(); }
        function focus(): void { Focus.toggle(); }
        function awake(): void { Awake.toggle(); }
        function dock(): void { Dock.turn(!Dock.on); }
        function night(): void { Night.toggle(); }
        function notes(): void { Notes.toggle(); }
        function calendar(): void { Events.toggle(); }
    }
    // the media keys: the same player as in the bar
    IpcHandler {
        target: "media"
        function toggle(): void { if (Media.player?.canTogglePlaying) Media.player.togglePlaying(); }
        function next(): void { if (Media.player?.canGoNext) Media.player.next(); }
        function previous(): void { if (Media.player?.canGoPrevious) Media.player.previous(); }
    }
    // scripts/screenshot: "ok" when the preview shows it, so no notification is needed
    IpcHandler {
        target: "shot"
        function taken(path: string, saved: bool): string { return preview.take(path, saved) ? "ok" : "no"; }
        function hide(): void { preview.close(); }
    }
    IpcHandler {
        target: "share"
        function ask(pipe: string, windows: string, outputs: string, allow: bool): string { Share.ask(pipe, windows, outputs, allow); return "ok"; }
    }
    IpcHandler {
        target: "wallpaper"
        function set(path: string, screen: string): void { Wall.set(path, screen); }
        function random(): void { Wall.random(UI.focusedScreen()); }
        function recolor(): void { Wall.recolor(); }
    }
}
