import Quickshell
import QtQuick
import qs

// Quick choice of a wallpaper. The desktop shows the chosen one right away, Enter keeps it with its colors, Esc brings the old one back.
Carousel {
    id: root
    readonly property int panelWidth: 1180
    property string target: ""  // "" = every monitor
    readonly property var targets: ["", ...Quickshell.screens.map(s => s.name)]
    placeholder: "Wallpapers"
    empty: "No pictures. Put some into ~/Pictures/Wallpapers."
    help: "Arrows flip, Enter takes it, Esc brings the old one back" + (targets.length > 2 ? ", Tab changes the monitor" : "") + ", Ctrl + F marks a favorite"
    items: Wall.files.map(f => ({ key: f, title: Wall.name(f), image: Wall.url(f), starred: Wall.favorites.includes(f) }))
    start: Wall.own(UI.screen)
    Component.onCompleted: Wall.refresh()
    Component.onDestruction: Wall.peek("", "")

    onMoved: item => Wall.peek(item.key, target)
    onPicked: item => { Wall.peek("", ""); Wall.set(item.key, target); UI.close(); }
    onKey: e => {
        if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) aim(targets[(targets.indexOf(target) + (e.key === Qt.Key_Tab ? 1 : targets.length - 1)) % targets.length]);
        else if (e.key === Qt.Key_F && e.modifiers & Qt.ControlModifier) { if (current) Wall.star(current.key); }
        else return;
        e.accepted = true;
    }
    function aim(name) {
        target = name;
        if (Wall.peeking && current) Wall.peek(current.key, name);
    }
    Segments {
        visible: root.targets.length > 2
        options: root.targets.map(t => ({ text: t ? Spaces.monitorTitle(Spaces.monitors.indexOf(t)) : "Every monitor", value: t }))
        value: root.target
        onPicked: v => root.aim(v)
    }
}
