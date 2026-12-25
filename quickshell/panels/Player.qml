import Quickshell.Services.Mpris
import Quickshell.Widgets
import QtQuick
import qs

// Opens from the song in the bar, the dashboard or the desktop.
Item {
    id: root
    readonly property int panelWidth: 340
    readonly property var player: Media.player
    implicitHeight: column.implicitHeight
    focus: true
    Keys.onSpacePressed: if (player?.canTogglePlaying) player.togglePlaying()
    Component.onCompleted: { Media.viewers++; player?.positionChanged(); }
    Component.onDestruction: Media.viewers--

    Column {
        id: column
        width: parent.width
        spacing: 14

        // more than one: choose here
        Flow {
            visible: Media.players.length > 1
            width: parent.width
            spacing: 6
            Repeater {
                model: Media.players
                Button {
                    required property var modelData
                    text: modelData.identity; size: 12; implicitHeight: 30
                    icon: modelData.isPlaying ? "󰝚" : ""
                    checked: modelData === root.player
                    onClicked: Media.chosen = modelData.dbusName
                }
            }
        }

        // takes the place of the cover
        Loader {
            visible: active
            active: Config.s.lyrics
            width: parent.width; height: width
            sourceComponent: LyricsView {}
        }
        ClippingRectangle {
            visible: !Config.s.lyrics
            width: parent.width; height: width
            radius: Theme.radius
            color: Theme.card
            Icon { visible: cover.status !== Image.Ready; anchors.centerIn: parent; text: "󰝚"; size: 72; color: Theme.muted }
            Image { id: cover; anchors.fill: parent; source: root.player?.trackArtUrl ?? ""; sourceSize: Qt.size(700, 700); fillMode: Image.PreserveAspectCrop; asynchronous: true }
            MouseArea {
                anchors.fill: parent
                enabled: root.player?.canRaise ?? false
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: { root.player.raise(); UI.close(); }
            }
        }

        Item {
            width: parent.width; height: names.height
            Column {
                id: names
                width: parent.width - words.width - 10
                spacing: 3
                Label { width: parent.width; text: Media.title || "Nothing playing"; size: 18; font.bold: true }
                Label { width: parent.width; visible: text !== ""; text: [Media.artist, root.player?.trackAlbum ?? ""].filter(x => x).join("  ·  ") || (root.player?.identity ?? ""); size: 13; color: Theme.muted }
            }
            Button {
                id: words
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                flat: !checked; checked: Config.s.lyrics
                icon: "󰦨"; size: 15; implicitWidth: 38
                onClicked: {
                    const on = !Config.s.lyrics;
                    Config.set("lyrics", on);
                    if (on) told.restart(); else told.stop();
                }
            }
        }
        // said once when it is turned on
        Label {
            visible: told.running
            width: parent.width; wrapMode: Text.Wrap
            text: "Lyrics on: title and artist are sent to lrclib.net."
            size: 12; color: Theme.muted
            Timer { id: told; interval: 6000 }
        }

        Column {
            visible: Media.timed
            width: parent.width
            Slider {
                id: line
                width: parent.width
                enabled: root.player?.canSeek ?? false
                to: Math.max(1, Media.length)
                value: Media.position
                onReleased: v => Media.seek(v)
            }
            Item {
                width: parent.width; height: 16
                Label { text: Media.time(line.shown); size: 11; color: Theme.muted }
                Label { anchors.right: parent.right; text: Media.time(Media.length); size: 11; color: Theme.muted }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            component Key: Button { flat: true; size: 16; implicitWidth: 44; implicitHeight: 44 }
            Key { icon: "󰒝"; flat: !checked; checked: root.player?.shuffle ?? false; enabled: (root.player?.shuffleSupported ?? false) && root.player.canControl; onClicked: root.player.shuffle = !root.player.shuffle }
            Key { icon: "󰒮"; enabled: root.player?.canGoPrevious ?? false; onClicked: root.player.previous() }
            Key { icon: root.player?.isPlaying ? "󰏤" : "󰐊"; size: 20; flat: false; checked: true; implicitWidth: 64; enabled: root.player?.canTogglePlaying ?? false; onClicked: root.player.togglePlaying() }
            Key { icon: "󰒭"; enabled: root.player?.canGoNext ?? false; onClicked: root.player.next() }
            Key { icon: root.player?.loopState === MprisLoopState.Track ? "󰑘" : "󰑖"; checked: (root.player?.loopState ?? MprisLoopState.None) !== MprisLoopState.None; flat: !checked; enabled: (root.player?.loopSupported ?? false) && root.player.canControl; onClicked: Media.turnLoop() }
        }

        // the volume of the player itself, not every one has it
        Row {
            visible: (root.player?.volumeSupported ?? false) && root.player.canControl
            width: parent.width
            spacing: 12
            Icon { text: Audio.icon(root.player?.volume ?? 0, false); size: 18; color: Theme.muted; height: loud.height }
            Slider { id: loud; width: parent.width - 30; value: (root.player?.volume ?? 0) * 100; onMoved: v => root.player.volume = v / 100 }
        }
    }
}
