import subprocess, tempfile, unittest
from pathlib import Path

CONF = Path(__file__).resolve().parents[2]
CODE = """
local done = {}
hl = { exec_cmd = function() end, config = function() done[#done + 1] = "config" end, window_rule = function(r) done[#done + 1] = r.name end,
       plugin = { load = function(p) done[#done + 1] = "load" hl.plugin.hyprbars = %s end } }
local bars = dofile("%s/hypr/bars.lua")
print(bars("rgb(ffffff)", "rgb(888888)", "rgb(000000)", "rgb(ff0000)"), table.concat(done, " "))
"""


class Bars(unittest.TestCase):
    """The title bars are a plugin: only loaded when it fits, and never twice after a crash."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name)
        self.note = self.home / ".local/state/rice/hyprbars"
        self.note.parent.mkdir(parents=True)
        plugins = self.home / ".local/share/rice/hyprbars"
        plugins.mkdir(parents=True)
        (plugins / "abc123.so").write_text("")

    def run_bars(self, session="abc123_1_1", there=True):
        code = CODE % ("{ add_button = function() end }" if there else "nil", CONF)
        env = {"HOME": str(self.home), "PATH": "/usr/bin:/bin"} | ({"HYPRLAND_INSTANCE_SIGNATURE": session} if session else {})
        r = subprocess.run(["lua", "-e", code], env=env, capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout.strip().split("\t")

    def test_fits(self):
        self.assertEqual(self.run_bars(), ["true", "load config own-bar no-bar-on-menus"])
        self.assertEqual(self.run_bars()[0], "true")  # a reload in the same session is no crash

    def test_not_built_for_this_hyprland(self):
        for session in ("def456_1_1", "", "../x_1_1"):
            self.assertEqual(self.run_bars(session), ["false"])
        self.assertFalse(self.note.exists())

    def test_first_pass_before_the_plugin_is_there(self):
        self.assertEqual(self.run_bars(there=False), ["false", "load"])

    def test_after_a_crash_one_session_goes_without(self):
        self.note.write_text("try abc123_1_1")
        self.assertEqual(self.run_bars("abc123_2_2"), ["false"])
        self.assertEqual(self.run_bars("abc123_2_2"), ["false"])
        self.assertEqual(self.run_bars("abc123_3_3")[0], "true")

    def test_after_a_good_session(self):
        self.note.write_text("ok abc123_1_1\n")
        self.assertEqual(self.run_bars("abc123_2_2")[0], "true")


if __name__ == "__main__":
    unittest.main()
