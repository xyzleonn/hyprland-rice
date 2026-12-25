import json, os, shutil, subprocess, tempfile, unittest
from pathlib import Path

CONF = Path.home() / ".config"
FAKES = {"sudo": 'exec "$@"', "pacman": 'echo "pacman $*" >> "$HOME/calls"', "systemctl": 'echo "systemctl $*" >> "$HOME/calls"',
    "getent": "echo greeter", "notify-send": ":", "hyprctl": ":", "gsettings": ":", "agy": ":", "yay": ":"}


class Setup(unittest.TestCase):
    """Runs the real script in an empty home, with everything that needs root replaced."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name)
        self.etc, drm = self.home / "etc", self.home / "drm"
        (self.home / "bin").mkdir()
        for name, body in FAKES.items():
            f = self.home / "bin" / name
            f.write_text(f"#!/bin/sh\n{body}\n")
            f.chmod(0o755)
        (self.etc / "greetd").mkdir(parents=True)
        (self.etc / "greetd/config.toml").write_text("old")
        (self.etc / "locale.conf").write_text("LANG=fr_FR.UTF-8\n")
        (self.etc / "X11/xorg.conf.d").mkdir(parents=True)
        (self.etc / "X11/xorg.conf.d/00-keyboard.conf").write_text('Section "InputClass"\n        Option "XkbLayout" "fr"\n        Option "XkbVariant" "azerty"\nEndSection\n')
        for name, state, mode in (("card1-DP-1", "connected", "2560x1440"), ("card1-DP-2", "connected", "1920x1080"), ("card1-HDMI-A-1", "disconnected", "")):
            (drm / name).mkdir(parents=True)
            (drm / name / "status").write_text(state + "\n")
            (drm / name / "modes").write_text(mode + "\n")
        shutil.copytree(CONF / "hypr", self.home / ".config/hypr", ignore=shutil.ignore_patterns("*.conf", "colors.lua", ".hyprlock*"))
        shutil.copytree(CONF / "matugen", self.home / ".config/matugen")
        shutil.copytree(CONF / "rice", self.home / ".config/rice", ignore=shutil.ignore_patterns("settings.json", "profiles", "boot", "tests"))
        (self.home / ".config/foot").mkdir()
        self.walls = self.home / "Pictures/Wallpapers"
        self.walls.mkdir(parents=True)
        subprocess.run(["magick", "-size", "64x64", "gradient:orange-purple", str(self.walls / "a.png")], check=True)
        self.env = {"HOME": str(self.home), "PATH": f"{self.home}/bin:/usr/bin", "USER": os.environ.get("USER", "x"), "LANG": "C.UTF-8",
            "RICE_ETC_DIR": str(self.etc), "RICE_DRM_DIR": str(drm), "RICE_GREETER_DIR": str(self.home / "login")}

    def run_setup(self):
        r = subprocess.run([str(self.home / ".config/rice/setup")], env=self.env, capture_output=True, text=True, stdin=subprocess.DEVNULL)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        return r.stdout

    def read(self, path):
        return json.loads((self.home / path).read_text())

    def test_fresh_and_again(self):
        self.run_setup()
        conf = self.home / ".config"
        s = self.read(".config/rice/settings.json")
        self.assertEqual((s["primary"], s["wallpapers"]), ("DP-1", {"DP-1": str(self.walls / "a.png")}))
        for made in ("hypr/hyprlock.conf", "hypr/hypridle.conf", "hypr/xdph.conf", "hypr/colors.lua", "foot/colors.ini", "gtk-3.0/colors.css"):
            self.assertTrue((conf / made).stat().st_size, made)
        self.assertEqual((conf / "gtk-3.0/gtk.css").read_text(), '@import "colors.css";\n')
        self.assertEqual({p.name for p in (self.etc / "greetd/rice").iterdir()}, {"shell.qml", "hyprland.lua", "settings.lua", "monitors.lua", "start"})
        self.assertEqual({p.name for p in (self.home / "login").iterdir()}, {"colors.json", "settings.json", "wallpaper"})
        self.assertEqual((self.etc / "greetd/config.toml.before-rice").read_text(), "old")
        self.assertEqual((s["layout"], s["variant"]), ("fr", "azerty"))
        self.assertEqual((self.etc / "locale.conf").read_text(), "LANG=fr_FR.UTF-8\n")
        self.assertIn("enable greetd.service", (self.home / "calls").read_text())
        self.assertIn("ai-usage statusline", self.read(".gemini/antigravity-cli/settings.json")["statusLine"]["command"])
        self.assertFalse((self.home / ".claude").exists())
        self.assertIn("\nExec=qs ipc call ui notes\n", (self.home / ".local/share/applications/rice-notes.desktop").read_text())

        # again: own choices stay
        (conf / "rice/settings.json").write_text(json.dumps(s | {"gaps": 11}))
        (self.home / ".claude").mkdir()
        (self.home / ".claude/settings.json").write_text('{"theme": "dark", "statusLine": {"type": "command", "command": "mine"}}')
        self.assertIn("Left as it is", self.run_setup())
        self.assertEqual(self.read(".config/rice/settings.json")["gaps"], 11)
        self.assertEqual(self.read(".claude/settings.json")["statusLine"]["command"], "mine")
        self.assertEqual((conf / "gtk-3.0/gtk.css").read_text().count("@import"), 1)
        self.assertEqual((self.etc / "greetd/config.toml.before-rice").read_text(), "old")

    def test_keeps_claude_settings(self):
        (self.home / ".claude").mkdir()
        (self.home / ".claude/settings.json").write_text('{"theme": "dark"}')
        self.run_setup()
        s = self.read(".claude/settings.json")
        self.assertEqual((s["theme"], "statusLine" in s), ("dark", True))


if __name__ == "__main__":
    unittest.main()
