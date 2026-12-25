import QtQuick

// HH:MM, bound to a key in settings.json
Field {
    id: root
    property string key
    implicitWidth: 90
    text: Config.s[key]
    input.horizontalAlignment: TextInput.AlignHCenter
    input.inputMask: "99:99"
    readonly property bool valid: /^([01]\d|2[0-3]):[0-5]\d$/.test(text)
    border.color: valid ? Theme.primary : Theme.error
    border.width: input.activeFocus || !valid ? 2 : 0
    onEdited: if (valid) Config.set(key, text)
}
