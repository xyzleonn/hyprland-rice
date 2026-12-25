pragma Singleton
import Quickshell
import Quickshell.Hyprland
import QtQuick

// What to share when an app wants the screen. scripts/share-picker asks and waits at a pipe.
Singleton {
    id: root
    property string pipe: ""
    property bool remember: false
    property var windows: [] // { id, app, title, toplevel }
    property var screens: []

    function ask(where, windowList, outputList, allow) {
        answer("");
        // id[HC>]class[HT>]title[HE>]address[HA>], one after the other
        windows = windowList.split("[HA>]").map(w => w.match(/^(\d+)\[HC>\]([^]*?)\[HT>\]([^]*)\[HE>\](\d+)$/)).filter(m => m).map(m => ({
            id: m[1], app: m[2], title: m[3] || m[2],
            toplevel: Hyprland.toplevels.values.find(t => parseInt(t.address, 16) === Number(m[4]))?.wayland ?? null
        }));
        // length:name:x:y:width:height;
        const names = outputList.split(";").map(o => o.split(":")[1]);
        screens = Quickshell.screens.filter(s => names.includes(s.name));
        remember = allow;
        pipe = where;
        UI.open("share");
    }
    // "screen:DP-1", "window:ID", "area" or "" for nothing
    function answer(what) {
        if (!pipe) return;
        UI.run(["timeout", "3", "sh", "-c", 'printf "%s\\n" "$1" > "$2"', "sh", what && (remember ? "r/" : "/") + what, pipe]);
        pipe = "";
        if (UI.panel === "share") UI.close();
    }
    Connections { target: UI; function onPanelChanged() { if (UI.panel !== "share") root.answer(""); } }
}
