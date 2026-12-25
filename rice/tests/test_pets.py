import json, re, sys, unittest
from importlib.machinery import SourceFileLoader
from importlib.util import module_from_spec, spec_from_loader
from pathlib import Path

CONFIG = Path.home() / ".config"
SHELL = CONFIG / "quickshell"
loader = SourceFileLoader("draw_pets", str(CONFIG / "hypr/scripts/draw-pets"))
draw = module_from_spec(spec_from_loader("draw_pets", loader))
sys.modules["draw_pets"] = draw  # its worker processes look it up by name
loader.exec_module(draw)
KINDS = re.findall(r'(\w+): \{ name: "\w+", files: "([\w/-]+)", frames: (\d+) \}', (SHELL / "Pets.qml").read_text())


class Pets(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.pictures = draw.pictures()

    def test_files_are_up_to_date(self):
        self.assertEqual({f.name for f in (SHELL / "pets").iterdir()}, set(self.pictures))
        for name, alpha in self.pictures.items():
            with self.subTest(picture=name):
                self.assertTrue((SHELL / "pets" / name).read_bytes() == draw.png(alpha), "run hypr/scripts/draw-pets")

    def test_every_pet_has_its_pictures(self):
        self.assertEqual({kind for kind, _, _ in KINDS}, {"cat", "rabbit", "dino"})
        for kind, files, frames in KINDS:
            names = [f"{files}{i}.png" for i in range(int(frames))] + [f"pets/{kind}-nap-{i}.png" for i in range(2)]
            for name in names:
                with self.subTest(picture=name):
                    png = (SHELL / name).read_bytes()
                    self.assertEqual((int.from_bytes(png[16:20]), int.from_bytes(png[20:24])), (56 * draw.SCALE, 36 * draw.SCALE))

    def test_nothing_is_cut_off_at_the_sides(self):
        for name, alpha in self.pictures.items():
            if name.startswith("cat-run"):
                continue  # in the original the tail already touches the side
            with self.subTest(picture=name):
                self.assertLess(max(max(row[0], row[-1]) for row in alpha), 200)

    def test_every_step_moves(self):
        for kind in draw.RUN:
            steps = [str(a) for name, a in self.pictures.items() if name.startswith(kind + "-run")]
            with self.subTest(pet=kind):
                self.assertEqual(len(set(steps)), draw.STEPS)

    def test_original_keeps_its_license(self):
        self.assertTrue((SHELL / "runcat/LICENSE").exists())

    def test_defaults_match(self):
        text = (SHELL / "Config.qml").read_text()
        keys = dict(re.findall(r"property \w+ (pet\w+): (.+)", text))
        self.assertIn(json.loads(keys["petKind"]), [kind for kind, _, _ in KINDS])
        for key, value in keys.items():
            self.assertIn(f"{key}: {value}", text.split("readonly property bool ready")[0])


if __name__ == "__main__":
    unittest.main()
