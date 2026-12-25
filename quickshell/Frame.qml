import QtQuick
import QtQuick.Effects

// The box of panels and prompts. A bit more solid than windows, they hold small text.
Rectangle {
    id: root
    property bool shadow: true
    property color fill: Theme.xp ? Qt.tint(Theme.raised, Theme.alpha(Theme.primary, 0.1)) : Theme.alpha(Theme.surface, Math.min(1, Theme.glassAlpha + (Theme.lantern ? 0.06 : 0.1)))
    // how thick the frame is
    readonly property int line: Theme.pixel ? 4 : border.width
    radius: Theme.xp || Theme.style ? Theme.radius : Theme.radius + 6
    color: Theme.pixel ? "transparent" : fill
    border { width: Theme.pixel || Theme.lantern ? 0 : Theme.border; color: Theme.alpha(Theme.primary, 0.6) }
    RectangularShadow {
        z: -1
        visible: root.shadow && Theme.shadow > 0
        anchors.fill: parent
        radius: root.radius
        offset: Qt.vector2d(0, 5)
        blur: 20
        color: Qt.rgba(0, 0, 0, Theme.shadow)
    }
    Loader { anchors.fill: parent; active: Theme.pixel; sourceComponent: PixelBox { fill: Qt.rgba(root.fill.r, root.fill.g, root.fill.b, 1) } }
    Loader { anchors.fill: parent; active: Theme.lantern; sourceComponent: Corners {} }
}
