pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick

// Which panel is open, and on which screen.
Singleton {
    id: root

    property string panel: ""
    property string screen: ""
    property bool settingsOpen: false
    property string settingsPage: "Wallpaper"
    property string toolSearch: ""
    // room the panels keep to the bar
    readonly property int barRoom: Config.s.barHeight + 16
    // height of what is at the bottom: the taskbar of the kawaii XP theme or the hotbar of the pixel theme
    readonly property int taskbar: Theme.xp ? 40 : Theme.pixel ? 88 : 0
    readonly property string clockFormat: Config.s.clockFormat || (Config.s.clock24 ? "HH:mm" : "h:mm") + (Config.s.clockSeconds ? ":ss" : "") + (Config.s.clock24 ? "" : " AP")

    readonly property var primaryScreen: Quickshell.screens.find(s => s.name === Config.s.primary) ?? Quickshell.screens[0]

    function focusedScreen() {
        return Hyprland.focusedMonitor?.name ?? primaryScreen?.name ?? "";
    }
    // What was clicked, as a place on the screen: the panel opens next to it. null = its usual spot.
    property var anchor: null
    // item is in a window that starts at dx, dy
    function placeOf(item, dx, dy) {
        const p = item.mapToItem(null, 0, 0);
        return Qt.rect(p.x + (dx ?? 0), p.y + (dy ?? 0), item.width, item.height);
    }
    // below the place, or above it, or as close as the screen allows
    function beside(place, w, h, screenW, screenH) {
        const x = Math.max(12, Math.min(screenW - w - 12, place.x + place.width / 2 - w / 2));
        const below = place.y + place.height + 8, above = place.y - h - 8;
        const y = below + h + 12 <= screenH ? below : above >= 12 ? above : Math.max(12, screenH - h - 12);
        return Qt.point(Math.round(x), Math.round(y));
    }
    function open(name, onScreen, place) {
        anchor = place ?? null;
        screen = onScreen || focusedScreen();
        panel = name;
    }
    function toggle(name, onScreen, place) {
        const target = onScreen || focusedScreen();
        if (panel === name && screen === target) close();
        else open(name, target, place);
    }
    function close() { panel = ""; }
    // What the launcher starts with: "", "files", "inside" or "emoji". It takes it and clears it.
    property string launchMode: ""
    property string launchShown: ""
    function launcher(mode) {
        if (panel === "launcher" && screen === focusedScreen() && launchShown === mode) { close(); return; }
        launchMode = mode;
        open("launcher");
    }
    function settings(page) {
        close();
        if (page) settingsPage = page;
        settingsOpen = true;
    }
    // reads everything again that comes from outside: limits, contributions, weather, calendars, notes, to-dos and wallpapers
    property bool refreshing: false
    function refresh() {
        refreshing = true;
        fresh.restart();
        AiUsage.refresh(); Updates.refresh(); GitHub.refresh(true); Weather.load(true); Events.online(); Events.refresh(); Notes.refresh(); Todos.refresh(); Wall.refresh();
    }
    Timer { id: fresh; interval: 1500; onTriggered: root.refreshing = false }
    // "lock", "out", "boot" or "off"
    function power(what) {
        close();
        if (what !== "lock") Session.freeze(); // its last look takes a moment
        if (what === "lock") run(["loginctl", "lock-session"]);
        else if (what === "out") sh("sleep 0.4; hyprshutdown -t 'See you soon'");
        else if (what === "boot") sh("sleep 0.4; hyprshutdown -t Rebooting --post-cmd 'systemctl reboot'");
        else if (what === "off") sh("sleep 0.4; hyprshutdown -t 'Good night' --post-cmd 'systemctl poweroff'");
    }
    function run(command) { Quickshell.execDetached(command); }
    function sh(script) { Quickshell.execDetached(["sh", "-c", script]); }
}
