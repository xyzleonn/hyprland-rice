pragma Singleton
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick

// Alt + Tab: the windows, the last used one first. hyprland.lua tells when Tab is pressed and Alt let go,
// panels/Switcher.qml shows them. A quick tap switches without showing anything.
Singleton {
    id: root
    // windows in the order they were used, as far as they had the focus since the shell started
    property var used: []
    property var windows: []
    property int index: 0
    property bool active: false

    Connections {
        target: ToplevelManager
        function onActiveToplevelChanged() {
            const t = ToplevelManager.activeToplevel;
            if (t) root.used = [t, ...root.used.filter(u => u !== t && root.all.includes(u))];
        }
    }
    readonly property var all: ToplevelManager.toplevels.values
    onAllChanged: if (active) {
        // one was closed meanwhile
        const chosen = windows[index];
        windows = windows.filter(w => all.includes(w));
        index = Math.max(0, windows.includes(chosen) ? windows.indexOf(chosen) : Math.min(index, windows.length - 1));
        if (!windows.length) cancel();
    }

    function begin() {
        const old = used.filter(u => all.includes(u));
        windows = [...old, ...all.filter(t => !old.includes(t))];
        // without a window in front the last one is the first choice
        index = ToplevelManager.activeToplevel && windows.length > 1 ? 1 : 0;
        active = windows.length > 0;
    }
    function step(by) {
        if (!active) {
            begin();
            if (by < 0) index = Math.max(0, windows.length - 1);
            if (active) wait.restart();
        } else index = (index + by + windows.length) % windows.length;
    }
    // stays open until something is chosen, for the launcher
    function show() { begin(); index = Math.min(1, windows.length - 1); if (active) UI.open("switcher"); }
    function done() {
        if (!active) return;
        go.window = windows[index] ?? null;
        cancel();
        go.restart();
    }
    function cancel() {
        active = false;
        wait.stop();
        if (UI.panel === "switcher") UI.close();
    }
    Timer { id: wait; interval: 130; onTriggered: UI.open("switcher") }
    // Hyprland gives no window the focus while a panel has the keyboard
    Timer { id: go; property var window: null; interval: 40; onTriggered: { if (root.all.includes(window)) window.activate(); window = null; } }
    // closed with Esc or a click next to it, or another panel came
    Connections { target: UI; function onPanelChanged() { if (UI.panel !== "switcher" && root.active && !wait.running) root.cancel(); } }

    GlobalShortcut { appid: "rice"; name: "switch-next"; description: "Next window"; onPressed: root.step(1) }
    GlobalShortcut { appid: "rice"; name: "switch-previous"; description: "Previous window"; onPressed: root.step(-1) }
    // a bind on letting go only sends "released"
    GlobalShortcut { appid: "rice"; name: "switch-done"; description: "Take the window"; onPressed: root.done(); onReleased: root.done() }
}
