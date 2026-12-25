import json, os, re, shutil, subprocess, tempfile, unittest
from pathlib import Path

CONF = Path(__file__).resolve().parents[2]
SHELL = CONF / "quickshell"
# what is typed: page and title that have to be first
FIRST = {
    "blur": ("Lock & screen off", "Blur"), "akzentfarbe": ("Appearance", "Accent color"), "akzentfabe": ("Appearance", "Accent color"),
    "schatten": ("Appearance", "Shadow"), "bildschirm drehen": ("Displays", "Rotation"), "Leiste Höhe": ("Bar", "Height"), "leiste hoehe": ("Bar", "Height"),
    "maus beschleunigung": ("Keyboard & mouse", "No mouse acceleration"), "anmation speed": ("Appearance", "Animation speed"), "uhr sekunden": ("Bar", "Seconds"),
    "how to change the font": ("Appearance", "Font"), "dok": ("Dock", None), "katze": ("Bar", "Pet"), "wlan": ("Network", None), "bar": ("Bar", "Bar"),
}
PAGE = """import Quickshell
import QtQuick
ShellRoot {
    Timer {
        interval: 100; running: true
        onTriggered: {
            const out = { first: {}, none: SettingsSearch.find("xyzq").length, all: SettingsSearch.all.map(e => [e.page, e.section ?? "", e.title]) };
            for (const q of WORDS) { const r = SettingsSearch.find(q)[0]?.entry; out.first[q] = r ? [r.page, r.title] : null; }
            console.log("SAY" + JSON.stringify(out) + "END");
            Qt.quit();
        }
    }
}
"""


class SettingsSearch(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with tempfile.TemporaryDirectory() as tmp:
            conf = Path(tmp) / ".config"
            shutil.copytree(SHELL, conf / "quickshell")
            (conf / "hypr/scripts").mkdir(parents=True)
            (conf / "quickshell/test.qml").write_text(PAGE.replace("WORDS", json.dumps(list(FIRST), ensure_ascii=False)))
            env = {k: v for k, v in os.environ.items() if k != "HYPRLAND_INSTANCE_SIGNATURE"} | {"HOME": tmp, "QT_QPA_PLATFORM": "offscreen"}
            r = subprocess.run(["qs", "-p", str(conf / "quickshell/test.qml")], env=env, capture_output=True, text=True, timeout=30)
        cls.out = r.stdout + r.stderr
        found = re.search(r"SAY(.*?)END", cls.out)
        cls.said = json.loads(found[1]) if found else {}

    def test_what_comes_first(self):
        for typed, (page, title) in FIRST.items():
            with self.subTest(typed):
                got = self.said.get("first", {}).get(typed) or [None, None]
                self.assertEqual((got[0], got[1] if title else None), (page, title), self.out[-800:])

    def test_nonsense_finds_nothing(self):
        self.assertEqual(self.said.get("none"), 0, self.out)

    def test_every_setting_is_known(self):
        known = {(p, t) for p, _, t in self.said["all"]}
        for name, file in re.findall(r'name: "([^"]+)", icon: "[^"]*", file: "(\w+)"', (SHELL / "Pages.qml").read_text()):
            for title in re.findall(r'\b(?:Section|Setting\w*) \{\s*(?:visible: [^;\n]*; )?title: "([^"]+)"', (SHELL / f"pages/{file}.qml").read_text()):
                self.assertIn((name, title), known)

    def test_sections_of_a_page_have_their_own_names(self):
        """what is folded is remembered by page and title"""
        for file in (SHELL / "pages").glob("*.qml"):
            titles = re.findall(r'Section \{\n(?: +id: \w+\n)? +title: "([^"]+)"', file.read_text())
            self.assertEqual(len(titles), len(set(titles)), file.name)


if __name__ == "__main__":
    unittest.main()
