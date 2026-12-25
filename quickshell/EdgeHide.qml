import QtQuick

// When something at the edge of the screen gets out of the way. Used by the bar and the dock.
Item {
    id: root
    // never, windows (while tiled windows are on the monitor) or always
    property string mode: "never"
    property string screenName
    property bool hovered: false
    // a panel that belongs to it is open
    property bool held: false
    readonly property bool wanted: mode === "always" || (mode === "windows" && Spaces.covered(screenName))
    readonly property bool keep: !wanted || hovered || held
    property bool shown: true
    // 0 is hidden, 1 is there
    property real part: shown ? 1 : 0
    Behavior on part { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
    onKeepChanged: { if (keep) { away.stop(); shown = true; } else away.restart(); }
    Component.onCompleted: if (!keep) away.restart()
    // a short way past the edge does not hide it at once
    Timer { id: away; interval: 450; onTriggered: root.shown = root.keep }
}
