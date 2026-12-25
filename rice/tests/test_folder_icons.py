import importlib.machinery, importlib.util, json, os, subprocess, tempfile, unittest
from pathlib import Path

SCRIPT = Path.home() / ".config/hypr/scripts/folder-icons"
loader = importlib.machinery.SourceFileLoader("folder_icons", str(SCRIPT))
icons = importlib.util.module_from_spec(importlib.util.spec_from_loader("folder_icons", loader))
loader.exec_module(icons)


class FolderIcons(unittest.TestCase):
    def test_closest(self):
        for color, name in {"#ffb0ca": "pink", "#5294e2": "blue", "#ffb4ab": "red", "#a6e3a1": "green", "#f9a825": "yellow",
                "#c8c6c5": "grey", "#1793d1": "blue"}.items():
            self.assertEqual(icons.closest(color), name, color)

    def run_script(self, home, primary, dark=True):
        for f, v in ((".local/state/rice/colors.json", {"primary": primary}), (".config/rice/settings.json", {"dark": dark})):
            (home / f).parent.mkdir(parents=True, exist_ok=True)
            (home / f).write_text(json.dumps(v))
        env = {k: v for k, v in os.environ.items() if k != "WAYLAND_DISPLAY"} | {"HOME": str(home)}
        subprocess.run([str(SCRIPT)], check=True, env=env, stdout=subprocess.DEVNULL)

    def test_theme(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            self.run_script(home, "#ffb0ca")
            theme = home / ".local/share/icons/Rice"
            places = theme / "64x64/places"
            self.assertEqual((places / "folder.svg").resolve().name, "folder-pink.svg")
            self.assertEqual((places / "user-home.svg").resolve().name, "user-pink-home.svg")
            self.assertTrue(all(i.exists() for i in theme.rglob("*.svg")))
            # some names reach the blue folder over a second link
            source = Path("/usr/share/icons/Papirus-Dark/64x64/places")
            blue = {i.name for i in source.iterdir() if i.is_symlink() and i.resolve().name.startswith(("folder-blue-", "folder-blue."))}
            self.assertEqual(blue - {i.name for i in places.iterdir()}, set())
            self.assertIn("Inherits=Papirus-Dark,hicolor", (theme / "index.theme").read_text())
            self.run_script(home, "#a6e3a1", dark=False)
            self.assertEqual((places / "folder.svg").resolve().name, "folder-green.svg")
            self.assertIn("Inherits=Papirus-Light", (theme / "index.theme").read_text())
            self.assertEqual([p.name for p in theme.parent.iterdir()], ["Rice"])


if __name__ == "__main__":
    unittest.main()
