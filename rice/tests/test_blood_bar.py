#!/usr/bin/env python3
"""The bar as a whole: real windows on a headless Sway, with a stand-in for Hyprland."""
import json, os, shutil, subprocess, tempfile, time, unittest
from pathlib import Path

from fake_hyprland import FakeHyprland
from fake_mouse import FakeMouse

REPO = Path(__file__).resolve().parents[2]
SHELL = REPO / "shell/out/rice-shell"
MISSING = [t for t in ("sway", "swaymsg", "grim") if not shutil.which(t)] + ([] if SHELL.exists() else ["shell/out/rice-shell"])
GROUND = (0x33, 0x55, 0x77)
COLORS = {"surface": "#121318", "raised": "#292a2f", "text": "#e3e1e9", "muted": "#c6c5d0", "primary": "#ff0000", "ink": "#ffffff", "error": "#ffb4ab"}
# Stand-ins for the system's tools. wpctl keeps a log of what it was told.
TOOLS = {
    "wpctl": """echo "$@" >> "$HOME/wpctl.log"; [ "$1" = get-volume ] && echo "Volume: 0.45"; exit 0""",
    "nmcli": """[ "$1" = monitor ] && echo $$ >> "$HOME/helpers" && exec sleep 60; echo "wifi:connected:Home"; echo "ethernet:unavailable:" """,
    "bluetoothctl": """[ "$1" = show ] && echo "Powered: yes" || echo "Device 00:11 Mouse" """,
    "pactl": """echo $$ >> "$HOME/helpers"; exec sleep 60""",
}
CONFIG = """output HEADLESS-1 resolution 1280x300 position 0 0
output HEADLESS-2 resolution 1280x300 position 1280 0
output * bg #335577 solid_color
seat * hide_cursor 1
"""


def data(active=1, title="Editor", second=True):
    """What Hyprland answers. `active` is the workspace shown on the first monitor, 1 to 5."""
    names = ["DP-1", "DP-2"][:2 if second else 1]
    shown = [active, 6]
    monitors = [{"id": i, "name": n, "focused": i == 0, "activeWorkspace": {"id": shown[i], "name": str(shown[i])}} for i, n in enumerate(names)]
    spaces = [{"id": shown[i], "name": str(shown[i]), "monitor": n, "monitorID": i, "windows": 1} for i, n in enumerate(names)]
    clients = [{"title": title, "class": "x", "monitor": 0, "workspace": {"id": active, "name": str(active)}, "focusHistoryID": 0, "mapped": True, "hidden": False}]
    return monitors, spaces, clients


def wait(check, seconds=8):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        if check():
            return True
        time.sleep(0.1)
    return False


@unittest.skipIf(MISSING, "missing: " + ", ".join(MISSING))
class BloodBar(unittest.TestCase):
    tools = TOOLS

    def setUp(self):
        self.dir = Path(tempfile.mkdtemp(prefix="rice-bar-"))
        self.addCleanup(shutil.rmtree, self.dir, True)
        run = self.dir / "run"
        run.mkdir(mode=0o700)
        home = self.dir / "home"
        self.colors = home / ".local/state/rice/colors.json"
        self.colors.parent.mkdir(parents=True)
        self.paint()
        (self.dir / "sway").write_text(CONFIG)
        env = {k: v for k, v in os.environ.items() if k not in ("DISPLAY", "WAYLAND_DISPLAY", "SWAYSOCK")}
        env.update(XDG_RUNTIME_DIR=str(run), WLR_BACKENDS="headless", WLR_RENDERER="pixman", WLR_LIBINPUT_NO_DEVICES="1", WLR_HEADLESS_OUTPUTS="2")
        env.setdefault("XDG_CACHE_HOME", str(Path.home() / ".cache"))
        soft = sorted(Path("/usr/share/vulkan/icd.d").glob("lvp*.json"))
        if soft:
            env["VK_ICD_FILENAMES"] = str(soft[0])
        self.start(["sway", "-c", str(self.dir / "sway")], env)
        self.assertTrue(wait(lambda: list(run.glob("sway-ipc*")) and [p for p in run.glob("wayland-*") if p.suffix != ".lock"]), "Sway did not start")
        env["SWAYSOCK"] = str(next(run.glob("sway-ipc*")))
        env["WAYLAND_DISPLAY"] = next(p.name for p in run.glob("wayland-*") if p.suffix != ".lock")
        self.env = env
        self.assertTrue(wait(lambda: self.pixel(600, 200) == GROUND), "no background")
        self.mouse = FakeMouse(str(run / env["WAYLAND_DISPLAY"]), 2560, 300)
        self.addCleanup(self.mouse.close)
        self.hypr = FakeHyprland(run / "hypr/test")
        self.addCleanup(self.hypr.close)
        self.hypr.set(*data())
        self.bin, self.log = self.dir / "bin", home / "wpctl.log"
        self.bin.mkdir()
        for name, text in (self.tools or {}).items():
            (self.bin / name).write_text("#!/bin/sh\n" + text + "\n")
            (self.bin / name).chmod(0o755)
        path = f"{self.bin}:{env['PATH']}" if self.tools else str(self.bin)
        self.bar_env = {**env, "HOME": str(home), "XDG_DATA_HOME": env.get("XDG_DATA_HOME", str(Path.home() / ".local/share")), "HYPRLAND_INSTANCE_SIGNATURE": "test", "PATH": path}
        self.bar = self.start([str(SHELL)], self.bar_env)
        self.hypr.pid = self.bar.pid
        self.assertTrue(wait(lambda: self.red(1) and self.red(1, 1280)), "no bar on both monitors")

    def start(self, command, env):
        p = subprocess.Popen(command, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

        def end():
            p.terminate()
            try:
                p.wait(5)
            except subprocess.TimeoutExpired:
                p.kill()
                p.wait()
        self.addCleanup(end)
        return p

    def paint(self, **colors):
        self.colors.write_text(json.dumps({**COLORS, **colors}))

    def pixel(self, x, y):
        got = subprocess.run(["grim", "-t", "ppm", "-g", f"{x},{y} 1x1", "-"], env=self.env, capture_output=True).stdout
        return tuple(got[-3:])

    def button(self, n, left=0):
        """A corner inside the button of workspace n, where no number is drawn."""
        return self.pixel(left + 8 + 5 + (n - 1) * 30 + 5, 26 + 8)

    def red(self, n, left=0):
        r, g, b = self.button(n, left)
        return r > 200 and g < 60 and b < 60

    def sway(self, *words):
        subprocess.run(["swaymsg", *words], env=self.env, check=True, capture_output=True)

    def shot(self, name):
        if os.environ.get("RICE_SHOTS"):
            subprocess.run(["grim", str(Path(os.environ["RICE_SHOTS"]) / f"{name}.png")], env=self.env, check=True)

    def ticks(self):
        f = Path(f"/proc/{self.bar.pid}/stat").read_text().rsplit(")", 1)[1].split()
        return int(f[11]) + int(f[12])

    def test_bars_and_colors(self):
        self.shot("bars")
        for left in (0, 1280):
            self.assertNotEqual(self.pixel(left + 60, 11), GROUND, "no box behind the workspaces")
            self.assertEqual(self.pixel(left + 60, 100), GROUND)
            self.assertFalse(self.red(2, left))
        self.colors.write_text('{"primary": "#00f')
        time.sleep(1.5)
        self.assertTrue(self.red(1), "broken colors were used")
        self.paint(primary="#00ff00")
        self.assertTrue(wait(lambda: self.button(1)[1] > 200, 3), "new colors were not used")

    def test_events(self):
        self.hypr.set(*data(active=3))
        self.hypr.send("workspacev2>>3,3")
        self.assertTrue(wait(lambda: self.red(3), 1.5))
        self.assertFalse(self.red(1))
        self.hypr.requests.clear()
        self.hypr.send(*["windowtitlev2>>1,a>>b, c"] * 100)
        time.sleep(1)
        self.assertGreater(self.hypr.requests.count("j/monitors"), 0)
        self.assertLessEqual(self.hypr.requests.count("j/monitors"), 3)
        # Hyprland drops the connection, but goes on
        self.hypr.set(*data(active=4))
        self.hypr.close_events()
        self.assertTrue(wait(lambda: self.red(4), 2), "no new connection")
        self.hypr.set(*data(active=5))
        self.hypr.send("workspacev2>>5,5")
        self.assertTrue(wait(lambda: self.red(5), 2), "the new connection is not read")
        self.hypr.close()
        self.assertEqual(self.bar.wait(5), 0)

    def tell(self, *words):
        return subprocess.run([str(SHELL), *words], env=self.bar_env, capture_output=True, text=True, timeout=5)

    def test_orders(self):
        self.assertEqual(self.tell("launcher").returncode, 0)
        r = self.tell("launcher", "nonsense")
        self.assertEqual((r.returncode, "usage" in r.stderr), (2, True))
        # killed, it leaves its socket behind
        self.bar.kill()
        self.bar.wait(5)
        self.assertTrue((self.dir / "run/rice-shell.sock").exists())
        began = time.monotonic()
        self.assertEqual(self.tell("launcher").returncode, 1)
        self.assertLess(time.monotonic() - began, 1.2)
        again = self.start([str(SHELL)], self.bar_env)
        self.hypr.pid = again.pid
        self.assertTrue(wait(lambda: self.tell("launcher").returncode == 0), "a left-over socket is in the way")

    def test_calculator(self):
        self.assertEqual(json.loads(self.tell("calc", "2+3").stdout.splitlines()[0])["copy"], "5")

    def test_hyprland_does_not_answer(self):
        self.hypr.silent = True
        self.hypr.send("workspacev2>>3,3")
        time.sleep(1.5)
        self.paint(primary="#00ff00")
        self.assertTrue(wait(lambda: self.button(1)[1] > 200, 3), "the bar waits for ever")
        self.hypr.silent = False
        self.hypr.set(*data(active=3))
        self.hypr.send("workspacev2>>3,3")
        self.assertTrue(wait(lambda: self.button(3)[1] > 200, 3))

    def test_helpers_end_with_the_bar(self):
        helpers = self.colors.parents[3] / "helpers"
        self.assertTrue(wait(lambda: helpers.exists() and len(helpers.read_text().split()) == 2))
        self.bar.terminate()
        self.bar.wait(5)
        self.assertTrue(wait(lambda: not [p for p in helpers.read_text().split() if Path("/proc", p).exists()], 2), "helpers are left")

    def test_title_that_is_not_utf8(self):
        self.hypr.set(*data(active=3, title="old \udcff program 🎵"))
        self.hypr.send("windowtitlev2>>1,old \udcff program", "workspacev2>>3,3")
        self.assertTrue(wait(lambda: self.red(3), 1.5))
        self.shot("broken-title")

    def told(self):
        return [w for w in self.log.read_text().splitlines() if not w.startswith("get-volume")] if self.log.exists() else []

    def sound_x(self):
        """The middle of the volume: the first thing in the box on the right."""
        left = next(x for x in range(1272 - 1, 700, -1) if self.pixel(x, 26) == GROUND)
        return left + 1 + 12 + 20

    def test_mouse(self):
        time.sleep(1)
        self.mouse.click(8 + 5 + 60 + 13, 26)
        go = 'dispatch hl.dsp.focus({ workspace = 3, on_current_monitor = true })'
        self.assertTrue(wait(lambda: go in self.hypr.requests, 2), self.hypr.requests[-3:])
        self.mouse.click(1280 + 8 + 5 + 30 + 13, 26)
        self.assertTrue(wait(lambda: 'dispatch hl.dsp.focus({ monitor = "DP-2" })' in self.hypr.requests, 2))
        x = self.sound_x()
        self.mouse.click(x, 26)
        self.assertTrue(wait(lambda: "set-mute @DEFAULT_AUDIO_SINK@ toggle" in self.told(), 2), self.told())
        self.mouse.wheel(x, 26, -1)
        self.assertTrue(wait(lambda: any(w.endswith("5%+") for w in self.told()), 2), self.told())

    def test_monitor_comes_and_goes(self):
        self.sway("output", "HEADLESS-2", "disable")
        self.hypr.set(*data(second=False))
        self.hypr.send("monitorremovedv2>>1,DP-2,x")
        time.sleep(1.5)
        self.assertIsNone(self.bar.poll(), "the bar ended")
        self.hypr.set(*data(active=2, second=False))
        self.hypr.send("workspacev2>>2,2")
        self.assertTrue(wait(lambda: self.red(2), 2), "the first bar stopped")
        self.sway("output", "HEADLESS-2", "enable")
        self.hypr.set(*data(active=2))
        self.hypr.send("monitoraddedv2>>1,DP-2,x")
        self.assertTrue(wait(lambda: self.red(1, 1280)), "no bar on the new monitor")
        self.assertTrue(self.red(2))

    def test_all_monitors_gone(self):
        self.sway("output", "*", "disable")
        self.hypr.set([], [], [])
        self.hypr.send("monitorremovedv2>>0,DP-1,x")
        time.sleep(1.5)
        self.assertIsNone(self.bar.poll(), "the bar ended")
        self.sway("output", "*", "enable")
        self.hypr.set(*data())
        self.hypr.send("monitoraddedv2>>0,DP-1,x")
        self.assertTrue(wait(lambda: self.red(1) and self.red(1, 1280)), "no bars after waking up")

    def test_one_bar_only_and_idle(self):
        second = subprocess.run([str(SHELL)], env=self.bar_env, capture_output=True, timeout=5)
        self.assertEqual(second.returncode, 3)
        time.sleep(1)
        before = self.ticks()
        time.sleep(4)
        used = (self.ticks() - before) / os.sysconf("SC_CLK_TCK") / 4
        self.assertLess(used, 0.05)

    def test_without_display(self):
        env = {k: v for k, v in self.bar_env.items() if k != "WAYLAND_DISPLAY"}
        self.assertEqual(subprocess.run([str(SHELL)], env=env, capture_output=True, timeout=5).returncode, 2)


class WithoutTools(BloodBar):
    tools = None

    def test_runs(self):
        time.sleep(4)
        self.assertIsNone(self.bar.poll())
        self.assertTrue(self.red(1))
        self.shot("without-tools")


for name in [n for n in dir(BloodBar) if n.startswith("test_")]:
    setattr(WithoutTools, name, None)  # only its own test

if __name__ == "__main__":
    unittest.main()
