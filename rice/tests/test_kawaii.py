import json, os, re, shutil, subprocess, tempfile, unittest
from pathlib import Path

CONF = Path(__file__).resolve().parents[2]
PAGE = """import Quickshell
import QtQuick
ShellRoot {
    readonly property bool early: Config.ready // loads the settings before the first step
    function say(n) { console.log("SAY" + JSON.stringify([n, [Wall.of("").split("/").pop(), Wall.of("B").split("/").pop(), Theme.xp, Theme.barBottom, Config.s.themeWallpaper]]) + "END"); }
    Timer { interval: 600; running: true; onTriggered: {
        say("plain");
        Config.setAll({ theme: "kawaii-xp" }); then.start(); } }
    Timer { id: then; interval: 300; onTriggered: {
        say("on");
        Config.setAll({ themeWallpaper: true }); say("picture");
        Config.setAll({ theme: "" }); last.start(); } }
    Timer { id: last; interval: 300; onTriggered: {
        say("off");
        Config.setAll({ theme: "kawaii-xp" }); pick.start(); } }
    Timer { id: pick; interval: 300; onTriggered: { Wall.set("/w/new.png", ""); say("picked"); Config.flush(); Qt.quit(); } }
}
"""


class Kawaii(unittest.TestCase):
    """The theme changes nothing for good: switched off, bar and wallpaper are the old ones."""

    def test_on_and_off(self):
        # the only screen of this run has no name
        mine = {"wallpapers": {"": "/w/a.png", "B": "/w/b.png"}, "barBottom": True}
        with tempfile.TemporaryDirectory() as tmp:
            conf = Path(tmp) / ".config"
            shutil.copytree(CONF / "quickshell", conf / "quickshell")
            for d in ("rice/themes", "rice/wallpapers"):
                shutil.copytree(CONF / d, conf / d)
            (conf / "hypr/scripts").mkdir(parents=True)  # without scripts nothing outside is touched
            (conf / "rice/settings.json").write_text(json.dumps(mine))
            (conf / "quickshell/test.qml").write_text(PAGE)
            env = {k: v for k, v in os.environ.items() if k != "HYPRLAND_INSTANCE_SIGNATURE"} | {"HOME": tmp, "QT_QPA_PLATFORM": "offscreen"}
            r = subprocess.run(["qs", "-p", str(conf / "quickshell/test.qml")], env=env, capture_output=True, text=True, timeout=30)
            said = dict(json.loads(x) for x in re.findall(r"SAY(.*?)END", r.stdout + r.stderr))
            kept = json.loads((conf / "rice/settings.json").read_text())
        self.assertEqual(said.get("plain"), ["a.png", "b.png", False, True, False], r.stdout + r.stderr)
        self.assertEqual(said["on"], ["a.png", "b.png", True, False, False])
        self.assertEqual(said["picture"], ["kawaii-hills.png", "kawaii-hills.png", True, False, True])
        self.assertEqual(said["off"], ["a.png", "b.png", False, True, True])
        # picking an own picture wins over the one of the theme, the other monitor keeps its own
        self.assertEqual(said["picked"], ["new.png", "b.png", True, False, False])
        self.assertEqual((kept["wallpapers"], kept["barBottom"]), ({"": "/w/new.png", "B": "/w/b.png"}, True))


if __name__ == "__main__":
    unittest.main()
