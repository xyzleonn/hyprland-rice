import QtQuick

// A row of parts by name. Unknown names from an edited file are left out.
Row {
    id: parts
    property var names: []
    property var kinds
    Repeater {
        model: (parts.names ?? []).filter(n => parts.kinds[n])
        Loader {
            required property string modelData
            sourceComponent: parts.kinds[modelData]
            visible: item?.show ?? true
        }
    }
}
