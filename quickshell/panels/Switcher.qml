import Quickshell
import Quickshell.Wayland
import QtQuick
import qs

// All windows with a picture, see Switcher.qml in the folder above.
Scroll {
    id: root
    readonly property int cell: 236
    readonly property int most: Math.max(1, Math.min(5, Math.floor(((UI.primaryScreen && Quickshell.screens.find(s => s.name === UI.screen))?.width ?? 1920) * 0.9 / (cell + 12))))
    readonly property int columns: Math.max(1, Math.min(most, Switcher.windows.length))
    readonly property int panelWidth: columns * (cell + 12) - 12
    implicitHeight: contentHeight
    focus: true
    Component.onCompleted: forceActiveFocus()
    Keys.onPressed: e => {
        const step = { [Qt.Key_Right]: 1, [Qt.Key_Left]: -1, [Qt.Key_Tab]: 1, [Qt.Key_Backtab]: -1 }[e.key];
        if (step) Switcher.step(step);
        else if (e.key === Qt.Key_Down) Switcher.index = Math.min(Switcher.windows.length - 1, Switcher.index + columns);
        else if (e.key === Qt.Key_Up) Switcher.index = Math.max(0, Switcher.index - columns);
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) Switcher.done();
        else return;
        e.accepted = true;
    }
    // the second way to notice it, besides hyprland.lua
    Keys.onReleased: e => { if (e.key === Qt.Key_Alt) Switcher.done(); }

    Flow {
        width: parent.width; spacing: 12
        Repeater {
            model: ScriptModel { values: Switcher.windows }
            Rectangle {
                id: win
                required property var modelData
                required property int index
                readonly property bool chosen: Switcher.index === index
                readonly property string icon: Quickshell.iconPath(DesktopEntries.heuristicLookup(modelData.appId)?.icon || modelData.appId, "application-x-executable")
                width: root.cell; height: 172
                radius: Theme.radius
                color: chosen ? Theme.cardHover : Theme.card
                border { width: chosen ? 2 : 0; color: Theme.primary }
                Item {
                    anchors { fill: parent; margins: 10; bottomMargin: 38 }
                    Image { anchors.centerIn: parent; visible: !view.hasContent; width: 48; height: 48; sourceSize: Qt.size(96, 96); source: win.icon }
                    ScreencopyView { id: view; anchors.centerIn: parent; captureSource: win.modelData; constraintSize: Qt.size(parent.width, parent.height) }
                }
                Row {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
                    spacing: 8
                    Image { width: 18; height: 18; sourceSize: Qt.size(36, 36); source: win.icon }
                    Label { width: parent.width - 26; text: win.modelData.title || win.modelData.appId; size: 13 }
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    // not onEntered: it would also fire when the panel opens below the mouse
                    onPositionChanged: Switcher.index = win.index
                    onClicked: { Switcher.index = win.index; Switcher.done(); }
                }
            }
        }
    }
}
