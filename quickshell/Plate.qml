import QtQuick

// What bar and dock lie on. fill: glass, solid, tint or none.
Rectangle {
    id: root
    property string fill: "glass"
    property int line: 0
    property bool shown: true
    // the lantern theme has no boxes on its own dark picture, only a light shade on any other
    readonly property color glass: !Theme.lantern ? Theme.glass : Wall.themed && !Wall.peeking ? "transparent" : Theme.alpha(Theme.surface, 0.6)
    readonly property color base: fill === "none" ? "transparent" : fill === "solid" ? Theme.alpha(Theme.surface, 1)
        : fill === "tint" ? Theme.alpha(Qt.tint(Theme.surface, Theme.alpha(Theme.primary, 0.28)), Math.max(0.6, Theme.glassAlpha)) : glass
    visible: shown
    color: Theme.pixel ? "transparent" : base
    border { width: Theme.pixel ? 0 : line; color: Theme.alpha(Theme.primary, 0.6) }
    Loader { anchors.fill: parent; active: Theme.pixel && root.fill !== "none"; sourceComponent: PixelBox { dot: 3; fill: Qt.rgba(root.base.r, root.base.g, root.base.b, 1) } }
    Gloss { shown: root.fill !== "none" }
}
