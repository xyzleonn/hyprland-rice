import json, os, re, subprocess, tempfile, unittest
from pathlib import Path

CONF = Path.home() / ".config"


def light(rgb):
    """Relative luminance as WCAG defines it, for channels from 0 to 1."""
    r, g, b = (c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


class ApplyLock(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name)
        for d in ("login", ".config/hypr", ".config/rice", ".local/state/rice"):
            (self.home / d).mkdir(parents=True)
        (self.home / ".local/state/rice/colors.json").write_text("{}")
        self.env = {**os.environ, "HOME": str(self.home), "RICE_GREETER_DIR": str(self.home / "login")}

    def lock(self, **settings):
        (self.home / ".config/rice/settings.json").write_text(json.dumps(settings))
        for name in ("apply-lock", "sync-login"):
            subprocess.run([str(CONF / "hypr/scripts" / name)], check=True, env=self.env)
        self.login = json.loads((self.home / "login/settings.json").read_text())
        return (self.home / ".config/hypr/hyprlock.conf").read_text()

    def fonts(self, conf):
        return re.findall(r"^    font_family = (.*)$", conf, re.M)

    def test_own_font_not_the_one_of_the_shell(self):
        conf = self.lock(font="JetBrainsMono Nerd Font")
        self.assertEqual(self.fonts(conf), ["Inter Medium", "Inter Display Light", "Inter Semi-Bold", "Inter"])
        self.assertEqual(self.login["font"], "Inter")

    def test_chosen_font(self):
        conf = self.lock(lockFont="Noto Sans")
        self.assertEqual(self.fonts(conf), ["Noto Sans Medium", "Noto Sans Light", "Noto Sans Semi-Bold", "Noto Sans"])
        self.assertEqual(self.login["font"], "Noto Sans")

    def test_login_screen_gets_the_look_of_the_shell(self):
        self.lock(rounding=0, border=3, dark=False)
        self.assertEqual([self.login[k] for k in ("rounding", "border", "dark")], [0, 3, False])

    def test_font_name_cannot_add_lines(self):
        conf = self.lock(lockFont="Inter\n}\nbackground { path = $(id) #")
        self.assertEqual(len(self.fonts(conf)), 4)
        self.assertNotIn("$(id)", conf)

    def test_pill_is_readable_on_white(self):
        for mode in ("dark", "light"):
            for color in ("#ffb0ca", "#f9e04b", "#1793d1", "#ffffff"):
                out = self.home / f"{mode}.conf"
                cfg = self.home / "matugen.toml"
                cfg.write_text(f'[config]\nversion_check = false\n[templates.x]\ninput_path = "{CONF}/matugen/templates/hyprlock.conf"\noutput_path = "{out}"\n')
                subprocess.run(["matugen", "-c", str(cfg), "color", "hex", color, "--mode", mode, "--quiet"], check=True, env=self.env)
                hexes = re.search(r"^\$pill = rgba\((\w{8})\)$", out.read_text(), re.M).group(1)
                *rgb, a = (int(hexes[i:i + 2], 16) / 255 for i in (0, 2, 4, 6))
                back = [c * a + 1 - a for c in rgb]  # hyprlock does not dim the picture when blur is off
                for alpha in (1, 0.85):  # dots, placeholder
                    front = [alpha + (1 - alpha) * c for c in back]
                    ratio = (light(front) + 0.05) / (light(back) + 0.05)
                    self.assertGreaterEqual(ratio, 4.5, (mode, color, alpha))
        self.assertIn("inner_color = $pill\n", self.lock())


if __name__ == "__main__":
    unittest.main()
