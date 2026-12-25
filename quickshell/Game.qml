pragma Singleton
import Quickshell
import Quickshell.Wayland
import QtQuick

// Game mode: while a game is open, popups stay in the dashboard and
// hyprland.lua leaves out blur, shadows and animations. It looks for the file below.
Singleton {
    id: root
    readonly property var classes: ToplevelManager.toplevels.values.map(t => t.appId).filter(isGame)
    readonly property bool open: classes.length > 0
    readonly property bool wanted: Config.s.gameMode && open
    property bool running: false

    // Steam and Proton games, CS2, osu!, Minecraft, single .exe files and native Unity or Godot games (.x86_64), but no launchers
    function isGame(id) {
        return /^(steam_app_\w+|gamescope|cs2|osu!?|minecraft.*|.*\.exe|.*\.x86(_64)?)$/i.test(id ?? "") && !/launcher|battle\.net|epicgames|webhelper/i.test(id);
    }
    function apply() {
        running = wanted;
        UI.sh('f="$XDG_RUNTIME_DIR/rice-game"; ' + (running ? '[ -e "$f" ] || { : > "$f"; hyprctl reload; }' : '[ ! -e "$f" ] || { rm -f "$f"; hyprctl reload; }'));
    }
    // games often close one window before they open the next
    onWantedChanged: if (wanted) { wait.stop(); apply(); } else wait.restart()
    Timer { id: wait; interval: 3000; onTriggered: root.apply() }
    // clears up after a restart of the shell
    Component.onCompleted: wait.restart()
}
