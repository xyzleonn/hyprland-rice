import Quickshell
import Quickshell.Widgets
import QtQuick

// A row of pictures to flip through, the chosen one big in the middle. Typing filters by name.
// items: [{ key, title, image, note, starred }]. The panels Wallpapers and Looks use it.
Item {
    id: root
    property var items: []
    property string start: ""      // the key that is chosen at first
    property string placeholder: "Type to filter"
    property string help: ""
    property bool titles: false    // under every picture, not only the chosen one
    property string empty: "Nothing found"
    default property alias extra: side.data
    readonly property var shown: {
        const q = field.text.trim().toLowerCase();
        return q ? items.filter(i => i.title.toLowerCase().includes(q)) : items;
    }
    readonly property var current: shown[list.currentIndex] ?? null
    signal moved(var item)        // flipped to by the person, not at the start
    signal picked(var item)
    signal key(var event)         // keys this does not know
    implicitHeight: 306

    function choose(key) {
        const i = shown.findIndex(x => x.key === key);
        if (i < 0) return;
        list.currentIndex = i;
        list.positionViewAtIndex(i, ListView.Center);
    }
    function go(by) {
        if (!shown.length) return;
        list.currentIndex = (list.currentIndex + by + shown.length) % shown.length;
        moved(current);
    }
    property bool begun: false
    onShownChanged: {
        if (!begun && shown.length) { begun = true; Qt.callLater(() => { choose(start); field.input.forceActiveFocus(); }); }
        else if (list.currentIndex >= shown.length || list.currentIndex < 0) list.currentIndex = 0;
    }
    Component.onCompleted: field.input.forceActiveFocus()

    ListView {
        id: list
        readonly property int big: 330
        readonly property int small: 190
        width: parent.width; height: 226
        orientation: ListView.Horizontal
        spacing: 12
        clip: true
        // keeps the place when only a star changes
        model: ScriptModel { values: root.shown; objectProp: "key" }
        cacheBuffer: 1200
        // the chosen one stays in the middle
        preferredHighlightBegin: (width - big) / 2; preferredHighlightEnd: (width + big) / 2
        highlightRangeMode: ListView.StrictlyEnforceRange
        highlightMoveDuration: Theme.slow
        interactive: false
        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            readonly property bool chosen: ListView.isCurrentItem
            width: chosen ? list.big : list.small; height: list.height
            Behavior on width { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
            ClippingRectangle {
                anchors.centerIn: parent
                width: parent.width; height: cell.chosen ? 196 : 112
                Behavior on height { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
                radius: Theme.radius
                color: Theme.raised
                border { width: cell.chosen ? 3 : 0; color: Theme.primary }
                Image { anchors.fill: parent; source: cell.modelData.image ?? ""; sourceSize.width: 660; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                Row {
                    visible: (cell.modelData.colors ?? []).length > 0
                    anchors.fill: parent
                    Repeater { model: cell.modelData.colors ?? []; Rectangle { required property string modelData; width: parent.width / cell.modelData.colors.length; height: parent.height; color: modelData } }
                }
                Icon { visible: cell.modelData.starred === true; anchors { top: parent.top; right: parent.right; margins: 10 } text: "󰓎"; size: 18; color: Theme.primary; style: Text.Outline; styleColor: Theme.surface }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    visible: cell.chosen || root.titles
                    height: 30; color: Theme.alpha(Theme.surface, 0.8)
                    Label { anchors { fill: parent; leftMargin: 12; rightMargin: 12 } text: cell.modelData.title; size: 13; horizontalAlignment: Text.AlignHCenter }
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: { if (cell.chosen) root.picked(cell.modelData); else { list.currentIndex = cell.index; root.moved(cell.modelData); } }
            }
        }
        WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: e => root.go(e.angleDelta.y + e.angleDelta.x > 0 ? -1 : 1) }
        Label { anchors.centerIn: parent; visible: root.shown.length === 0; text: root.empty; color: Theme.muted }
    }
    Item {
        anchors { left: parent.left; right: parent.right; top: list.bottom; topMargin: 12 }
        height: 38
        Field {
            id: field
            width: 260; icon: "󰍉"; placeholder: root.placeholder
            keysFirst: root
            onAccepted: if (root.current) root.picked(root.current)
            onEdited: { list.currentIndex = 0; if (root.current) root.moved(root.current); }
        }
        Row { id: side; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8 }
    }
    Label { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } text: root.help; size: 12; color: Theme.muted }
    Keys.onPressed: e => {
        const by = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -1, [Qt.Key_Down]: 1, [Qt.Key_PageUp]: -5, [Qt.Key_PageDown]: 5 }[e.key];
        if (by) { go(by); e.accepted = true; }
        else root.key(e);
    }
}
