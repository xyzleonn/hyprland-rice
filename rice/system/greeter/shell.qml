//@ pragma AppId rice-greeter
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects

// Login screen, same look as the lock screen (quickshell/LockView.qml). Wallpaper, colors and monitor layout are copies in
// /var/lib/rice-greeter that the "recolor" script keeps up to date.
ShellRoot {
    id: root
    readonly property string dir: Quickshell.env("RICE_GREETER_DIR") || "/var/lib/rice-greeter"
    property string user: s.user
    property string password: ""
    property string message: ""
    property bool failed: false
    property bool caps: false
    signal rejected()
    readonly property bool busy: Greetd.state !== GreetdState.Inactive
    readonly property string mainScreen: (Quickshell.screens.find(x => x.name === s.primary) ?? Quickshell.screens[0])?.name ?? ""

    function login() {
        if (busy || !user) return;
        failed = false;
        message = "";
        Greetd.createSession(user);
    }
    function reject(text) { password = ""; failed = true; message = text; rejected(); }

    FileView {
        path: root.dir + "/colors.json"; blockLoading: true; printErrors: false
        JsonAdapter {
            id: c
            property string surface: "#18111a"
            property string pill: "#18111a"
            property string text: "#eddfec"
            property string muted: "#cfc3ce"
            property string primary: "#e5b5f8"
            property string ink: "#442055"
            property string tertiary: "#f5b7b6"
            property string error: "#ffb4ab"
        }
    }
    FileView {
        path: root.dir + "/settings.json"; blockLoading: true; printErrors: false
        JsonAdapter {
            id: s
            property string user: ""
            property string primary: ""
            property bool clock24: true
            property int lockBlur: 2
            property int lockClockSize: 120
            property bool lockAvatar: true
            property string font: "Inter"
            property int rounding: 14
            property int border: 2
            property bool dark: true
        }
    }
    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) Greetd.respond(root.password);
            else if (message) root.message = message;
        }
        function onAuthFailure(message) { root.reject("Wrong password. Try again."); }
        function onError(error) { root.reject("Login failed: " + error); }
        function onReadyToLaunch() {
            Greetd.launch(["start-hyprland"], ["XDG_SESSION_TYPE=wayland", "XDG_CURRENT_DESKTOP=Hyprland"]);
        }
    }
    Process {
        id: capsAsk
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector { onStreamFinished: { try { root.caps = JSON.parse(text).keyboards.some(k => k.capsLock); } catch (e) { root.caps = false; } } }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    component Txt: Text {
        color: c.text
        font { family: s.font; pixelSize: 15 }
        textFormat: Text.PlainText
    }
    component Power: Rectangle {
        id: power
        property string icon
        property string label
        property var command
        property bool sure: false
        width: row.width + 28; height: 40; radius: s.rounding
        color: Qt.alpha(c.surface, area.containsMouse ? 0.9 : 0.72)
        border { width: s.border; color: Qt.alpha(c.primary, 0.6) }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 9
            Txt { text: power.icon; font.family: "JetBrainsMono Nerd Font Propo"; font.pixelSize: 17; color: c.primary; anchors.verticalCenter: parent.verticalCenter }
            Txt { text: power.sure ? "Sure?" : power.label; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
        }
        Timer { id: calm; interval: 3000; onTriggered: power.sure = false }
        MouseArea {
            id: area
            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: if (power.sure) Quickshell.execDetached(power.command); else { power.sure = true; calm.restart(); }
        }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            readonly property bool main: modelData.name === root.mainScreen
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "rice-greeter"
            WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            color: c.surface

            Image {
                id: wallpaper
                anchors.fill: parent
                source: "file://" + root.dir + "/wallpaper"
                sourceSize: Qt.size(win.width, win.height)
                fillMode: Image.PreserveAspectCrop
                visible: false
            }
            Item {
                anchors { fill: parent; margins: -2 } // the effect leaves a thin line at the edge
                opacity: wallpaper.status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 400 } }
                MultiEffect {
                    anchors.fill: parent
                    source: wallpaper
                    autoPaddingEnabled: false
                    blurEnabled: s.lockBlur > 0; blur: Math.min(1, s.lockBlur / 3); blurMax: 64
                    brightness: -0.18
                }
                // keeps clock and date readable on busy pictures
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.45) }
                        GradientStop { position: 0.3; color: Qt.rgba(0, 0, 0, 0.4) }
                        GradientStop { position: 0.6; color: Qt.rgba(0, 0, 0, 0.1) }
                        GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.25) }
                    }
                }
            }
            Column {
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Math.round(win.height * 0.15) }
                layer { enabled: true; effect: MultiEffect { shadowEnabled: true; shadowColor: "black"; shadowOpacity: 0.6; shadowBlur: 0.8; blurMax: 32; shadowVerticalOffset: 1 } }
                Txt {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatTime(clock.date, s.clock24 ? "HH:mm" : "h:mm")
                    font { pixelSize: Math.round(s.lockClockSize * 1.333); weight: Font.DemiBold; family: s.font === "Inter" ? "Inter Display" : s.font }
                    color: s.dark ? c.primary : c.ink // the light one of the two, the picture is dimmed
                }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.locale("en_GB").toString(clock.date, "dddd, d MMMM"); font { pixelSize: 24; weight: Font.Medium } color: Qt.rgba(1, 1, 1, 0.92) }
            }

            Loader {
                anchors.fill: parent
                active: win.main
                focus: true
                sourceComponent: FocusScope {
                    id: page
                    focus: true
                    ClippingRectangle {
                        id: card
                        x: Math.round((page.width - width) / 2); y: Math.round(page.height * 0.62)
                        width: 380; height: inside.implicitHeight + 40
                        radius: s.rounding + 6
                        color: c.surface
                        border { width: s.border; color: Qt.alpha(c.primary, 0.6) }
                        contentUnderBorder: true
                        transform: Translate { id: push }
                        MultiEffect {
                            x: -card.x; y: -card.y; width: page.width; height: page.height
                            source: wallpaper
                            visible: wallpaper.status === Image.Ready
                            autoPaddingEnabled: false
                            blurEnabled: true; blur: 1; blurMax: 64
                        }
                        Rectangle { anchors.fill: parent; color: Qt.alpha(c.surface, 0.72) }
                        Column {
                            id: inside
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
                            spacing: 14
                            Row {
                                spacing: 12
                                ClippingRectangle {
                                    visible: s.lockAvatar
                                    width: 48; height: 48; radius: 24
                                    color: c.primary
                                    Txt { anchors.centerIn: parent; visible: face.status !== Image.Ready; text: "󰣇"; font { family: "JetBrainsMono Nerd Font Propo"; pixelSize: 25 } color: c.ink }
                                    Image { id: face; anchors.fill: parent; source: "file://" + root.dir + "/face"; sourceSize: Qt.size(96, 96); fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready }
                                }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 2
                                    TextInput {
                                        id: name
                                        width: 270
                                        text: root.user
                                        color: c.text; selectionColor: c.primary; selectedTextColor: c.ink
                                        font { family: s.font; pixelSize: 17; weight: Font.DemiBold }
                                        enabled: !root.busy
                                        clip: true
                                        focus: root.user === ""
                                        onTextEdited: root.user = text
                                        onAccepted: field.forceActiveFocus()
                                        KeyNavigation.tab: field
                                        Txt { visible: parent.text === ""; text: "User name"; color: c.muted; font.pixelSize: 17 }
                                    }
                                    Txt {
                                        width: 270
                                        wrapMode: Text.Wrap
                                        text: root.busy ? "Checking …" : root.message || (root.caps ? "Caps Lock is on" : "Welcome back")
                                        color: root.failed ? c.error : root.caps && !root.busy ? c.tertiary : c.muted
                                        font.pixelSize: 13
                                    }
                                }
                            }
                            Rectangle {
                                width: parent.width; height: 44
                                radius: Math.min(12, s.rounding)
                                color: Qt.alpha(c.text, 0.07)
                                border { width: 2; color: root.failed ? c.error : field.activeFocus ? c.primary : Qt.alpha(c.text, 0.12) }
                                TextInput {
                                    id: field
                                    property bool reveal: false
                                    anchors { fill: parent; leftMargin: 14; rightMargin: 46 }
                                    verticalAlignment: TextInput.AlignVCenter
                                    echoMode: reveal ? TextInput.Normal : TextInput.Password
                                    passwordCharacter: "●"
                                    color: c.text; selectionColor: c.primary; selectedTextColor: c.ink
                                    font { family: s.font; pixelSize: reveal ? 15 : 12; letterSpacing: reveal ? 0 : 3 }
                                    clip: true
                                    enabled: !root.busy
                                    focus: root.user !== ""
                                    text: root.password
                                    onTextChanged: if (text === "") reveal = false
                                    onTextEdited: { root.password = text; root.failed = false; root.message = ""; }
                                    onAccepted: root.login()
                                    KeyNavigation.tab: name
                                    Keys.onReleased: e => { if (e.key === Qt.Key_CapsLock) capsAsk.running = true; }
                                    // comes back after a wrong password
                                    onEnabledChanged: if (enabled) forceActiveFocus()
                                }
                                Txt { anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter } visible: field.text === ""; text: "Password"; color: c.muted; font.pixelSize: 14 }
                                Txt {
                                    anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                                    visible: field.text !== ""
                                    text: field.reveal ? "󰈉" : "󰈈"
                                    font { family: "JetBrainsMono Nerd Font Propo"; pixelSize: 17 }
                                    MouseArea { anchors { fill: parent; margins: -8 } cursorShape: Qt.PointingHandCursor; onClicked: field.reveal = !field.reveal }
                                }
                            }
                        }
                    }
                    SequentialAnimation {
                        id: shake
                        loops: 2
                        NumberAnimation { target: push; property: "x"; to: 10; duration: 50 }
                        NumberAnimation { target: push; property: "x"; to: -10; duration: 80 }
                        NumberAnimation { target: push; property: "x"; to: 0; duration: 50 }
                    }
                    Connections { target: root; function onRejected() { shake.restart(); } }
                    Row {
                        anchors { right: parent.right; bottom: parent.bottom; margins: 28 }
                        spacing: 10
                        Power { icon: "󰜉"; label: "Reboot"; command: ["systemctl", "reboot"] }
                        Power { icon: "󰐥"; label: "Power off"; command: ["systemctl", "poweroff"] }
                    }
                }
            }
        }
    }
}
