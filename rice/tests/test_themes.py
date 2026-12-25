import json, os, re, shutil, subprocess, tempfile, unittest
from pathlib import Path

CONF = Path(__file__).resolve().parents[2]
KINDS = {"rounding": int, "gaps": int, "border": int, "opacity": int, "blur": bool, "font": str, "accent": str, "colorStyle": str, "barBottom": bool, "dark": bool, "workspaceStyle": str}
COLORS = {"surface", "raised", "high", "text", "muted", "outline", "primary", "ink", "secondary", "tertiary", "error"}


class Themes(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name)
        self.rice = self.home / ".config/rice"
        (self.rice / "themes").mkdir(parents=True)
        self.env = {**os.environ, "HOME": str(self.home)}

    def theme(self, text):
        (self.rice / "themes/t.json").write_text(text if isinstance(text, str) else json.dumps(text))

    def look(self, *args, **settings):
        (self.rice / "settings.json").write_text(json.dumps(settings))
        r = subprocess.run([str(CONF / "hypr/scripts/look"), *args], env=self.env, capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)
        return json.loads(r.stdout)

    def hypr(self, **settings):
        (self.rice / "settings.json").write_text(json.dumps(settings))
        code = f's = dofile("{CONF}/hypr/settings.lua") print(s.rounding, s.gaps, s.border, s.opacity, s.blur, s.xp, s.pixel)'
        return subprocess.run(["lua", "-e", code], env=self.env, capture_output=True, text=True, check=True).stdout.split()

    def test_theme_lies_on_top(self):
        self.theme({"settings": {"rounding": 4, "blur": False, "accent": "#112233"}})
        mine = dict(theme="t", rounding=20, gaps=7, border=2, opacity=80, blur=True)
        self.assertEqual(self.look(**mine), mine | {"rounding": 4, "blur": False, "accent": "#112233"})
        self.assertEqual(self.hypr(**mine), ["4", "7", "2", "80", "false", "false", "false"])
        self.assertEqual(json.loads((self.rice / "settings.json").read_text()), mine)

    def test_off_is_the_old_look(self):
        self.theme({"settings": {"rounding": 4}})
        for off in ({}, {"theme": ""}):
            self.assertEqual(self.look(rounding=20, **off)["rounding"], 20)
            self.assertEqual(self.hypr(rounding=20, **off)[0], "20")

    def test_bad_values_and_keys_are_ignored(self):
        self.theme({"settings": {"rounding": "4", "gaps": None, "blur": 1, "terminal": "rm", "theme": "x", "monitors": []}})
        mine = dict(theme="t", rounding=20, gaps=7, terminal="foot")
        self.assertEqual(self.look(**mine), mine)
        self.assertEqual(self.hypr(**mine)[:2], ["20", "7"])

    def test_frame_comes_from_the_theme_only(self):
        for theme, want in (({"xp": True}, "true"), ({"xp": True, "settings": {}}, "true"), ({"xp": 1}, "false"), ({}, "false")):
            self.theme(theme)
            self.assertEqual(self.hypr(theme="t")[5], want)
        self.theme({"xp": True})
        self.assertEqual(self.hypr(theme="", xp=True)[5], "false")

    def test_pixel_frame_comes_from_the_theme_only(self):
        for theme, want in (({"style": "pixel"}, "true"), ({"style": "lantern"}, "false"), ({"style": 1}, "false"), ({}, "false")):
            self.theme(theme)
            self.assertEqual(self.hypr(theme="t")[6], want)
        self.assertEqual(self.hypr(theme="", pixel=True)[6], "false")

    def test_fixed_colors(self):
        nothing = {"colors": {}, "terminal": {}, "textScale": 1}
        self.assertEqual(self.look("colors"), nothing)
        self.theme({"settings": {"rounding": 4}})
        self.assertEqual(self.look("colors", theme="t"), nothing)
        self.theme({"colors": {"primary": "#112233", "surface": "red", "text": "#12345", "ink": 3}, "textScale": 1.25,
                    "terminal": {"regular1": "#445566", "background": "#0a0b0c", "x; rm": "#445566", "foreground": "#445566; rm"}})
        self.assertEqual(self.look("colors", theme="t"),
                         {"colors": {"primary": "#112233"}, "terminal": {"regular1": "#445566", "background": "#0a0b0c"}, "textScale": 1.25})
        for text in ("{", "[]", "", '{"colors": 3, "terminal": [], "textScale": "2"}'):
            self.theme(text)
            with self.subTest(theme=text):
                self.assertEqual(self.look("colors", theme="t"), nothing)

    @unittest.skipUnless(shutil.which("matugen"), "needs matugen")
    def test_recolor_uses_them_and_lets_go_again(self):
        for d in ("hypr", "matugen", "foot"):
            shutil.copytree(CONF / d, self.home / ".config" / d)
        shutil.copytree(CONF / "rice/themes", self.rice / "themes", dirs_exist_ok=True)
        env = {k: v for k, v in self.env.items() if k not in ("WAYLAND_DISPLAY", "XDG_CONFIG_HOME", "XDG_STATE_HOME")}

        def recolor(theme):
            (self.rice / "settings.json").write_text(json.dumps({"theme": theme}))
            r = subprocess.run([str(self.home / ".config/hypr/scripts/recolor"), str(CONF / "rice/wallpapers/laternenlicht.jpg")], env=env, capture_output=True, text=True)
            self.assertEqual(r.returncode, 0, r.stderr)
            shell = json.loads((self.home / ".local/state/rice/colors.json").read_text())
            return shell, dict(re.findall(r"^([\w-]+)=(\w+)$", (self.home / ".config/foot/colors.ini").read_text(), re.M))

        before = recolor("")
        for name in ("laternenlicht", "blumenwiese"):
            theme = json.loads((CONF / "rice/themes" / f"{name}.json").read_text())
            shell, foot = recolor(name)
            with self.subTest(theme=name):
                self.assertEqual({k: shell[k].lower() for k in ("surface", "primary", "text")}, {k: theme["colors"][k].lower() for k in ("surface", "primary", "text")})
                self.assertLessEqual({k: v.lower().lstrip("#") for k, v in theme["terminal"].items()}.items(), {k: v.lower() for k, v in foot.items()}.items())
        self.assertEqual(recolor(""), before)

    def test_missing_or_broken_theme(self):
        for text in (None, "{", "[]", "", '{"settings": []}', '{"settings": 3}'):
            (self.rice / "themes/t.json").unlink(missing_ok=True)
            if text is not None:
                self.theme(text)
            with self.subTest(theme=text):
                self.assertEqual(self.look(theme="t", rounding=20)["rounding"], 20)
                self.assertEqual(self.hypr(theme="t", rounding=20)[0], "20")

    def test_name_stays_in_the_folder(self):
        (self.rice / "evil.json").write_text('{"settings": {"rounding": 1}}')
        for name in ("../evil", "/etc/passwd", "a b", 5, None):
            with self.subTest(name=name):
                self.assertEqual(self.look(theme=name, rounding=20)["rounding"], 20)
                self.assertEqual(self.hypr(theme=name, rounding=20)[0], "20")

    def test_list(self):
        self.assertEqual(self.look("themes"), [])
        self.theme({"name": "Test", "hint": "h"})
        (self.rice / "themes/broken.json").write_text("{")
        self.assertEqual(self.look("themes"), [{"id": "t", "name": "Test", "hint": "h", "wallpaper": "", "scene": False}])
        self.theme({"name": "Test", "colors": {"primary": "#112233"}})
        self.assertTrue(self.look("themes")[0]["scene"])

    def test_list_with_pictures(self):
        (self.rice / "wallpapers").mkdir()
        (self.rice / "wallpapers/a-b.png").touch()
        (self.rice / "evil.png").touch()
        for name, want in (("a-b.png", str(self.rice / "wallpapers/a-b.png")), ("missing.png", ""), ("../evil.png", ""), (3, "")):
            self.theme({"wallpaper": name})
            self.assertEqual(self.look("themes")[0]["wallpaper"], want)

    def test_covers_of_the_profiles(self):
        profiles = self.rice / "profiles"
        profiles.mkdir()
        (profiles / "work.json").write_text('{"wallpapers": {"DP-1": "/a b.jpg"}}')
        (profiles / "plain.json").write_text("{}")
        (profiles / "broken.json").write_text("{")
        r = subprocess.run([str(CONF / "hypr/scripts/profile"), "covers"], env=self.env, capture_output=True, text=True)
        self.assertEqual(json.loads(r.stdout), {"work": "/a b.jpg", "plain": ""})

    def test_own_themes_are_valid(self):
        for f in (CONF / "rice/themes").glob("*.json"):
            t = json.loads(f.read_text())
            with self.subTest(theme=f.name):
                self.assertRegex(f.stem, r"^[\w-]+$")
                self.assertLessEqual(set(t), {"name", "hint", "gloss", "shadow", "maxRound", "settings", "xp", "wallpaper", "wallpaperTall", "style", "textScale", "colors", "terminal"})
                self.assertIn(t.get("style", ""), ("", "lantern", "pixel"))
                for key in {"wallpaper", "wallpaperTall"} & set(t):
                    self.assertRegex(t[key], r"^[\w-]+\.(png|jpg)$")
                    self.assertTrue((CONF / "rice/wallpapers" / t[key]).is_file())
                if "colors" in t:
                    self.assertEqual(set(t["colors"]), COLORS)
                    for v in [*t["colors"].values(), *t["terminal"].values()]:
                        self.assertRegex(v, r"^#[0-9a-fA-F]{6}$")
                    self.readable(t["colors"])
                for k, v in t["settings"].items():
                    self.assertIs(type(v), KINDS[k])

    def readable(self, colors):
        def light(c):
            rgb = [int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)]
            return sum(w * (v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4) for w, v in zip((.2126, .7152, .0722), rgb))
        for front, back in (("text", "surface"), ("text", "raised"), ("text", "high"), ("muted", "surface"), ("muted", "raised"), ("ink", "primary")):
            a, b = sorted((light(colors[front]), light(colors[back])))
            self.assertGreaterEqual((b + .05) / (a + .05), 4.5, f"{front} on {back}")

    def test_same_keys_in_the_shell(self):
        keys = re.search(r"themable: (\[.*?\])", (CONF / "quickshell/Theme.qml").read_text()).group(1)
        self.assertEqual(set(json.loads(keys)), set(KINDS))


if __name__ == "__main__":
    unittest.main()
