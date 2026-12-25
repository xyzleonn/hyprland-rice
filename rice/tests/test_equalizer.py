import json, os, signal, subprocess, tempfile, time, unittest
from importlib.machinery import SourceFileLoader
from importlib.util import module_from_spec, spec_from_loader
from pathlib import Path

SCRIPT = Path.home() / ".config/hypr/scripts/equalizer"
FLAT = [0] * 10


def load():
    loader = SourceFileLoader("equalizer", str(SCRIPT))
    module = module_from_spec(spec_from_loader("equalizer", loader))
    loader.exec_module(module)
    return module


class Curve(unittest.TestCase):
    def setUp(self):
        self.eq = load()

    def test_flat_and_cuts_keep_the_level(self):
        self.assertAlmostEqual(self.eq.level(FLAT), 1.0, places=3)
        self.assertAlmostEqual(self.eq.level([-6] * 10), 1.0, places=1)

    def test_one_boost_is_taken_back(self):
        self.assertAlmostEqual(self.eq.level([0, 0, 0, 0, 0, 6, 0, 0, 0, 0]), 10 ** (-6 / 20), places=2)

    def test_neighbours_add_up(self):
        self.assertLess(self.eq.level([6] * 10), 10 ** (-6.5 / 20))

    def test_refuses_wrong_gains(self):
        for bad in ("[]", "[1,2]", "nope", json.dumps([13] + [0] * 9), json.dumps(["1"] * 10), "[NaN" + ",0" * 9 + "]", json.dumps([True] * 10)):
            with self.assertRaises(ValueError, msg=bad):
                self.eq.gains(bad)

    def test_config_quotes_the_device(self):
        text = self.eq.config('a" } evil = { "', "FL,FR", FLAT)
        self.assertIn(r'node.name = "a\" } evil = { \""', text)

    def test_config_keeps_the_channels_of_the_device(self):
        self.assertIn("audio.position = [ FL FR FC LFE ]", self.eq.config("x", "FL,FR,FC,LFE", FLAT))
        self.assertIn("audio.position = [ FL FR ]", self.eq.config("x", None, FLAT))


class Process(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.dir = Path(self.tmp.name)
        nodes = [{"id": 7, "info": {"props": {"node.name": "dac", "audio.position": "FL,FR"}}},
                 {"id": 9, "info": {"props": {"node.name": "rice_eq_in"}}}]
        self.fake("pw-dump", f"echo '{json.dumps(nodes)}'")
        self.fake("pw-cli", f'echo "$@" >> {self.dir}/cli')
        self.fake("pipewire", f"echo $$ > {self.dir}/pid; cp \"$2\" {self.dir}/conf; exec sleep 30")
        self.env = {**os.environ, "HOME": self.tmp.name, "XDG_RUNTIME_DIR": self.tmp.name, "PATH": f"{self.dir}/bin:{os.environ['PATH']}"}

    def fake(self, name, body):
        (self.dir / "bin").mkdir(exist_ok=True)
        f = self.dir / "bin" / name
        f.write_text("#!/bin/sh\n" + body + "\n")
        f.chmod(0o755)

    def start(self, gains=FLAT):
        p = subprocess.Popen([str(SCRIPT), "dac", json.dumps(gains)], stdin=subprocess.PIPE, stderr=subprocess.PIPE, text=True, env=self.env)
        self.addCleanup(lambda: (p.poll() is None and p.kill(), p.wait(), p.stdin.close(), p.stderr.close()))
        self.wait(lambda: (self.dir / "conf").exists())
        return p

    def wait(self, ready):
        for _ in range(100):
            if ready():
                return
            time.sleep(0.05)
        self.fail("took too long")

    def running(self):
        pid = (self.dir / "pid").read_text().strip()
        try:
            return Path(f"/proc/{pid}/stat").read_text().rsplit(")", 1)[1].split()[0] != "Z"
        except OSError:
            return False

    def test_starts_with_the_gains(self):
        self.start([3] + [0] * 9)
        self.assertIn('"Gain" = 3.0', (self.dir / "conf").read_text())

    def test_new_values_go_to_the_filter(self):
        p = self.start()
        p.stdin.write(json.dumps([0] * 9 + [6]) + "\n"); p.stdin.flush()
        self.wait(lambda: (self.dir / "cli").exists() and '"band9:Gain" 6.0' in (self.dir / "cli").read_text())
        self.assertIn("s 9 Props", (self.dir / "cli").read_text())

    def test_a_wrong_line_does_not_end_it(self):
        p = self.start()
        p.stdin.write("rubbish\n" + json.dumps([0] * 9 + [2]) + "\n"); p.stdin.flush()
        self.wait(lambda: (self.dir / "cli").exists() and '"band9:Gain" 2.0' in (self.dir / "cli").read_text())

    def test_ends_with_the_shell(self):
        p = self.start()
        p.stdin.close()
        p.wait(5)
        self.wait(lambda: not self.running())

    def test_leaves_nothing_behind_when_killed(self):
        for sig in (signal.SIGTERM, signal.SIGKILL):
            (self.dir / "conf").unlink(missing_ok=True)
            p = self.start()
            self.wait(self.running)
            p.send_signal(sig)
            p.wait(5)
            self.wait(lambda: not self.running())

    def test_says_when_the_filter_ends(self):
        self.fake("pipewire", f"cp \"$2\" {self.dir}/conf; exit 1")
        self.assertNotEqual(self.start().wait(5), 0)


unittest.main()
