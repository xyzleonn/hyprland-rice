import QtQuick

// Slider bound to one key in settings.json
Setting {
    id: root
    property string key
    property alias from: slider.from
    property alias to: slider.to
    property alias step: slider.step
    property string unit: ""
    property var format: v => v + unit
    signal applied()
    themed: Theme.sets(key)
    Row {
        spacing: 14
        Slider { id: slider; width: 230; anchors.verticalCenter: parent.verticalCenter; value: Theme.value(root.key); onReleased: v => { Config.set(root.key, v); root.applied(); } }
        Label { width: 66; text: root.format(slider.shown); size: 13; color: Theme.muted; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
    }
}
