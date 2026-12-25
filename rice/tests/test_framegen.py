import importlib.machinery, importlib.util, json, os, subprocess, sys, tempfile, tomllib, unittest
from pathlib import Path

SCRIPT = Path.home() / ".config/hypr/scripts/framegen"
CONF = '''version = 2

[global]
allow_fp16 = true
log_level = "info"

[[profile]]
active_in = [ "vkcube", "vkcubepp" ]
flow_scale = 0.85
multiplier = 4
name = "4x FG / 85% [Performance]"
override_present_mode = true
pacing_mode = "vsync"
performance_mode = true
preserve_swapchain_image_count = false

[[profile]]
active_in = "GenshinImpact.exe"
flow_scale = 1.0
multiplier = 2
name = "2x FG / 100%"
override_present_mode = true
pacing_mode = "vsync"
performance_mode = false
preserve_swapchain_image_count = false
'''
FIRST, SECOND = "4x FG / 85% [Performance]", "2x FG / 100%"


class FrameGen(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name)
        self.conf = self.home / ".config/lsfg-vk/conf.toml"
        self.mango = self.home / ".config/MangoHud/MangoHud.conf"
        for folder in (self.conf.parent, self.mango.parent, self.home / "bin"):
            folder.mkdir(parents=True)
        self.conf.write_text(CONF)
        self.tool("hyprctl", '[ "$1" = reload ] && echo x >> "$HOME/reloads" || cat "$HOME/clients.json"')
        self.tool("mangohud", "exit 0")
        self.tool("lsfg-vk-cli", '[ "$1 $2" = "validate -c" ] && [ -f "$3" ] || exit 2\nif grep -q "flow_scale = 0.9$" "$3"; then echo "out of range"; exit 1; fi')
        (self.home / "clients.json").write_text("[]")
        self.env = {k: v for k, v in os.environ.items() if not k.startswith(("LSFGVK_", "XDG_"))}
        self.env |= {"HOME": str(self.home), "PATH": f"{self.home}/bin:{os.environ['PATH']}"}

    def tool(self, name, body):
        path = self.home / "bin" / name
        path.write_text("#!/bin/sh\n" + body + "\n")
        path.chmod(0o755)

    def run_script(self, *args):
        return subprocess.run([str(SCRIPT), *args], capture_output=True, text=True, env=self.env)

    def ok(self, *args):
        r = self.run_script(*args)
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout

    def status(self, *classes):
        return json.loads(self.ok("status", *classes))

    def data(self):
        return tomllib.loads(self.conf.read_text())

    def listed(self, i):
        value = self.data()["profile"][i]["active_in"]
        return [value] if isinstance(value, str) else value

    def test_status(self):
        s = self.status()
        self.assertIsNone(s["error"])
        self.assertIsNone(s["game"])
        self.assertFalse(s["overlay"])
        self.assertEqual(s["profiles"][0], {"name": FIRST, "on": True, "multiplier": 4, "flow": 0.85, "performance": True, "programs": ["vkcube", "vkcubepp"]})
        self.assertEqual(s["profiles"][1]["programs"], ["GenshinImpact.exe"])

    def test_changes_only_one_key(self):
        for key, toml_key, text, value in (("multiplier", "multiplier", "3", 3), ("flow", "flow_scale", "0.5", 0.5), ("performance", "performance_mode", "true", True)):
            before = self.data()
            self.ok("set", SECOND, key, text)
            before["profile"][1][toml_key] = value
            self.assertEqual(self.data(), before)

    def test_refuses_bad_values(self):
        old = self.conf.read_bytes()
        for key, value in (("multiplier", "1"), ("multiplier", "x"), ("flow", "0.1"), ("flow", "1.1"), ("flow", "nan"), ("flow", "0.9"), ("on", "maybe"), ("name", "x")):
            r = self.run_script("set", SECOND, key, value)
            self.assertEqual(r.returncode, 1, (key, value))
            self.assertEqual(len(r.stderr.strip().splitlines()), 1, r.stderr)
        self.assertEqual(self.run_script("set", "gone", "multiplier", "2").returncode, 1)
        self.assertEqual(self.conf.read_bytes(), old)
        self.assertEqual([p.name for p in self.conf.parent.iterdir()], ["conf.toml"])

    def test_off_and_on_keeps_programs(self):
        self.ok("set", SECOND, "on", "false")
        self.assertEqual(self.listed(1), [])
        s = self.status()["profiles"][1]
        self.assertEqual((s["on"], s["programs"]), (False, ["GenshinImpact.exe"]))
        self.ok("set", SECOND, "on", "false")
        # as lsfg-vk-ui would
        self.conf.write_text(self.conf.read_text().replace("active_in = []", 'active_in = "new.exe"'))
        self.ok("set", SECOND, "on", "true")
        self.assertEqual(self.listed(1), ["GenshinImpact.exe", "new.exe"])
        self.assertTrue(self.status()["profiles"][1]["on"])

    def test_program_added_elsewhere_turns_it_on(self):
        self.ok("set", SECOND, "on", "false")
        self.conf.write_text(self.conf.read_text().replace("active_in = []", 'active_in = "new.exe"'))
        s = self.status()["profiles"][1]
        self.assertEqual((s["on"], s["programs"]), (True, ["new.exe"]))

    def test_assign_moves_the_game(self):
        self.ok("assign", SECOND, "vkcube")
        self.assertEqual(self.listed(0), ["vkcubepp"])
        self.assertEqual(self.listed(1), ["GenshinImpact.exe", "vkcube"])

    def test_assign_to_a_profile_that_is_off(self):
        self.ok("set", SECOND, "on", "false")
        self.ok("assign", SECOND, "vkcube")
        self.assertEqual(self.listed(1), [])
        self.assertEqual(self.status()["profiles"][1]["programs"], ["GenshinImpact.exe", "vkcube"])
        self.ok("assign", FIRST, "vkcube")
        self.ok("set", SECOND, "on", "true")
        self.assertEqual(self.listed(1), ["GenshinImpact.exe"])

    def test_assign_to_a_new_profile_without_programs(self):
        self.conf.write_text(CONF.replace('active_in = "GenshinImpact.exe"\n', ""))
        self.ok("assign", SECOND, "game.exe")
        self.assertEqual(self.listed(1), ["game.exe"])

    def test_missing_and_broken(self):
        for content in (None, "x = [", "profile = 3\n"):
            self.conf.unlink(missing_ok=True)
            if content is not None:
                self.conf.write_text(content)
            s = self.status()
            self.assertTrue(s["error"], content)
            self.assertEqual(s["profiles"], [])
            self.assertEqual(self.run_script("set", SECOND, "multiplier", "3").returncode, 1)
            self.assertEqual(self.conf.read_text() if self.conf.exists() else None, content)

    def test_backup_once(self):
        self.ok("set", SECOND, "multiplier", "3")
        self.ok("set", SECOND, "multiplier", "4")
        self.assertEqual((self.conf.parent / "conf.toml.bak").read_text(), CONF)

    def test_quotes_in_names(self):
        name = 'a "b" \\ ä'
        self.conf.write_text(CONF.replace('"2x FG / 100%"', "'" + name + "'"))
        self.ok("set", name, "multiplier", "3")
        self.assertEqual((self.data()["profile"][1]["name"], self.data()["profile"][1]["multiplier"]), (name, 3))

    def test_program_names(self):
        loader = importlib.machinery.SourceFileLoader("framegen", str(SCRIPT))
        module = importlib.util.module_from_spec(importlib.util.spec_from_loader("framegen", loader))
        loader.exec_module(module)
        link = self.home / "exe"
        link.symlink_to("/usr/bin/vkcube")
        self.assertEqual(module.program(["Z:\\games\\Megabonk\\Megabonk.exe", "-x"], "/opt/wine64-preloader"), "Megabonk.exe")
        self.assertEqual(module.program(["/opt/wine64", "C:\\a b\\Game.EXE"], "/opt/wine64-preloader"), "Game.EXE")
        self.assertEqual(module.program(["/usr/bin/vkcube"], link), "vkcube")

    def test_game_is_the_last_focused_match(self):
        game = subprocess.Popen(["sleep", "30"])
        self.addCleanup(game.wait)
        self.addCleanup(game.kill)
        sleep = Path(os.readlink(f"/proc/{game.pid}/exe")).name
        clients = [{"class": "foot", "pid": os.getpid(), "focusHistoryID": 0}, {"class": "steam_app_1", "pid": game.pid, "focusHistoryID": 1},
                   {"class": "steam_app_2", "pid": 2 ** 22 + 1, "focusHistoryID": 2}]
        (self.home / "clients.json").write_text(json.dumps(clients))
        self.assertEqual(self.status("steam_app_1", "steam_app_2")["game"], {"name": sleep, "profile": None})
        self.ok("assign", SECOND, sleep)
        self.assertEqual(self.status("steam_app_1")["game"], {"name": sleep, "profile": SECOND})
        self.assertIsNone(self.status("steam_app_2")["game"])
        self.assertIsNone(self.status()["game"])

    def test_game_that_hides_its_exe_link(self):
        # like Fortnite: /proc/PID/exe is denied, the command line is not
        code = "import ctypes, time; ctypes.CDLL(None).prctl(4, 0, 0, 0, 0); print(flush=True); time.sleep(30)"
        game = subprocess.Popen([sys.executable, "-c", code, "Z:\\g\\Game.exe"], stdout=subprocess.PIPE)
        self.addCleanup(game.stdout.close)
        self.addCleanup(game.wait)
        self.addCleanup(game.kill)
        game.stdout.readline()
        with self.assertRaises(PermissionError):
            os.readlink(f"/proc/{game.pid}/exe")
        (self.home / "clients.json").write_text(json.dumps([{"class": "game.exe", "pid": game.pid, "focusHistoryID": 0}]))
        self.assertEqual(self.status("game.exe")["game"], {"name": "Game.exe", "profile": None})

    def test_renamed_while_off_keeps_programs(self):
        self.ok("set", SECOND, "on", "false")
        self.conf.write_text(self.conf.read_text().replace(SECOND, "New name"))
        s = self.status()["profiles"][1]
        self.assertEqual((s["name"], s["on"], s["programs"]), ("New name", False, ["GenshinImpact.exe"]))
        self.ok("set", "New name", "on", "true")
        self.assertEqual(self.listed(1), ["GenshinImpact.exe"])

    def test_renamed_while_two_are_off_does_not_guess(self):
        for name in (FIRST, SECOND):
            self.ok("set", name, "on", "false")
        self.conf.write_text(self.conf.read_text().replace(FIRST, "A").replace(SECOND, "B"))
        self.assertEqual([p["programs"] for p in self.status()["profiles"]], [[], []])

    def test_same_name_twice(self):
        self.conf.write_text(CONF.replace(FIRST, SECOND))
        names = [p["name"] for p in self.status()["profiles"]]
        self.assertEqual(names, [SECOND, SECOND + " (2)"])
        self.ok("set", names[1], "multiplier", "3")
        self.ok("set", names[1], "on", "false")
        self.assertEqual([p["multiplier"] for p in self.data()["profile"]], [4, 3])
        self.assertEqual([p["name"] for p in self.data()["profile"]], [SECOND, SECOND])
        self.assertEqual([p["on"] for p in self.status()["profiles"]], [True, False])
        self.ok("assign", names[1], "vkcube")
        self.assertEqual([p["programs"] for p in self.status()["profiles"]], [["vkcubepp"], ["GenshinImpact.exe", "vkcube"]])

    def test_overlay_line_with_comment(self):
        self.mango.write_text("no_display # later\n")
        self.assertFalse(self.status()["overlay"])
        self.mango.write_text("# no_display\nno_display=0\n")
        self.assertTrue(self.status()["overlay"])

    def test_overlay_keeps_other_lines(self):
        self.mango.write_text("position=top-right\n")
        self.assertTrue(self.status()["overlay"])
        self.ok("overlay", "false")
        self.assertIn("no_display", self.mango.read_text().splitlines())
        self.assertFalse(self.status()["overlay"])
        self.ok("overlay", "true")
        self.assertEqual(self.mango.read_text(), "position=top-right\n")

    def test_overlay_first_use(self):
        self.ok("overlay", "true")
        self.assertIn("fps", self.mango.read_text().splitlines())
        self.assertTrue(self.status()["overlay"])
        # hyprland.lua loads MangoHud as soon as the file exists
        self.ok("overlay", "false")
        self.assertEqual((self.home / "reloads").read_text(), "x\n")

    def test_overlay_without_mangohud(self):
        (self.home / "bin/mangohud").unlink()
        r = subprocess.run([sys.executable, str(SCRIPT), "status"], capture_output=True, text=True, env={**self.env, "PATH": f"{self.home}/bin"})
        self.assertIsNone(json.loads(r.stdout)["overlay"])


if __name__ == "__main__":
    unittest.main()
