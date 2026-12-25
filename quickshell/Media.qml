pragma Singleton
import Quickshell
import Quickshell.Services.Mpris
import QtQuick

// What plays right now. Bar, dashboard, lock screen, widget and the player panel all show `player`.
Singleton {
    id: root
    // playerctld only repeats the others
    readonly property var players: Mpris.players.values.filter(p => !p.dbusName.endsWith(".playerctld"))
    // Picked in the panel. It gives way when it is paused and another one plays, but not while the panel is open.
    property string chosen: ""
    readonly property var player: {
        const mine = players.find(p => p.dbusName === chosen), playing = players.find(p => p.isPlaying);
        return mine && (mine.isPlaying || !playing || UI.panel === "player") ? mine : playing ?? players.find(p => p.trackTitle) ?? null;
    }
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""

    readonly property bool timed: (player?.lengthSupported ?? false) && (player?.positionSupported ?? false) && player.length > 0
    readonly property real length: timed ? player.length : 0
    readonly property real position: timed ? Math.max(0, Math.min(length, player.position)) : 0
    // Players do not tell their position by themselves, so ask while someone looks at it.
    property int viewers: 0
    Timer { interval: 500; repeat: true; running: root.viewers > 0 && root.timed && root.player.isPlaying; onTriggered: root.player.positionChanged() }

    function seek(seconds) { if (timed && player.canSeek) player.position = Math.max(0, Math.min(length, seconds)); }
    function time(seconds) {
        const s = Math.max(0, Math.floor(seconds)), two = n => String(n).padStart(2, "0");
        return s >= 3600 ? `${Math.floor(s / 3600)}:${two(Math.floor(s / 60) % 60)}:${two(s % 60)}` : `${Math.floor(s / 60)}:${two(s % 60)}`;
    }
    // off, the whole list, this song
    function turnLoop() {
        if (!player?.loopSupported) return;
        player.loopState = player.loopState === MprisLoopState.None ? MprisLoopState.Playlist : player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None;
    }
}
