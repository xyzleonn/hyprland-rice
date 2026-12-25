import json, os, subprocess, tempfile, time, unittest
from pathlib import Path

SCRIPTS = Path.home() / ".config/hypr/scripts"


class Lock(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name)
        for d in ("bin", "run", ".config/hypr", ".config/rice"):
            (self.home / d).mkdir(parents=True)
        self.log = self.home / "log"
        self.log.touch()
        self.env = {**os.environ, "HOME": str(self.home), "XDG_RUNTIME_DIR": str(self.home / "run"),
                    "PATH": f"{self.home}/bin:{os.environ['PATH']}"}
        self.env.pop("WAYLAND_DISPLAY", None)  # apply-idle must not touch the real hypridle
        self.fake("hyprlock", "exit 0")

    def fake(self, name, does):
        f = self.home / "bin" / name
        f.write_text(f'#!/bin/sh\necho "{name} $*" >> "{self.log}"\n{does}\n')
        f.chmod(0o755)

    def started(self):
        return [line.split()[0] for line in self.log.read_text().splitlines()]

    def test_right_password_ends_it(self):
        self.fake("qs", "exit 0")
        subprocess.run([SCRIPTS / "lock"], check=True, env=self.env)
        self.assertEqual(self.log.read_text(), f"qs -p {self.home}/.config/quickshell/lock.qml\n")

    def test_hyprlock_steps_in(self):
        for end in ("exit 1", "exit 255", "kill -9 $$"):
            self.log.write_text("")
            self.fake("qs", end)
            subprocess.run([SCRIPTS / "lock"], env=self.env, stderr=subprocess.DEVNULL)
            self.assertEqual(self.started(), ["qs", "hyprlock"], end)

    def test_only_one_at_a_time(self):
        self.fake("qs", "sleep 1")
        first = subprocess.Popen([SCRIPTS / "lock"], env=self.env)
        while not self.started():
            time.sleep(0.02)
        subprocess.run([SCRIPTS / "lock"], check=True, env=self.env)
        self.assertEqual(self.started(), ["qs"])
        first.wait()

    def test_hypridle_uses_it(self):
        (self.home / ".config/rice/settings.json").write_text(json.dumps({"lockAfter": 5}))
        subprocess.run([SCRIPTS / "apply-idle"], check=True, env=self.env)
        self.assertIn("lock_cmd = ~/.config/hypr/scripts/lock\n", (self.home / ".config/hypr/hypridle.conf").read_text())
        self.assertNotIn("suspend", (self.home / ".config/hypr/hypridle.conf").read_text())

    def test_sleep(self):
        (self.home / ".config/rice/settings.json").write_text(json.dumps({"suspendAfter": 30}))
        subprocess.run([SCRIPTS / "apply-idle"], check=True, env=self.env)
        self.assertIn("timeout = 1800\n    on-timeout = systemctl suspend\n", (self.home / ".config/hypr/hypridle.conf").read_text())


if __name__ == "__main__":
    unittest.main()
