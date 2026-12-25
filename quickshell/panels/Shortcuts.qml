import QtQuick
import qs

Column {
    id: root
    readonly property int panelWidth: 1150
    width: parent?.width ?? 0
    spacing: 16
    Component.onCompleted: KeyMap.refresh()
    readonly property var groups: {
        const g = {};
        for (const b of KeyMap.list) if (!b.off) (g[b.group] = g[b.group] || []).push({ keys: b.shown, text: b.text });
        const own = Config.s.customBinds.map(b => ({ keys: KeyMap.caps(b.keys), text: b.name }));
        return [...Object.keys(g).map(name => ({ name, rows: g[name] })), ...(own.length ? [{ name: "Your own", rows: own }] : [])];
    }
    readonly property int columns: Math.max(1, Math.floor((width + spacing) / 310))
    // The longest group first, each into the shortest column, so there are no holes.
    readonly property var stacks: {
        const all = Array.from({ length: columns }, () => ({ size: 0, groups: [] }));
        for (const g of groups.slice().sort((a, b) => b.rows.length - a.rows.length)) {
            const s = all.reduce((a, b) => b.size < a.size ? b : a);
            s.groups.push(g);
            s.size += g.rows.length + 2; // title and gaps
        }
        return all.map(s => s.groups);
    }

    Item {
        width: parent.width; height: 34
        Label { text: "Keyboard shortcuts"; size: 20; font.bold: true; height: parent.height }
        Button { anchors.right: parent.right; text: "Change"; icon: "󰒓"; size: 13; implicitHeight: 34; onClicked: UI.settings("Shortcuts") }
    }
    Row {
        id: row
        width: parent.width
        spacing: root.spacing
        Repeater {
            model: root.stacks
            Column {
                id: stack
                required property var modelData
                width: Math.floor((row.width - (root.columns - 1) * row.spacing) / root.columns)
                spacing: root.spacing
                Repeater {
                    model: stack.modelData
                    Card {
                        id: card
                        required property var modelData
                        width: stack.width
                        spacing: 6
                        Label { text: card.modelData.name; font.bold: true; color: Theme.primary }
                        Repeater {
                            model: card.modelData.rows
                            Item {
                                required property var modelData
                                width: parent.width; height: 26
                                Label { width: parent.width - caps.width - 8; height: parent.height; text: modelData.text; size: 13 }
                                Caps { id: caps; anchors { right: parent.right; verticalCenter: parent.verticalCenter } keys: modelData.keys }
                            }
                        }
                    }
                }
            }
        }
    }
}
