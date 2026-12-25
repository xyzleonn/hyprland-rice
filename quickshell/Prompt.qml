import Quickshell
import Quickshell.Services.Polkit
import Quickshell.Wayland
import QtQuick

// Asks for the password when a program needs administrator rights (polkit).
// Needs hyprpolkitagent to be off, there can only be one per session.
Scope {
    id: root
    property alias agent: polkit
    property var flow: polkit.flow
    property string password: ""
    property string screen: ""
    property bool failed: false
    property bool waiting: false // sent, no answer yet

    function send() {
        if (waiting || !flow?.isResponseRequired) return;
        const value = password;
        password = "";
        failed = false;
        waiting = true;
        flow.submit(value);
    }
    function cancel() { password = ""; flow?.cancelAuthenticationRequest(); }
    onFlowChanged: {
        password = ""; failed = false; waiting = false;
        if (flow) { UI.close(); screen = UI.focusedScreen(); }
    }
    Connections {
        target: root.flow
        function onAuthenticationFailed() { root.failed = true; root.waiting = false; shake.restart(); }
        function onIsResponseRequiredChanged() { if (root.flow?.isResponseRequired) root.waiting = false; }
    }

    PolkitAgent { id: polkit }
    Shake { id: shake }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === root.screen) ?? UI.primaryScreen
        visible: root.flow !== null && root.flow !== undefined
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: Qt.rgba(0, 0, 0, 0.45)
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "rice-prompt"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        onVisibleChanged: if (visible) field.grab()

        Frame {
            id: card
            anchors { centerIn: parent; verticalCenterOffset: -40 }
            width: 440; height: inside.implicitHeight + 48
            transform: Translate { x: shake.offset }

            Column {
                id: inside
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 24 }
                spacing: 16
                Row {
                    spacing: 14
                    Rectangle {
                        width: 44; height: 44; radius: Theme.radiusSmall
                        color: Theme.alpha(Theme.primary, 0.18)
                        Icon { anchors.centerIn: parent; text: "󰌾"; size: 22; color: Theme.primary }
                    }
                    Column {
                        width: inside.width - 58
                        spacing: 4
                        Label { text: "Authentication required"; size: 18; font.weight: Font.DemiBold }
                        Label { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 5; size: 13; color: Theme.muted; text: root.flow?.message ?? "" }
                    }
                }
                Row {
                    id: who
                    readonly property string name: root.flow?.selectedIdentity?.string ?? ""
                    spacing: 10
                    AvatarPicture { visible: who.name === Quickshell.env("USER"); size: 32 }
                    Label { height: 32; text: root.flow?.selectedIdentity?.displayName || who.name }
                }
                PasswordField {
                    id: field
                    focus: true
                    width: parent.width
                    placeholder: (root.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
                    plain: root.flow?.responseVisible ?? false
                    text: root.password
                    busy: root.waiting
                    failed: root.failed
                    onEdited: value => { root.password = value; root.failed = false; }
                    onAccepted: root.send()
                    onEscaped: root.cancel()
                }
                Label {
                    readonly property string note: root.flow?.supplementaryMessage ?? ""
                    width: parent.width
                    visible: text !== ""
                    wrapMode: Text.Wrap
                    size: 13
                    text: root.waiting ? "Checking …" : note || (root.failed ? "Wrong password. Try again." : field.caps ? "Caps Lock is on" : "")
                    color: root.waiting ? Theme.muted : root.failed || root.flow?.supplementaryIsError ? Theme.error : field.caps ? Theme.tertiary : Theme.muted
                }
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    Button { text: "Cancel"; onClicked: root.cancel(); Keys.onEscapePressed: root.cancel() }
                    Button { text: "Unlock"; checked: true; enabled: !root.waiting && root.password !== ""; onClicked: root.send(); Keys.onEscapePressed: root.cancel() }
                }
            }
        }
    }
}
