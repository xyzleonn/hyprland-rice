import QtQuick

// Search field with a list below. Enter takes the selected row.
// Rows with a `key` stay selected while others come in, `heading` puts a title above a row.
Column {
    id: root
    property alias field: search
    property alias list: view
    property alias query: search.text
    property string placeholder: "Search"
    property string icon: "󰍉"
    property var rows: []
    property int visibleRows: 9
    property int rowHeight: 48
    property Component delegate
    property string empty: "Nothing found."
    property var heading: (row, index) => ""
    // room next to the list
    property alias side: beside.data
    property int sideWidth: 0
    // key of the row that was picked by hand
    property string held: ""
    readonly property var selected: rows[view.currentIndex] ?? null
    signal chosen(var row)
    signal removed(var row)

    spacing: 12
    Component.onCompleted: search.input.forceActiveFocus()
    onQueryChanged: { held = ""; view.currentIndex = 0; view.positionViewAtBeginning(); }
    function go(index) {
        view.currentIndex = Math.max(0, Math.min(view.count - 1, index));
        held = rows[view.currentIndex]?.key ?? "";
        if (view.currentIndex === 0) view.positionViewAtBeginning(); // with its heading
    }

    Field {
        id: search
        width: parent.width
        implicitHeight: 44
        size: Theme.lantern ? 22 : 16
        bare: Theme.lantern
        icon: root.icon
        placeholder: root.placeholder
        onAccepted: if (root.rows[view.currentIndex]) root.chosen(root.rows[view.currentIndex])
        Keys.onDownPressed: root.go(view.currentIndex + 1)
        Keys.onUpPressed: root.go(view.currentIndex - 1)
        Keys.onTabPressed: root.go(view.currentIndex + 1)
        Keys.onBacktabPressed: root.go(view.currentIndex - 1)
        Keys.onPressed: e => {
            if (e.key === Qt.Key_PageDown) { root.go(view.currentIndex + root.visibleRows); e.accepted = true; }
            else if (e.key === Qt.Key_PageUp) { root.go(view.currentIndex - root.visibleRows); e.accepted = true; }
            else if (e.key === Qt.Key_Delete && e.modifiers & Qt.ShiftModifier) { root.removed(root.rows[view.currentIndex]); e.accepted = true; }
        }
    }
    Ornament { visible: Theme.lantern; width: parent.width }
    Item {
        width: parent.width; height: view.height
        ListView {
            id: view
            width: parent.width - (root.sideWidth ? root.sideWidth + 14 : 0)
            height: root.visibleRows * (root.rowHeight + spacing)
            clip: true
            spacing: 2
            model: root.rows
            currentIndex: 0
            // new rows came in: stay on the one that was picked, or on top
            onModelChanged: if (root.rows[0]?.key) currentIndex = Math.max(0, root.held ? root.rows.findIndex(r => r.key === root.held) : 0)
            highlightMoveDuration: Theme.fast
            highlightResizeDuration: 0
            highlight: Item { Marked { anchors { fill: parent; topMargin: view.currentItem?.head ?? 0 } } }
            delegate: MouseArea {
                id: row
                required property var modelData
                required property int index
                readonly property bool current: ListView.isCurrentItem
                width: view.width; height: root.rowHeight + head
                readonly property string over: root.heading(modelData, index)
                readonly property int head: over ? 30 : 0
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPositionChanged: if (view.currentIndex !== index) { view.currentIndex = index; root.held = modelData.key ?? ""; }
                onClicked: root.chosen(modelData)
                Label { visible: text !== ""; x: 12; height: 28; text: row.over; size: 12; font.bold: true; color: Theme.muted }
                Loader {
                    anchors { fill: parent; topMargin: row.head; leftMargin: 12; rightMargin: 12 }
                    property var entry: row.modelData
                    property bool current: row.current
                    sourceComponent: root.delegate
                }
            }
            Label { visible: view.count === 0; text: root.empty; color: Theme.muted; x: 12; y: 10 }
        }
        Item { id: beside; anchors.right: parent.right; width: root.sideWidth; height: parent.height; visible: width > 0 }
    }
}
