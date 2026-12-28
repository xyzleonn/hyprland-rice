#!/usr/bin/env python3
"""The launcher as a whole: typed at by wtype, with stand-ins for what it starts."""
import json, os, shutil, signal, subprocess, time, unittest
from pathlib import Path

from blood_shell import GROUND, TOOLS, ShellTest, wait

FD = shutil.which("fd") or shutil.which("fdfind")
MISSING = [name for name, there in (("wtype", shutil.which("wtype")), ("fd", FD)) if not there]
APP = """[Desktop Entry]
Type=Application
Name={name}
Exec={exec}
Icon={icon}
"""


@unittest.skipIf(MISSING, "missing: " + ", ".join(MISSING))
class BloodLauncher(ShellTest):
    height = 800
    prefix = "rice-launcher-"
    tools = {
        **TOOLS,
        "wl-copy": """printf '%s\\n' "$@" > "$HOME/copied" """,
        "xdg-open": """printf '%s\\n' "$#" "$@" > "$HOME/opened" """,
        "madeup": """echo $$ >> "$HOME/started"; exec sleep 60""",
        "fd": f"""[ -e "$HOME/.fd-hangs" ] && exec sleep 60; exec {FD} "$@" """,
    }

    def prepare(self):
        data = self.home / ".local/share"
        for folder in ("applications", "pixmaps"):
            (data / folder).mkdir(parents=True)
        fonts = Path.home() / ".local/share/fonts"
        if fonts.is_dir():
            (data / "fonts").symlink_to(fonts)
        (data / "pixmaps/broken.png").write_bytes(b"\x89PNG\r\n\x1a\n" + b"nonsense" * 50)
        for name in ("Abacus", "Madeup", "Zebra"):
            (data / f"applications/{name.lower()}.desktop").write_text(APP.format(name=name, exec=self.bin / "madeup", icon="broken"))
        (self.home / "a b'c -x.txt").write_text("")
        self.bar_env.update(XDG_DATA_HOME=str(data), XDG_DATA_DIRS="/none", LC_ALL="C.UTF-8")
        self.addCleanup(self.end_apps)

    def started(self):
        f = self.home / "started"
        return [int(p) for p in f.read_text().split()] if f.exists() else []

    def end_apps(self):
        for pid in self.started():
            try:
                os.kill(pid, signal.SIGTERM)
            except ProcessLookupError:
                pass

    def is_open(self):
        return self.pixel(324, 200) != GROUND

    def open(self, *words):
        self.assertEqual(self.tell("launcher", *words).returncode, 0)
        self.assertTrue(wait(self.is_open, 3), "no launcher")

    def gone(self):
        return wait(lambda: not self.is_open(), 3)

    def row_red(self, y=268):
        r, g, b = self.pixel(334, y)
        return r > 200 and g < 60 and b < 60

    def type(self, *words):
        """One process for all: a new keyboard may lose its first keys."""
        subprocess.run(["wtype", "-s", "400", "-d", "25", *words], env={**self.env, "LC_ALL": "C.UTF-8"}, check=True, timeout=20)

    def children(self):
        out = subprocess.run(["ps", "-o", "args=", "--ppid", str(self.bar.pid)], capture_output=True, text=True).stdout
        return [c for c in out.splitlines() if "nmcli" not in c and "pactl" not in c and "sleep 60" not in c]

    def test_open_and_close(self):
        self.open()
        self.assertTrue(wait(self.row_red, 2), "no chosen row")
        self.shot("launcher")
        self.tell("launcher")
        self.assertTrue(self.gone())
        for _ in range(5):
            self.assertEqual(self.tell("launcher").returncode, 0)
        time.sleep(1)
        self.assertIsNone(self.bar.poll())
        self.assertTrue(self.is_open())
        self.type("-k", "Escape")
        self.assertTrue(self.gone(), "Escape does not close it")
        self.open()
        self.mouse.click(100, 600)
        self.assertTrue(self.gone(), "a click outside does not close it")
        self.assertTrue(wait(lambda: not self.children(), 3), self.children())
        self.assertTrue(self.red(1), "the bar is gone")

    def test_another_panel_closes_it(self):
        self.open()
        self.tell("night")
        self.assertTrue(self.gone(), "still open")
        self.assertIsNone(self.bar.poll())

    def test_no_window_means_no(self):
        # what has no panel yet, so that hyprland.lua opens the old one
        self.assertEqual(self.tell("clipboard").returncode, 1)

    def test_starts_an_app(self):
        self.open()
        self.type("made", "-s", "300", "-k", "Return")
        self.assertTrue(wait(self.started, 3), "not started")
        self.assertTrue(self.gone())
        recent = self.home / ".local/state/rice/launcher.json"
        self.assertTrue(wait(recent.exists, 2))
        self.assertEqual(json.loads(recent.read_text())["recent"][0], "madeup")
        # now it is on top
        self.open()
        self.type("-k", "Return")
        self.assertTrue(wait(lambda: len(self.started()) == 2, 3))
        self.bar.terminate()
        self.bar.wait(5)
        time.sleep(0.5)
        for pid in self.started():
            self.assertTrue(Path("/proc", str(pid)).exists(), "the app ended with the shell")

    def test_calculator(self):
        (self.home / ".fd-hangs").touch()
        self.open()
        self.type("2+3", "-s", "700", "-k", "Return")
        copied = self.home / "copied"
        self.assertTrue(wait(copied.exists, 3))
        time.sleep(0.2)
        self.assertEqual(copied.read_text().splitlines(), ["--", "5"])
        self.assertTrue(self.gone())
        self.assertTrue(wait(lambda: not self.children(), 3), self.children())

    def test_file_search_hangs(self):
        (self.home / ".fd-hangs").touch()
        self.open()
        self.type("made", "-s", "500")
        self.paint(primary="#00ff00")
        self.assertTrue(wait(lambda: self.button(1)[1] > 200, 3), "the bar waits for the search")
        self.type("-k", "Return")
        self.assertTrue(wait(self.started, 3), "not started")

    def test_opens_a_file(self):
        self.open("files")
        self.type("b'c", "-s", "900")
        self.shot("launcher-files")
        self.type("-k", "Return")
        opened = self.home / "opened"
        self.assertTrue(wait(opened.exists, 3), "not opened")
        time.sleep(0.2)
        self.assertEqual(opened.read_text().splitlines(), ["1", str(self.home / "a b'c -x.txt")])

    def test_late_orders_are_dropped(self):
        self.bar.send_signal(signal.SIGSTOP)
        try:
            self.assertEqual(self.tell("launcher").returncode, 1)
        finally:
            self.bar.send_signal(signal.SIGCONT)
        time.sleep(1)
        self.assertFalse(self.is_open(), "the old launcher is open by now, and this one too")

    def test_low_screen(self):
        self.sway("output", "HEADLESS-1", "scale", "1.5")
        for i in range(12):
            name = f"Made {i}"
            (self.home / f".local/share/applications/m{i}.desktop").write_text(APP.format(name=name, exec=self.bin / "madeup", icon=""))
        time.sleep(1)
        self.assertEqual(self.tell("launcher").returncode, 0)
        time.sleep(1)
        for keys in ((), ("-k", "Down") * 5, ("-k", "Down") * 7):
            self.type(*keys)
            time.sleep(0.2)
            self.shot(f"low-{len(keys)}")
            column = [self.pixel(120, y) for y in range(40, 520, 10)]
            self.assertGreaterEqual(sum(r > 200 and g < 60 and b < 60 for r, g, b in column), 4, "the chosen row is not in view")

    def test_finds_all_words(self):
        """A frequent word must not use up what fd may answer."""
        many = self.home / "many"
        many.mkdir()
        for i in range(4):
            (many / f"zz tax re{i}.pdf").touch()
        for i in range(110_000):
            (many / f"re{i}").touch()
        self.open("files")
        self.type("re tax", "-s", "3000", "-k", "Up", "-k", "Return")  # the last of the four
        opened = self.home / "opened"
        self.assertTrue(wait(opened.exists, 3), "not found")
        time.sleep(0.2)
        self.assertEqual(opened.read_text().splitlines()[1], str(many / "zz tax re3.pdf"))

    def test_goes_to_a_window(self):
        monitors, spaces, clients = self.hypr_data()
        clients[0].update(address="0xabc", title="Quarterly numbers")
        self.hypr.set(monitors, spaces, clients)
        self.open()
        self.type("quarter", "-s", "200", "-k", "Return")
        go = 'dispatch hl.dsp.focus({ window = "address:0xabc" })'
        self.assertTrue(wait(lambda: go in self.hypr.requests, 3), self.hypr.requests[-4:])

    def hypr_data(self):
        from blood_shell import data
        return data()

    def resident(self):
        return int(next(l for l in Path(f"/proc/{self.bar.pid}/status").read_text().splitlines() if l.startswith("VmRSS")).split()[1])

    def files(self):
        return len(os.listdir(f"/proc/{self.bar.pid}/fd"))

    def test_nothing_is_left_behind(self):
        def twice(n):
            for _ in range(n):
                self.tell("launcher")
                time.sleep(0.25)
                self.tell("launcher")
                time.sleep(0.15)
            time.sleep(1.5)
        twice(5)
        files, memory = self.files(), self.resident()
        twice(50)
        self.assertFalse(self.is_open())
        self.assertLessEqual(self.files(), files)
        self.assertLess(self.resident() - memory, 10_000)
        self.assertFalse(self.children())


if __name__ == "__main__":
    unittest.main()
