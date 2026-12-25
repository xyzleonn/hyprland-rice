import json, os, re, shutil, subprocess, tempfile, unittest
from pathlib import Path

CONF = Path(__file__).resolve().parents[2]
PAGE = """import Quickshell
import QtQuick
import "DockWave.js" as Wave
ShellRoot {
    id: root
    readonly property bool early: Config.ready
    function say(n, v) { console.log("SAY" + JSON.stringify([n, v]) + "END"); }
    function room() { return [UI.barRoom, UI.taskbar, Dock.sideRoom("left")]; }
    EdgeHide { id: hider; mode: "never" }
    property var bad: []
    // one after the other, as every change is written to the file and read back
    property var steps: [
        () => say("plain", [Config.s.barShape, Config.s.dockShow, room(), BarLooks.chosen(BarLooks.all[0])]),
        ...[].concat(...Array.from(BarLooks.all, look => [() => BarLooks.use(look), () => {
            for (const k of Object.keys(look.set)) if (!BarLooks.keys.includes(k) || typeof look.set[k] !== typeof Config.defaults[k]) bad.push(look.name + "." + k);
            const on = BarLooks.all.filter(l => BarLooks.chosen(l)).map(l => l.name);
            if (on.length !== 1 || on[0] !== look.name) bad.push(look.name + " is " + on);
        }])),
        () => { say("looks", bad); say("kept", [Config.s.barHeight, BarLooks.keys.filter(k => !k.startsWith("bar"))]); BarLooks.use(BarLooks.all[0]); },
        () => Config.setAll({ dockShow: true, barShape: "full" }), () => say("bottom", room()),
        () => Config.setAll({ dockSide: "left", barShape: "pills" }), () => say("left", room()),
        () => Config.setAll({ dockHide: "always" }), () => say("hidden", room()),
        () => Config.setAll({ dockHide: "never", dockSide: "bottom", theme: "kawaii-xp" }), () => say("xp", [Dock.shown, UI.taskbar]),
        // every theme remembers its own choice
        () => Dock.turn(false), () => say("xpOff", [Dock.on, Dock.taskbar, UI.taskbar]),
        () => Config.setAll({ theme: "blumenwiese" }), () => say("pixel", [Dock.on, Dock.hotbar, UI.taskbar]),
        () => Dock.turn(false), () => say("pixelOff", [Dock.on, Dock.hotbar, UI.taskbar]),
        () => Config.setAll({ theme: "laternenlicht", dockShow: true }), () => say("lantern", Dock.shown),
        () => Dock.turn(false), () => say("lanternOff", [Dock.shown, Config.s.dockShow]),
        () => Config.setAll({ theme: "blumenwiese" }), () => Dock.turn(true), () => say("pixelOn", [Dock.hotbar, UI.taskbar]),
        () => Config.setAll({ theme: "kawaii-xp" }), () => say("xpStays", Dock.on),
        () => Config.setAll({ theme: "", dockShow: true }), () => say("none", Dock.shown),
        () => Config.setAll({ barHide: "windows", barBottom: true }), () => say("above", [Dock.overBar, UI.taskbar]),
        () => {
            const lines = [false, false, true, false], rest = Wave.layout(lines, 1000, 40, 10, 1, 480);
            say("rest", [rest.start, rest.total, rest.cells.every(c => c.by === 1)]);
            // wherever the mouse is, the spot under it belongs to the same icon as before
            const off = [];
            for (let m = rest.start + 1; m < rest.start + rest.total; m += 3) {
                const l = Wave.layout(lines, 1000, 40, 10, 1.6, m), hit = (w, p) => w.cells.findIndex(c => p >= w.start + c.start - 0.01 && p <= w.start + c.start + c.size + 0.01);
                if (hit(l, m) !== hit(rest, m)) off.push(m);
            }
            say("wave", off);
            say("empty", Wave.layout([], 1000, 40, 10, 1.6, 5).total);
            hider.mode = "always"; soon.start();
        }
    ]
    Timer { interval: 60; running: root.steps.length > 0; repeat: true; onTriggered: { const [f, ...rest] = root.steps; root.steps = rest; f(); } }
    Timer { id: soon; interval: 250; onTriggered: { root.say("waits", hider.shown); later.start(); } }
    Timer { id: later; interval: 500; onTriggered: { root.say("gone", hider.shown); hider.hovered = true; root.say("back", hider.shown); Config.flush(); Qt.quit(); } }
}
"""


class BarAndDock(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with tempfile.TemporaryDirectory() as tmp:
            conf = Path(tmp) / ".config"
            shutil.copytree(CONF / "quickshell", conf / "quickshell")
            shutil.copytree(CONF / "rice/themes", conf / "rice/themes")
            (conf / "hypr/scripts").mkdir(parents=True)  # without scripts nothing outside is touched
            (conf / "rice/settings.json").write_text('{"barHeight": 40}')
            (conf / "quickshell/test.qml").write_text(PAGE)
            env = {k: v for k, v in os.environ.items() if k != "HYPRLAND_INSTANCE_SIGNATURE"} | {"HOME": tmp, "QT_QPA_PLATFORM": "offscreen"}
            r = subprocess.run(["qs", "-p", str(conf / "quickshell/test.qml")], env=env, capture_output=True, text=True, timeout=30)
        cls.out = r.stdout + r.stderr
        cls.said = dict(json.loads(x) for x in re.findall(r"SAY(.*?)END", cls.out))

    def test_nothing_changes_by_itself(self):
        self.assertEqual(self.said.get("plain"), ["pills", False, [60, 0, 24], True], self.out)

    def test_looks(self):
        self.assertEqual(self.said.get("looks"), [], self.out)
        # size and place are the user's own, and the dock is only up to its page
        self.assertEqual(self.said["kept"], [40, []])

    def test_room_on_the_screen(self):
        self.assertEqual(self.said.get("bottom"), [48, 72, 24], self.out)
        self.assertEqual(self.said["left"], [60, 0, 96])
        self.assertEqual(self.said["hidden"], [60, 0, 24])
        self.assertEqual(self.said["xp"], [False, 40])
        self.assertEqual(self.said["above"], [True, 124])

    def test_every_theme_has_its_own_switch(self):
        want = {"xpOff": [False, False, 0], "pixel": [True, True, 88], "pixelOff": [False, False, 0], "lantern": True,
                "lanternOff": [False, True], "pixelOn": [True, 88], "xpStays": False, "none": True}
        self.assertEqual({k: self.said.get(k) for k in want}, want, self.out)

    def test_wave_of_the_dock(self):
        self.assertEqual(self.said.get("rest"), [415.5, 169, True], self.out)
        self.assertEqual(self.said["wave"], [])
        self.assertEqual(self.said["empty"], 0)

    def test_hiding_waits_a_moment(self):
        self.assertEqual([self.said.get(k) for k in ("waits", "gone", "back")], [True, False, True], self.out)


class Settings(unittest.TestCase):
    def test_defaults_match(self):
        """the list for "Reset" and the values the shell starts with"""
        text = (CONF / "quickshell/Config.qml").read_text()
        block = text[text.index("defaults: ({"):text.index("// keywords of the launcher")]
        fresh = dict(re.findall(r"property (?:string|int|bool|real) (\w+): (\"[^\"]*\"|[\w.-]+)", text[text.index("JsonAdapter"):]))
        keys = [k for k in fresh if re.match(r"(bar|dock)[A-Z]|(borderStyle|windowShadow|dimInactive|windowAnim|spaceAnim|toastPlace)$", k)]
        self.assertGreater(len(keys), 35)
        for k in keys:
            self.assertIn(f"{k}: {fresh[k]}", block)

    def test_reset_knows_every_key(self):
        pages = (CONF / "quickshell/Pages.qml").read_text()
        for page in ("BarPage", "DockPage", "Appearance", "Notifications"):
            text = (CONF / f"quickshell/pages/{page}.qml").read_text()
            entry = next(p for p in pages.split("{ name:") if f'file: "{page}"' in p)
            for k in set(re.findall(r'key: "(\w+)"|Config\.set\("(\w+)"', text)):
                self.assertIn(f'"{k[0] or k[1]}"', entry, page)


if __name__ == "__main__":
    unittest.main()
