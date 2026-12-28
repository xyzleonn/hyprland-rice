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

    def test_launcher_keys(self):
        """The new launcher if the shell answers, else the old one."""
        config = (SCRIPTS.parent / "hyprland.lua").read_text()
        start = dict(re.findall(r'^local (\w+)\s*= "(.*?)"', config, re.M))
        for name, old, new in (("Apps: Launch an app", "ipc call ui toggle launcher", "launcher"), ("Apps: Search files", "ipc call ui launcher files", "launcher files")):
            line = next(l for l in config.splitlines() if f'"{name}"' in l)
            parts = re.search(r'run\(mod \.\. "[^"]*",\s*(.*?),\s*"Apps: ', line).group(1).split(" .. ")
            command = "".join(p[1:-1] if p[0] == '"' else start[p] for p in parts)
            self.program("bin/qs", 'echo "$@" >> "$HOME/qs"')
            for end, asked in (("exit 0", []), ("exit 1", [old]), (None, [old])):
                for f in ("qs", "asked"):
                    (self.home / f).unlink(missing_ok=True)
                if end:
                    self.program(".local/bin/rice-shell", f'echo "$@" >> "$HOME/asked"\n{end}')
                else:
                    (self.home / ".local/bin/rice-shell").unlink()
                subprocess.run(["sh", "-c", command], env=self.env, timeout=5, stderr=subprocess.DEVNULL)
                self.assertEqual(self.lines("qs"), asked, name)
                self.assertEqual(self.lines("asked"), [new] if end else [])


if __name__ == "__main__":
    unittest.main()
