import QtQuick

// Search the installed fonts, a click takes one.
Setting {
    id: root
    property string key
    themed: Theme.sets(key)
    Column {
        spacing: 4
        Field { id: search; width: 230; placeholder: "Search fonts" }
        Repeater {
            model: search.text.trim().length < 2 ? [] : Qt.fontFamilies().filter(f => f.toLowerCase().includes(search.text.trim().toLowerCase())).slice(0, 6)
            Button { required property string modelData; width: 230; text: modelData; size: 13; implicitHeight: 32; onClicked: { search.text = ""; Config.setAll({ [root.key]: modelData }); } }
        }
    }
}
