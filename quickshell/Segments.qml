import QtQuick

// One choice out of a few: options is [{ text, value }]
Flow {
    id: root
    property var options: []
    property var value
    signal picked(var value)
    spacing: 6
    Repeater {
        model: root.options
        Button {
            required property var modelData
            text: modelData.text
            icon: modelData.icon ?? ""
            size: 13
            implicitHeight: 32
            checked: modelData.value === root.value
            onClicked: root.picked(modelData.value)
        }
    }
}
