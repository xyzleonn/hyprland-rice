import QtQuick

// Which monitor and which of its workspaces, as one number (see Spaces.qml). 0 = any.
Row {
    id: root
    property int value: 0
    property bool any: true
    readonly property var at: Spaces.place(value)
    signal picked(int value)
    spacing: 6
    Repeater {
        model: [...(root.any ? [-1] : []), ...Spaces.monitors.map((m, i) => i)]
        Button {
            required property int modelData
            visible: modelData < 0 || Spaces.monitors.length > 1 || root.any
            text: modelData < 0 ? "Any" : Spaces.monitors.length > 1 ? Spaces.monitorTitle(modelData) : "Workspace"
            size: 13; implicitHeight: 30
            checked: root.at.slot === modelData
            onClicked: root.picked(modelData < 0 ? 0 : Spaces.id(modelData, root.at.n))
        }
    }
    Button { visible: root.value > 0; text: "−"; size: 13; implicitHeight: 30; implicitWidth: 30; enabled: root.at.n > 1; onClicked: root.picked(Spaces.id(root.at.slot, root.at.n - 1)) }
    Label { visible: root.value > 0; anchors.verticalCenter: parent.verticalCenter; width: 18; horizontalAlignment: Text.AlignHCenter; text: root.at.n; size: 14 }
    Button { visible: root.value > 0; text: "+"; size: 13; implicitHeight: 30; implicitWidth: 30; enabled: root.at.n < Spaces.most; onClicked: root.picked(Spaces.id(root.at.slot, root.at.n + 1)) }
}
