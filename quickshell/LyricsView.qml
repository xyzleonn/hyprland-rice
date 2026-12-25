import Quickshell.Io
import QtQuick

// The words of the song, in the player panel. It asks hypr/scripts/lyrics, only while it is there.
Rectangle {
    id: root
    radius: Theme.radius
    color: Theme.card
    clip: true

    readonly property var player: Media.player
    // title, artist, album, seconds
    readonly property var song: Media.title && Media.artist ? [Media.title, Media.artist, player?.trackAlbum ?? "", String(Math.round(Media.length))] : null
    property var answer: null
    // a length that is a second off is the same song
    readonly property bool answered: !!answer && !!song && [0, 1, 2].every(i => answer["for"][i] === song[i]) && Math.abs(answer["for"][3] - song[3]) <= 2
    readonly property string view: !song ? "none" : !answered ? "loading" : answer.error ? "error" : answer.instrumental ? "instrumental"
        : answer.synced.length ? "synced" : answer.plain ? "plain" : "none"
    // without a position the times are of no use
    readonly property bool follows: view === "synced" && (player?.positionSupported ?? false)
    readonly property var lines: view === "synced" ? answer.synced : view === "plain" ? answer.plain.split("\n").map(text => ({ text: text })) : []
    readonly property int current: {
        if (!follows) return -1;
        const at = player.position + 0.2;
        let i = -1;
        while (i + 1 < lines.length && lines[i + 1].t <= at) i++;
        return i;
    }
    // scrolled by hand: stay there for a moment
    property bool manual: false

    function ask() { if (song && !answered) fetch.exec([Config.scripts + "lyrics", ...song]); }
    function follow(smooth) {
        if (!follows || manual) return;
        const item = rows.itemAt(Math.max(0, current));
        if (!item) return;
        const y = item.y + item.height / 2 - scroller.height / 2;
        glide.stop();
        if (smooth) { glide.to = y; glide.start(); }
        else scroller.contentY = y;
    }
    onCurrentChanged: follow(true)
    onSongChanged: soon.restart()
    onLinesChanged: { manual = false; glide.stop(); scroller.contentY = 0; Qt.callLater(follow, false); }
    Component.onCompleted: soon.restart()

    // title, artist and length do not arrive together
    Timer { id: soon; interval: 500; onTriggered: root.ask() }
    // finer than Media does it, so a line does not light up late
    Timer { interval: 200; repeat: true; running: root.follows && root.player.isPlaying; onTriggered: root.player.positionChanged() }
    Timer { id: back; interval: 4000; onTriggered: { root.manual = false; root.follow(true); } }
    Process {
        id: fetch
        stdout: StdioCollector {
            onStreamFinished: {
                let a;
                try { a = JSON.parse(text); } catch (e) { return; } // stopped for another song
                root.answer = a;
            }
        }
    }

    Flickable {
        id: scroller
        anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
        contentHeight: column.height
        boundsBehavior: Flickable.StopAtBounds
        onMovementStarted: { root.manual = true; back.stop(); glide.stop(); }
        onMovementEnded: back.restart()
        NumberAnimation { id: glide; target: scroller; property: "contentY"; duration: 350; easing.type: Easing.OutCubic }
        Column {
            id: column
            width: parent.width
            // the first and the last line can stand in the middle too
            topPadding: root.follows ? scroller.height / 2 : 16
            bottomPadding: root.follows ? scroller.height / 2 : 16
            onHeightChanged: Qt.callLater(root.follow, false)
            Repeater {
                id: rows
                model: root.lines
                Label {
                    id: line
                    required property var modelData
                    required property int index
                    readonly property bool on: index === root.current
                    width: column.width
                    topPadding: 5; bottomPadding: 5
                    text: modelData.text || (root.view === "synced" ? "♪" : " ")
                    size: root.view === "synced" ? 16 : 14
                    font.bold: root.view === "synced"
                    wrapMode: Text.Wrap; elide: Text.ElideNone
                    horizontalAlignment: Text.AlignHCenter
                    color: on ? Theme.primary : root.follows ? Theme.alpha(Theme.text, 0.45) : Theme.text
                    Behavior on color { ColorAnimation { duration: Theme.slow } }
                    MouseArea {
                        anchors.fill: parent
                        enabled: root.view === "synced" && Media.timed && (root.player?.canSeek ?? false)
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: { back.stop(); root.manual = false; Media.seek(line.modelData.t); root.follow(true); }
                    }
                }
            }
        }
    }

    Column {
        visible: root.lines.length === 0
        anchors.centerIn: parent
        width: parent.width - 32
        spacing: 10
        Icon { visible: root.view === "instrumental"; anchors.horizontalCenter: parent.horizontalCenter; text: "󰝚"; size: 44; color: Theme.muted }
        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
            color: Theme.muted
            text: root.view === "loading" ? "Looking for lyrics…" : root.view === "instrumental" ? "Instrumental"
                : root.view === "error" ? "Could not reach lrclib.net." : !Media.title ? "Nothing playing" : "No lyrics found."
        }
        Button { visible: root.view === "error"; anchors.horizontalCenter: parent.horizontalCenter; text: "Try again"; size: 13; onClicked: { root.answer = null; root.ask(); } }
    }
}
