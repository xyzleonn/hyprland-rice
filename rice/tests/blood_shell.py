"""What the tests of the shell share: a headless Sway with two monitors, a stand-in for Hyprland, a mouse."""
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
CONFIG = """output HEADLESS-1 resolution 1280xHEIGHT position 0 0
output HEADLESS-2 resolution 1280xHEIGHT position 1280 0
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
class ShellTest(unittest.TestCase):
    tools = TOOLS
    height = 300
    prefix = "rice-bar-"

    def setUp(self):
        self.dir = Path(tempfile.mkdtemp(prefix=self.prefix))
        self.addCleanup(shutil.rmtree, self.dir, True)
        run = self.dir / "run"
        run.mkdir(mode=0o700)
        self.home = home = self.dir / "home"
        self.colors = home / ".local/state/rice/colors.json"
        self.colors.parent.mkdir(parents=True)
        self.paint()
        (self.dir / "sway").write_text(CONFIG.replace("HEIGHT", str(self.height)))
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
        self.mouse = FakeMouse(str(run / env["WAYLAND_DISPLAY"]), 2560, self.height)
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
        self.prepare()
        self.bar = self.start([str(SHELL)], self.bar_env)
        self.hypr.pid = self.bar.pid
        self.assertTrue(wait(lambda: self.red(1) and self.red(1, 1280)), "no bar on both monitors")

    def prepare(self):
        """For what a test needs before the shell starts."""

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

    def tell(self, *words):
        return subprocess.run([str(SHELL), *words], env=self.bar_env, capture_output=True, text=True, timeout=5)
