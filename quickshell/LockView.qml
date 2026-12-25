import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects

// What the lock screen shows on one monitor. The card is only on the main one.
FocusScope {
    id: root
    required property var auth
    property string screenName: ""
    property bool main: true
    readonly property string font: Config.s.lockFont || "Inter"
    readonly property string wall: Config.s.lockWallpaper || Wall.of(screenName)
    // the picture is dimmed, so the accent has to be the light one in light mode too
    readonly property color bright: Theme.dark ? Theme.primary : Theme.ink

    SystemClock { id: clock; precision: SystemClock.Minutes }
    component Txt: Label { font.family: root.font }

    Item {
        id: back
        anchors { fill: parent; margins: -2 } // the effect leaves a thin line at the edge
        Rectangle { anchors.fill: parent; color: Theme.surface }
        Image {
            id: picture
            anchors.fill: parent
            visible: false
            source: Wall.url(root.wall)
            sourceSize: Qt.size(root.width, root.height)
            fillMode: Image.PreserveAspectCrop
        }
        MultiEffect {
            anchors.fill: parent
            source: picture
            visible: picture.status === Image.Ready
            autoPaddingEnabled: false
            blurEnabled: Config.s.lockBlur > 0; blur: Math.min(1, Config.s.lockBlur / 3); blurMax: 64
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

    // ---- clock ----
    Column {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Math.round(root.height * 0.15) }
        layer { enabled: true; effect: MultiEffect { shadowEnabled: true; shadowColor: "black"; shadowOpacity: 0.6; shadowBlur: 0.8; blurMax: 32; shadowVerticalOffset: 1 } }
        Txt {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, Config.s.clock24 ? "HH:mm" : "h:mm")
            font { pixelSize: Math.round(Config.s.lockClockSize * 1.333); weight: Font.DemiBold; family: root.font === "Inter" ? "Inter Display" : root.font }
            color: root.bright
        }
        Txt {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.locale("en_GB").toString(clock.date, "dddd, d MMMM")
            font { pixelSize: 24; weight: Font.Medium }
            color: Qt.rgba(1, 1, 1, 0.92)
        }
    }

    // Shows the blurred wallpaper behind itself, like the panels on the desktop.
    component Glass: ClippingRectangle {
        id: glass
        color: Theme.surface
        radius: Theme.radius + 6
        border { width: Theme.border; color: Theme.alpha(Theme.primary, 0.6) }
        contentUnderBorder: true
        MultiEffect {
            x: -glass.x - glass.parent.x; y: -glass.y - glass.parent.y
            width: root.width; height: root.height
            source: picture
            visible: picture.status === Image.Ready
            autoPaddingEnabled: false
            blurEnabled: true; blur: 1; blurMax: 64
        }
        Rectangle { anchors.fill: parent; color: Theme.alpha(Theme.surface, 0.72) }
    }

    // ---- password, song and weather ----
    Item {
        id: middle
        visible: root.main
        width: 380; height: card.height + 12 + extra.height
        x: Math.round((root.width - width) / 2)
        y: Math.round(root.height * 0.62)

        Glass {
            id: card
            width: parent.width; height: inside.implicitHeight + 40
            transform: Translate { x: shake.offset }
            Column {
                id: inside
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
                spacing: 14
                Row {
                    spacing: 12
                    AvatarPicture { visible: Config.s.lockAvatar; size: 48 }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Txt { text: Quickshell.env("USER") ?? ""; size: 17; font.weight: Font.DemiBold }
                        Txt {
                            width: 270
                            text: root.auth.busy ? "Checking …" : root.auth.message || (field.caps ? "Caps Lock is on" : "Locked")
                            size: 13
                            wrapMode: Text.Wrap
                            color: root.auth.failed ? Theme.error : field.caps && !root.auth.busy ? Theme.tertiary : Theme.muted
                        }
                    }
                }
                PasswordField {
                    id: field
                    width: parent.width
                    font: root.font
                    text: root.auth.password
                    busy: root.auth.busy
                    failed: root.auth.failed
                    onEdited: value => root.auth.type(value)
                    onAccepted: root.auth.submit()
                    onEscaped: root.auth.type("")
                }
            }
        }
        Glass {
            id: extra
            readonly property bool weather: Config.s.lockWeather && Weather.data !== null
            readonly property bool music: Config.s.lockMusic && Media.title !== ""
            y: card.height + 12
            visible: weather || music
            width: parent.width; height: visible ? 52 : 0
            Row {
                id: sky
                visible: extra.weather
                anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter }
                spacing: 8
                Icon { text: extra.weather ? Weather.icon(Weather.data.current.weather_code, Weather.data.current.is_day) : ""; size: 20; color: Theme.primary }
                Txt { anchors.verticalCenter: parent.verticalCenter; text: extra.weather ? Weather.deg(Weather.data.current.temperature_2m) : "" }
                Txt { anchors.verticalCenter: parent.verticalCenter; visible: !extra.music; text: extra.weather ? Weather.text(Weather.data.current.weather_code) : ""; color: Theme.muted }
            }
            Txt {
                visible: extra.music
                anchors { left: sky.visible ? sky.right : parent.left; leftMargin: 20; right: keys.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: Media.title + (Media.artist ? " – " + Media.artist : "")
                size: 13
            }
            Row {
                id: keys
                visible: extra.music
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                // a click must not take the keyboard away from the password
                Button { flat: true; activeFocusOnTab: false; implicitWidth: 34; icon: Media.player?.isPlaying ? "󰏤" : "󰐊"; enabled: Media.player?.canTogglePlaying ?? false; onClicked: Media.player.togglePlaying() }
                Button { flat: true; activeFocusOnTab: false; implicitWidth: 34; icon: "󰒭"; enabled: Media.player?.canGoNext ?? false; onClicked: Media.player.next() }
            }
        }
    }
    Shake { id: shake }
    Connections { target: root.auth; function onRejected() { shake.restart(); } }

    // The compositor may give the keyboard to another monitor: type there all the same.
    TextInput {
        id: spare
        visible: !root.main
        width: 1; height: 1; opacity: 0
        echoMode: TextInput.Password
        text: root.auth.password
        readOnly: root.auth.busy
        onTextEdited: root.auth.type(text)
        onAccepted: root.auth.submit()
        Keys.onEscapePressed: root.auth.type("")
    }

    opacity: 0
    // `main` can change after the start, so the keyboard is handed over by hand
    function aim() { (main ? field : spare).focus = true; }
    onMainChanged: aim()
    Component.onCompleted: { aim(); opacity = 1; }
    Behavior on opacity { NumberAnimation { duration: Theme.slow } }
}
