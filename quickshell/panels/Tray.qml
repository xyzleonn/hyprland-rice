import Quickshell
import QtQuick
import qs

// Menu of a tray app, submenus open in place.
Column {
    id: root
    width: parent?.width ?? 0
    readonly property int panelWidth: 260
    spacing: 2
    property var stack: [TrayState.item?.menu]
    QsMenuOpener { id: opener; menu: root.stack[root.stack.length - 1] ?? null }

    Label { text: TrayState.item?.title || TrayState.item?.id || ""; font.bold: true; color: Theme.primary; height: 28 }
    Button { visible: root.stack.length > 1; flat: true; icon: "󰅁"; text: "Back"; size: 13; implicitHeight: 32; onClicked: root.stack = root.stack.slice(0, -1) }
    Repeater {
        model: opener.children
        Item {
            required property var modelData
            width: parent.width
            height: modelData.isSeparator ? 9 : 34
            Rectangle { visible: modelData.isSeparator; width: parent.width; height: 1; y: 4; color: Theme.line }
            Rectangle {
                visible: !modelData.isSeparator
                anchors.fill: parent
                radius: Theme.radiusSmall
                color: area.containsMouse && modelData.enabled ? Theme.cardHover : "transparent"
                Label { anchors { fill: parent; leftMargin: 12; rightMargin: 30 } text: (modelData.checkState === Qt.Checked ? "✓ " : "") + modelData.text.replace(/_/g, ""); size: 13; color: modelData.enabled ? Theme.text : Theme.outline }
                Icon { visible: modelData.hasChildren; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: "󰅂"; size: 14 }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: modelData.enabled
                    onClicked: {
                        if (modelData.hasChildren) root.stack = [...root.stack, modelData];
                        else { modelData.triggered(); UI.close(); }
                    }
                }
            }
        }
    }
}
