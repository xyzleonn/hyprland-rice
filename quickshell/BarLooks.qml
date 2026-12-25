pragma Singleton
import Quickshell
import QtQuick

// Ready-made looks of the bar for the settings. A look puts all of these keys back first, then its own on top.
// What the bar shows, its height, size and place stay as they are, and so does the dock.
Singleton {
    id: root
    readonly property var keys: ["barShape", "barFill", "barRound", "barBorder", "barEdge", "barSpacing", "barLength", "barDividers", "barCurves", "barHide"]
    readonly property var all: [
        { name: "Islands", set: {} },
        { name: "Groups", set: { barShape: "groups", barRound: 20 } },
        { name: "Floating", set: { barShape: "floating" } },
        { name: "Full width", set: { barShape: "full", barDividers: true } },
        { name: "Embrace", set: { barShape: "full", barFill: "solid", barCurves: true } },
        { name: "Bare", set: { barFill: "none", barEdge: 2, barSpacing: 2 } },
        { name: "Outlined", set: { barShape: "groups", barFill: "none", barBorder: 2 } },
        { name: "Compact", set: { barShape: "floating", barFill: "tint", barLength: 60, barRound: 20 } },
        { name: "Solid", set: { barShape: "full", barFill: "solid" } },
        { name: "Tinted", set: { barShape: "full", barFill: "tint" } },
        { name: "Framed", set: { barBorder: 2 } },
        { name: "Out of the way", set: { barShape: "floating", barLength: 70, barHide: "windows" } }
    ]
    function values(look) {
        const v = {};
        for (const k of keys) v[k] = look.set[k] ?? Config.defaults[k];
        return v;
    }
    function chosen(look) { const v = values(look); return keys.every(k => Config.s[k] === v[k]); }
    function use(look) { Config.setAll(values(look)); }
}
