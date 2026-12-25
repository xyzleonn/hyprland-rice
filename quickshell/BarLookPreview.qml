import Quickshell.Widgets
import QtQuick

// A small screen with the bar as one of the looks in BarLooks.qml would draw it.
ClippingRectangle {
    id: root
    property var v: ({})
    radius: Theme.round(6)
    color: Theme.raised
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.tint(Theme.high, Theme.alpha(Theme.primary, 0.3)) }
            GradientStop { position: 1; color: Theme.raised }
        }
    }
    readonly property bool full: v.barShape === "full"
    readonly property bool below: Theme.barBottom
    readonly property int edge: full ? 0 : Math.round(Math.min(16, UI.margin(v.barMargin)) / 3)
    readonly property int thick: 9
    readonly property color back: v.barFill === "none" ? "transparent" : v.barFill === "tint" ? Qt.tint(Theme.surface, Theme.alpha(Theme.primary, 0.35)) : Theme.alpha(Theme.surface, v.barFill === "solid" ? 1 : 0.8)

    component Box: Rectangle {
        height: root.thick
        radius: root.full ? 0 : Theme.round(root.v.barRound >= 0 ? Math.min(thick / 2, root.v.barRound / 3) : Math.min(thick / 2, Theme.radius / 3))
        color: root.back
        border { width: root.v.barBorder > 0 ? 1 : 0; color: Theme.primary }
        readonly property int thick: root.thick
    }
    component Bit: Rectangle { height: 3; radius: Theme.round(1.5); color: Theme.alpha(Theme.text, 0.75); anchors.verticalCenter: parent.verticalCenter }

    Item {
        id: bar
        height: root.thick
        width: root.full ? parent.width : Math.round((parent.width - 2 * root.edge) * root.v.barLength / 100)
        x: Math.round((parent.width - width) / 2)
        y: root.below ? parent.height - height - root.edge : root.edge
        opacity: root.v.barHide === "never" ? 1 : 0.55
        Box { visible: ["full", "floating"].includes(root.v.barShape); width: parent.width }
        Repeater {
            // left, middle, right: the widths of their parts
            model: [[11, 14], [16], [9, 12]]
            Row {
                id: group
                required property var modelData
                required property int index
                height: parent.height
                x: index === 0 ? (root.full ? 3 : 0) : index === 1 ? Math.round((parent.width - width) / 2) : parent.width - width - (root.full ? 3 : 0)
                spacing: root.v.barShape === "pills" ? 3 : 0
                Box { visible: root.v.barShape === "groups"; width: group.modelData.reduce((a, b) => a + b, 0); parent: bar; x: group.x; z: -1 }
                Repeater {
                    model: group.modelData
                    Item {
                        id: part
                        required property int modelData
                        required property int index
                        width: modelData; height: root.thick
                        Box { visible: root.v.barShape === "pills" && !first; width: parent.width }
                        readonly property bool first: group.index === 0 && index === 0 && root.v.barFill !== "none"
                        Box { visible: root.v.barShape === "pills" && part.first; width: parent.width; color: Theme.primary }
                        Bit { width: parent.width - 6; x: 3; color: group.index === 0 && part.index === 0 ? (part.first && root.v.barShape === "pills" ? Theme.ink : Theme.primary) : Theme.alpha(Theme.text, 0.75) }
                    }
                }
            }
        }
        Repeater {
            model: root.full && root.v.barCurves ? 2 : 0
            Curve { required property int index; mirrored: index === 1; below: root.below; width: 7; height: 7; x: index ? bar.width - width : 0; y: root.below ? -height : bar.height; fill: root.back }
        }
    }
}
