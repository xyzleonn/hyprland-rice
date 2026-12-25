import json, os, re, shutil, subprocess, sys, tempfile, unittest
from pathlib import Path

CONF = Path(__file__).resolve().parents[2]
IFACE = "org.mpris.MediaPlayer2"
NODE = f"""<node><interface name="{IFACE}"><method name="Raise"/><method name="Quit"/>
<property name="Identity" type="s" access="read"/><property name="CanRaise" type="b" access="read"/><property name="CanQuit" type="b" access="read"/>
<property name="HasTrackList" type="b" access="read"/><property name="SupportedUriSchemes" type="as" access="read"/><property name="SupportedMimeTypes" type="as" access="read"/>
</interface><interface name="{IFACE}.Player">
<method name="Next"/><method name="Previous"/><method name="Play"/><method name="Pause"/><method name="PlayPause"/><method name="Stop"/>
<method name="Seek"><arg type="x" direction="in"/></method><method name="SetPosition"><arg type="o" direction="in"/><arg type="x" direction="in"/></method>
<signal name="Seeked"><arg type="x"/></signal>
<property name="PlaybackStatus" type="s" access="read"/><property name="Metadata" type="a{{sv}}" access="read"/><property name="Position" type="x" access="read"/>
<property name="Rate" type="d" access="read"/><property name="MinimumRate" type="d" access="read"/><property name="MaximumRate" type="d" access="read"/>
<property name="CanGoNext" type="b" access="read"/><property name="CanGoPrevious" type="b" access="read"/><property name="CanPlay" type="b" access="read"/>
<property name="CanPause" type="b" access="read"/><property name="CanSeek" type="b" access="read"/><property name="CanControl" type="b" access="read"/>
%s</interface></node>"""
EXTRA = '<property name="Volume" type="d" access="readwrite"/><property name="Shuffle" type="b" access="readwrite"/><property name="LoopStatus" type="s" access="readwrite"/>'


def players(cover):
    """Two pretend players: One plays and can do everything, Two is paused and can do little."""
    from gi.repository import Gio, GLib
    V = GLib.Variant
    buses = []

    def start(name, status, extra, length):
        # one connection each, as both use the same path
        bus = Gio.DBusConnection.new_for_address_sync(os.environ["DBUS_SESSION_BUS_ADDRESS"],
            Gio.DBusConnectionFlags.AUTHENTICATION_CLIENT | Gio.DBusConnectionFlags.MESSAGE_BUS_CONNECTION, None, None)
        buses.append(bus)
        meta = {"mpris:trackid": V("o", "/t/1"), "xesam:title": V("s", "Song " + name), "xesam:artist": V("as", ["Artist " + name]), "xesam:album": V("s", "Album")}
        if length:
            meta |= {"mpris:length": V("x", length * 1000000), "mpris:artUrl": V("s", cover)}
        yes = V("b", True)
        p = {"Identity": V("s", name), "CanRaise": V("b", False), "CanQuit": V("b", False), "HasTrackList": V("b", False), "SupportedUriSchemes": V("as", []), "SupportedMimeTypes": V("as", []),
            "PlaybackStatus": V("s", status), "Metadata": V("a{sv}", meta), "Position": V("x", 60000000), "Rate": V("d", 1), "MinimumRate": V("d", 1), "MaximumRate": V("d", 1),
            "CanGoNext": yes, "CanGoPrevious": yes, "CanPlay": yes, "CanPause": yes, "CanSeek": V("b", bool(length)), "CanControl": yes,
            "Volume": V("d", 0.5), "Shuffle": V("b", False), "LoopStatus": V("s", "None")}
        path = "/org/mpris/MediaPlayer2"

        def put(key, value):
            p[key] = value
            bus.emit_signal(None, path, "org.freedesktop.DBus.Properties", "PropertiesChanged", V("(sa{sv}as)", (IFACE + ".Player", {key: value}, [])))

        def call(_c, _s, _p, _i, method, args, answer):
            if method in ("Play", "Pause", "PlayPause"):
                playing = method == "Play" or method == "PlayPause" and p["PlaybackStatus"].unpack() != "Playing"
                put("PlaybackStatus", V("s", "Playing" if playing else "Paused"))
            if method == "SetPosition":
                p["Position"] = V("x", args.unpack()[1])
                bus.emit_signal(None, path, IFACE + ".Player", "Seeked", V("(x)", (args.unpack()[1],)))
            answer.return_value(None)

        def write(_c, _s, _p, _i, key, value):
            put(key, value)
            return True

        for i in Gio.DBusNodeInfo.new_for_xml(NODE % extra).interfaces:
            bus.register_object(path, i, call, lambda _c, _s, _p, _i, key: p[key], write)
        Gio.bus_own_name_on_connection(bus, f"{IFACE}.{name}", 0, None, None)

    start("One", "Playing", EXTRA, 3725)
    start("Two", "Paused", "", 0)
    print("ready", flush=True)
    GLib.MainLoop().run()


PAGE = """import Quickshell
import Quickshell.Services.Mpris
import QtQuick
ShellRoot {
    FloatingWindow { id: win
        implicitWidth: 372; implicitHeight: 720; color: Theme.surface
        Item { id: all; anchors.fill: parent; Rectangle { anchors.fill: parent; color: Theme.surface }
            Loader { id: panel; x: 16; y: 16; width: 340; source: "panels/Player.qml" } }
        function say(n, v) { console.log("SAY" + JSON.stringify([n, v]) + "END"); }
        property var steps: [
            () => { say("names", Media.players.map(p => p.identity).sort()); say("first", Media.title); say("time", [Media.time(Media.length), Media.time(65), Media.time(-1)]);
                Media.seek(120); Media.player.volume = 0.25; Media.player.shuffle = true; Media.turnLoop(); },
            () => { say("changed", [Math.round(Media.position / 10) * 10, Media.player.volume, Media.player.shuffle, Media.player.loopState === MprisLoopState.Playlist]); Media.turnLoop(); },
            () => { say("song", Media.player.loopState === MprisLoopState.Track); Media.turnLoop(); },
            () => { say("off", Media.player.loopState === MprisLoopState.None); UI.panel = "player"; Media.chosen = "org.mpris.MediaPlayer2.Two"; say("picked", [Media.title, Media.timed, Media.position]); },
            () => { UI.panel = ""; say("gives way", Media.title); Media.player.togglePlaying(); },
            () => { say("both paused", Media.title); Media.chosen = "gone"; Media.chosen = "org.mpris.MediaPlayer2.One"; say("still one", Media.title !== ""); },
            () => all.grabToImage(r => { if (Quickshell.env("SHOT")) r.saveToFile(Quickshell.env("SHOT")); panel.source = ""; }),
            () => { say("viewers", Media.viewers); Qt.quit(); }
        ]
        Timer { interval: 700; running: true; repeat: true; property int at: 0; onTriggered: win.steps[at++]() }
    }
}
"""


class MediaTest(unittest.TestCase):
    def test_players(self):
        with tempfile.TemporaryDirectory() as tmp:
            conf = Path(tmp) / ".config"
            shutil.copytree(CONF / "quickshell", conf / "quickshell")
            (conf / "rice").mkdir()
            (conf / "rice/settings.json").write_text("{}")
            (conf / "quickshell/test.qml").write_text(PAGE)
            # An own bus and runtime folder, so the real players are left alone. It has no service folders, so it starts nothing.
            (Path(tmp) / "bus.conf").write_text('<busconfig><type>session</type><listen>unix:tmpdir=/tmp</listen><policy context="default"><allow send_destination="*" eavesdrop="true"/><allow eavesdrop="true"/><allow own="*"/></policy></busconfig>')
            (Path(tmp) / "run").mkdir(mode=0o700)
            run = f'"{sys.executable}" -B "{__file__}" players "$1" & sleep 0.6; qs -p "$2"; kill $!'
            env = {**os.environ, "HOME": tmp, "QT_QPA_PLATFORM": "offscreen", "XDG_RUNTIME_DIR": f"{tmp}/run", "GIO_USE_VFS": "local"}
            r = subprocess.run(["dbus-run-session", f"--config-file={tmp}/bus.conf", "--", "sh", "-c", run, "sh", os.environ.get("COVER", ""), str(conf / "quickshell/test.qml")], env=env, capture_output=True, text=True, timeout=40)
        said = dict(json.loads(x) for x in re.findall(r"SAY(.*?)END", r.stdout + r.stderr))
        self.assertEqual(said, {
            "names": ["One", "Two"], "first": "Song One", "time": ["1:02:05", "1:05", "0:00"],
            "changed": [120, 0.25, True, True], "song": True, "off": True,
            "picked": ["Song Two", False, 0], "gives way": "Song One", "both paused": "Song Two", "still one": True,
            "viewers": 0,
        }, r.stdout + r.stderr)
        self.assertNotIn("TypeError", r.stdout + r.stderr)


if __name__ == "__main__":
    if sys.argv[1:2] == ["players"]:
        players(sys.argv[2])
    unittest.main()
