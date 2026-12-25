import QtQuick

// Parts in an order that can be changed. `sections` is [{ title, key }], each
// key is a list of names in settings.json. A part is in one section or off.
Column {
    id: root
    property var sections: []
    property var labels: ({})
    property var needed: []
    spacing: 4
    readonly property var used: [].concat(...Array.from(sections, s => Array.from(Config.s[s.key])))
    readonly property var off: Object.keys(labels).filter(n => !used.includes(n))

    // up and down also move on to the next section
    function move(si, i, by) {
        const lists = Array.from(sections, s => Array.from(Config.s[s.key]));
        const [n] = lists[si].splice(i, 1);
        const to = i + by;
        if (to >= 0 && to <= lists[si].length) lists[si].splice(to, 0, n);
        else if (by < 0 && si > 0) lists[si - 1].push(n);
        else if (by > 0 && si < lists.length - 1) lists[si + 1].unshift(n);
        else return;
        lists.forEach((l, x) => Config.set(sections[x].key, l));
    }
    Repeater {
        model: root.sections
        Column {
            id: section
            required property var modelData
            required property int index
            width: root.width
            spacing: 4
            Label { visible: section.modelData.title !== ""; text: section.modelData.title; size: 12; color: Theme.muted; height: 24 }
            Label { visible: Config.s[section.modelData.key].length === 0; text: "Empty"; size: 13; color: Theme.outline; height: 24; leftPadding: 12 }
            Repeater {
                model: Config.s[section.modelData.key]
                Rectangle {
                    id: part
                    required property string modelData
                    required property int index
                    width: section.width; height: 38; radius: Theme.radiusSmall
                    color: Theme.card
                    Label { x: 12; height: parent.height; text: root.labels[part.modelData] ?? part.modelData; size: 13 }
                    Row {
                        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                        Button { flat: true; icon: "󰅃"; size: 12; implicitHeight: 30; enabled: part.index > 0 || section.index > 0; onClicked: root.move(section.index, part.index, -1) }
                        Button { flat: true; icon: "󰅀"; size: 12; implicitHeight: 30; enabled: part.index < Config.s[section.modelData.key].length - 1 || section.index < root.sections.length - 1; onClicked: root.move(section.index, part.index, 1) }
                        Button { flat: true; icon: "󰅖"; size: 12; implicitHeight: 30; enabled: !root.needed.includes(part.modelData); onClicked: Config.set(section.modelData.key, Config.s[section.modelData.key].filter(n => n !== part.modelData)) }
                    }
                }
            }
        }
    }
    Label { visible: root.off.length > 0; text: "Off, click to add"; size: 12; color: Theme.muted; height: 24 }
    Flow {
        width: root.width; spacing: 6
        Repeater {
            model: root.off
            Button { required property string modelData; icon: "󰐕"; text: root.labels[modelData]; size: 12; implicitHeight: 30; onClicked: { const k = root.sections[root.sections.length - 1].key; Config.set(k, [...Config.s[k], modelData]); } }
        }
    }
}
