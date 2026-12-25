import json, os, re, shutil, subprocess, tempfile, unittest
from pathlib import Path

CONF = Path(__file__).resolve().parents[2]
PAGE = """import Quickshell
import QtQuick
import QtTest
ShellRoot {
    FloatingWindow { id: win
        implicitWidth: 1296; implicitHeight: 1000
        Desktop { id: d; anchors.fill: parent; screenName: "T" }
        TestCase { id: t; when: false; name: "x" }
        function say(n, v) { console.log("SAY" + JSON.stringify([n, v]) + "END"); }
        function at(id) { const w = Widgets.get(id); return [w.x, w.y]; }
        Timer { interval: 800; running: true; onTriggered: {
            win.say("shown", Widgets.ids("T"));
            t.mouseDrag(d, 100, 100, 300, 300); win.say("locked", win.at("a"));
            t.mouseClick(d, 600, 900, Qt.RightButton); t.mouseClick(d, 660, 855); win.say("menu", Widgets.editing);
            t.mouseDrag(d, 100, 100, 3000, 3000); win.say("corner", win.at("a"));
            Widgets.add("clock", "T"); win.say("added", Widgets.ids("T").length);
            Widgets.remove("a"); win.say("removed", Widgets.get("a"));
            const at = (...a) => { const p = UI.beside(...a, 2560, 1440); return [p.x, p.y]; };
            win.say("beside", [at(Qt.rect(1500, 8, 200, 34), 372, 600), at(Qt.rect(2400, 8, 100, 34), 372, 600), at(Qt.rect(30, 1300, 320, 120), 372, 600), at(Qt.rect(1000, 600, 100, 100), 372, 1300)]);
            Config.flush(); Qt.quit();
        } }
    }
}
"""
START = [{"id": "z", "kind": "future", "screen": "T"}, {"id": "a", "kind": "clock", "screen": "T", "x": 0, "y": 0},
    {"id": "o", "kind": "music", "screen": "GONE", "x": 0, "y": 0}, {"kind": "clock", "screen": "T"}, 5]


class Widgets(unittest.TestCase):
    """Runs the real parts of the shell without a screen."""

    def test_desktop(self):
        with tempfile.TemporaryDirectory() as tmp:
            conf = Path(tmp) / ".config"
            shutil.copytree(CONF / "quickshell", conf / "quickshell")
            shutil.copytree(CONF / "hypr/scripts", conf / "hypr/scripts", ignore=shutil.ignore_patterns("__pycache__"))
            (conf / "rice").mkdir()
            (conf / "rice/settings.json").write_text(json.dumps({"widgets": START}))
            (conf / "quickshell/test.qml").write_text(PAGE)
            env = {**os.environ, "HOME": tmp, "QT_QPA_PLATFORM": "offscreen"}
            r = subprocess.run(["qs", "-p", str(conf / "quickshell/test.qml")], env=env, capture_output=True, text=True, timeout=30)
            said = dict(json.loads(x) for x in re.findall(r"SAY(.*?)END", r.stdout + r.stderr))
            kept = json.loads((conf / "rice/settings.json").read_text())["widgets"]
        self.assertEqual(said.get("shown"), ["a"], r.stdout + r.stderr)  # read from the file, bad ones skipped
        self.assertEqual(said["locked"], [0, 0])
        self.assertEqual(said["menu"], "T")
        self.assertEqual(said["corner"], [1, 1])
        self.assertEqual(said["added"], 2)
        self.assertIsNone(said["removed"])
        # below the bar, kept on the screen, above when there is no room, and as close as it gets
        self.assertEqual(said["beside"], [[1414, 50], [2176, 50], [12, 692], [864, 128]])
        self.assertEqual([w for w in kept if w in START], [START[0], *START[2:]])  # the unknown stay in the file

    def test_every_kind_has_its_file(self):
        kinds = re.findall(r"^        (\w+): \{ name:", (CONF / "quickshell/Widgets.qml").read_text(), re.M)
        self.assertEqual({k.capitalize() + "Widget.qml" for k in kinds}, {f.name for f in (CONF / "quickshell/widgets").iterdir()})


if __name__ == "__main__":
    unittest.main()
