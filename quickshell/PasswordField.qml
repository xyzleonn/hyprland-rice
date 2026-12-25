import Quickshell.Io
import QtQuick

// Password input of the lock screen and the password prompt.
// The text belongs to whoever uses it: take it from edited() and hand it back in `text`.
FocusScope {
    id: root
    property string text: ""
    property string placeholder: "Password"
    property string font: Theme.font
    property bool busy: false
    property bool failed: false
    property bool plain: false // the question is not a secret
    property bool reveal: false
    property bool caps: false
    readonly property bool shown: plain || reveal
    signal edited(string value)
    signal accepted()
    signal escaped()

    function grab() { input.forceActiveFocus(); }

    implicitWidth: 300
    implicitHeight: 44
    onTextChanged: if (text === "") reveal = false

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusSmall
        color: Theme.card
        border { width: 2; color: root.failed ? Theme.error : input.activeFocus ? Theme.primary : Theme.line }
        Behavior on border.color { ColorAnimation { duration: Theme.fast } }
    }

    TextInput {
        id: input
        focus: true
        anchors { fill: parent; leftMargin: 14; rightMargin: buttons.width + 14 }
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        text: root.text
        readOnly: root.busy
        echoMode: root.shown ? TextInput.Normal : TextInput.Password
        passwordCharacter: "●"
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        color: Theme.text
        selectionColor: Theme.primary
        selectedTextColor: Theme.ink
        font { family: root.font; pixelSize: root.shown ? 15 : 12; letterSpacing: root.shown ? 0 : 3 }
        onTextEdited: root.edited(text)
        onAccepted: root.accepted()
        onActiveFocusChanged: if (activeFocus) capsAsk.running = true
        Keys.onEscapePressed: root.escaped()
        Keys.onReleased: e => { if (e.key === Qt.Key_CapsLock) capsAsk.running = true; }
        Label { anchors.fill: parent; visible: input.text === ""; text: root.placeholder; color: Theme.muted; font.family: root.font }
    }
    Row {
        id: buttons
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        Icon { visible: root.caps; width: 28; height: 32; text: "󰪛"; color: Theme.tertiary }
        Button { visible: !root.plain && root.text !== ""; flat: true; activeFocusOnTab: false; implicitWidth: 32; implicitHeight: 32; icon: root.reveal ? "󰈉" : "󰈈"; onClicked: { root.reveal = !root.reveal; root.grab(); } }
    }
    Process {
        id: capsAsk
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector { onStreamFinished: { try { root.caps = JSON.parse(text).keyboards.some(k => k.capsLock); } catch (e) { root.caps = false; } } }
    }
}
