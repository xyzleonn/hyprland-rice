#!/usr/bin/env python3
"""scripts/blood-shell and scripts/restart-shell, with stand-ins for the programs they start."""
import os, re, subprocess, tempfile, time, unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[2] / "hypr/scripts"


class BloodShell(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        self.bin = self.home / "bin"
        self.env = {**os.environ, "HOME": tmp.name, "XDG_RUNTIME_DIR": tmp.name, "PATH": f"{self.bin}:{os.environ['PATH']}"}
        self.program("bin/notify-send", 'echo "$@" >> "$HOME/told"')

    def program(self, path, text):
        f = self.home / path
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_text(f"#!/bin/sh\n{text}\n")
        f.chmod(0o755)

    def bar(self, end):
        self.program(".local/bin/rice-shell", f'echo x >> "$HOME/starts"\n{end}')

    def lines(self, name):
        f = self.home / name
        return f.read_text().splitlines() if f.exists() else []

    def run_it(self):
        subprocess.run([str(SCRIPTS / "blood-shell")], env=self.env, timeout=15)
        return len(self.lines("starts")), len(self.lines("told"))

    def test_normal_end(self):
        for end in ("exit 0", "exit 3", "kill -TERM $$"):
            (self.home / "starts").unlink(missing_ok=True)
            self.bar(end)
            self.assertEqual(self.run_it(), (1, 0), end)

    def test_crash_loop(self):
        self.bar("exit 1")
        self.assertEqual(self.run_it(), (5, 1))
        self.assertIn("rm ~/.local/bin/rice-shell", self.lines("told")[0])

    def test_starts_again_after_a_crash(self):
        self.bar('[ "$(wc -l < "$HOME/starts")" -ge 3 ] && exit 0; kill -SEGV $$')
        self.assertEqual(self.run_it(), (3, 0))

    def test_missing(self):
        self.assertEqual(self.run_it(), (0, 1))

    def test_restart(self):
        # nothing runs yet, as when logging in
        self.program("bin/qs", '[ "$1" = list ] && { echo "[]"; exit; }; echo "bar=$RICE_BLOOD_BAR" >> "$HOME/qs"')
        self.program("bin/pkill", 'echo "$@" >> "$HOME/killed"; exit 1')
        restart = [str(SCRIPTS / "restart-shell")]
        subprocess.run(restart, env=self.env, timeout=10)
        self.assertEqual(self.lines("qs"), ["bar="])  # not built: Quickshell keeps its own bar
        self.bar("exit 0")
        subprocess.run(restart, env=self.env, timeout=10)
        time.sleep(0.3)
        self.assertEqual(self.lines("qs"), ["bar=", "bar=1"])
        self.assertEqual(self.lines("starts"), ["x"])
        self.assertEqual(self.lines("told"), [])

    def test_back_to_the_old_bar(self):
        # the program was deleted while it runs, and the restart comes from the shell itself
        self.program("bin/qs", '[ "$1" = list ] && { echo "[]"; exit; }; echo "bar=$RICE_BLOOD_BAR" >> "$HOME/qs"')
        self.program("bin/pkill", '[ -e "$HOME/killed" ] && exit 1; echo "$@" > "$HOME/killed"')
        subprocess.run([str(SCRIPTS / "restart-shell")], env={**self.env, "RICE_BLOOD_BAR": "1"}, timeout=10)
        self.assertIn("-x rice-shell", " ".join(self.lines("killed")))
        self.assertEqual(self.lines("qs"), ["bar="])

    def keys(self):
        """The commands behind the described keys of hyprland.lua, as sh gets them."""
        config = (SCRIPTS.parent / "hyprland.lua").read_text()
        start = dict(re.findall(r'^local (\w+)\s*= "(.*?)"', config, re.M))
        found = {}
        for line in config.splitlines():
            if m := re.match(r'run\(mod \.\. "[^"]*",\s*(.*),\s*"([^"]*: [^"]*)"\)', line):
                parts = m.group(1).split(" .. ")
                if all(p[0] == '"' or p in start for p in parts):
                    found[m.group(2)] = "".join(p[1:-1] if p[0] == '"' else start[p] for p in parts)
        return found

    def press(self, command, end):
        """What was asked of the old and the new shell. `end` is how rice-shell ends, None if there is none."""
        for f in ("old", "new"):
            (self.home / f).unlink(missing_ok=True)
        self.program("bin/qs", 'echo "qs $*" >> "$HOME/old"')
        self.program(".config/hypr/scripts/screenshot", 'echo "screenshot $*" >> "$HOME/old"')
        if end:
            self.program(".local/bin/rice-shell", f'echo "$@" >> "$HOME/new"\n{end}')
        else:
            (self.home / ".local/bin/rice-shell").unlink(missing_ok=True)
        subprocess.run(["sh", "-c", command], env=self.env, timeout=5, stderr=subprocess.DEVNULL)
        return self.lines("old"), self.lines("new")

    def test_keys_of_the_panels(self):
        """The new shell if it answers, else what the key did before."""
        keys = self.keys()
        for name, old, new in (
                ("Apps: Launch an app", "qs ipc call ui toggle launcher", "launcher"),
                ("Apps: Search files", "qs ipc call ui launcher files", "launcher files"),
                ("Desktop: Dashboard", "qs ipc call ui toggle dashboard", "quick"),
                ("Session: Log off, reboot, power off", "qs ipc call ui toggle dashboard", "quick"),
                ("Tools: Clipboard history", "qs ipc call ui toggle clipboard", "clipboard"),
                ("Desktop: Night light", "qs ipc call ui night", "night"),
                ("Desktop: Switch sound output", "qs ipc call ui audio", "output"),
                ("Tools: More screenshots", "qs ipc call ui toggle screenshot", "shots")):
            for end, asked in (("exit 0", []), ("exit 1", [old]), (None, [old])):
                self.assertEqual(self.press(keys[name], end), (asked, [new] if end else []), (name, end))

    def test_keys_of_screenshots(self):
        """A screenshot that failed is not taken a second time by the old script."""
        keys = self.keys()
        for name, mode in (("Tools: Copy screen area", "copy"), ("Tools: Copy text from the screen", "text")):
            for end, asked, new in (("exit 0", [], [f"shot {mode}"]), ("exit 1", [], [f"shot {mode}"]), (None, [f"screenshot {mode}"], [])):
                self.assertEqual(self.press(keys[name], end), (asked, new), (name, end))


if __name__ == "__main__":
    unittest.main()
