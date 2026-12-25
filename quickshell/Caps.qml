import QtQuick

// Keys drawn as little caps
Row {
    id: root
    property var keys: []
    spacing: 4
    Repeater {
        model: root.keys
        Rectangle {
            required property string modelData
            width: Math.max(22, cap.implicitWidth + 12); height: 22; radius: Theme.round(6)
            color: Theme.cardHover
            Label { id: cap; anchors.centerIn: parent; text: modelData; size: 11 }
        }
    }
}
