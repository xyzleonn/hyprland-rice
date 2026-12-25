import json, os, subprocess, tempfile, time, unittest
from pathlib import Path

CONF = Path(__file__).resolve().parents[2]
LUA = """
package.path = "%s/hypr/?.lua"
local settings = %s
package.loaded.settings = settings
local log, binds, events, windows = {}, {}, {}, {}
local function dsp(path)
    return setmetatable({}, { __index = function(_, k) return dsp(path .. "." .. k) end, __call = function(_, a) return { path, a } end })
end
local active = %s
hl = {
    dsp = dsp(""), bind = function(k, f) binds[k] = f end, on = function(e, f) events[e] = f end,
    get_monitors = function() return { { id = 1, name = "B" }, { id = 0, name = "A" } } end,
    get_active_monitor = function() return { name = active, width = 1920, height = 1080, scale = 1, transform = 1 } end,
    get_windows = function() return windows end,
    workspace_rule = function(r) log[#log + 1] = r.monitor .. r.workspace .. (r.default and "*" or "") end,
    exec_cmd = function(c, r) log[#log + 1] = "run " .. c .. " " .. r.workspace end,
    dispatch = function(d)
        local a = d[2]
        log[#log + 1] = d[1] .. " " .. (type(a) == "table" and tostring(a.workspace or a.action or a.x and a.x .. "x" .. a.y or "") .. " " .. tostring(a.window or "") or tostring(a))
    end,
}
%s
print(table.concat(log, "\\n"))
"""


def lua(code, settings="{ monitors = {}, primary = \"A\", dropdowns = {} }", active='"A"'):
    r = subprocess.run(["lua", "-e", LUA % (CONF, settings, active, code)], capture_output=True, text=True)
    if r.returncode:
        raise AssertionError(r.stderr)
    return r.stdout.strip().split("\n")


class Spaces(unittest.TestCase):
    """Every monitor has its own workspaces 1 to 10."""

    def test_no_number_twice(self):
        out = lua('local s = require("spaces") for slot = 1, 4 do for n = 1, 10 do log[#log + 1] = tostring(s.id(slot, n)) end end')
        self.assertEqual(sorted(map(int, out)), list(range(1, 41)))
        self.assertEqual(out[:5] + out[10:15], [str(n) for n in range(1, 11)])  # as it was before

    def test_rules(self):
        out = lua('require("spaces").rules()')
        self.assertEqual(len(out), 20)
        for rule in ("A1*", "A5", "A11", "B6*", "B16"):
            self.assertIn(rule, out)

    def test_main_monitor_first(self):
        out = lua('require("spaces").rules()', '{ monitors = { { name = "A" }, { name = "B" } }, primary = "B" }')
        self.assertIn("B1*", out)
        self.assertIn("A6*", out)

    def test_here(self):
        for mon, want in (("A", "3"), ("B", "8"), ("new", "3")):
            self.assertEqual(lua('log[1] = tostring(require("spaces").here(3))', active=f'"{mon}"'), [want])


class Dropdowns(unittest.TestCase):
    SET = '{ monitors = {}, primary = "A", dropdowns = { { name = "My Music", cmd = "spotify", class = "Spotify", keys = "SUPER + M" }, { name = "bad" }, "bad", { name = "No key", cmd = "x", keys = "" } } }'

    def test_starts_on_its_own_workspace(self):
        out = lua('require("dropdowns") binds["SUPER + M"]() events["workspace.created"]({ addressable_name = "special:drop-my-music", is_empty = true })'
                  'events["workspace.created"]({ addressable_name = "special:hidden", is_empty = true })', self.SET)
        self.assertEqual(out, [".workspace.toggle_special drop-my-music", "run spotify special:drop-my-music silent"])

    def test_fetches_a_running_one(self):
        out = lua('require("dropdowns") windows[1] = { address = "0x1", class = "spotify", workspace = { addressable_name = "3" } } binds["SUPER + M"]()', self.SET)
        self.assertEqual(out[0], ".window.move special:drop-my-music address:0x1")
        self.assertIn(".window.resize 756x1344 address:0x1", out)  # an upright monitor
        self.assertEqual(out[-1], ".workspace.toggle_special drop-my-music")

    def test_open_one_only_toggles(self):
        out = lua('require("dropdowns") windows[1] = { address = "0x1", class = "spotify", workspace = { addressable_name = "special:drop-my-music" } } binds["SUPER + M"]()', self.SET)
        self.assertEqual(out, [".workspace.toggle_special drop-my-music"])

    def test_late_window(self):
        out = lua('require("dropdowns") events["workspace.created"]({ addressable_name = "special:drop-my-music", is_empty = true })'
                  'events["window.open"]({ address = "0x2", class = "Spotify", workspace = { addressable_name = "1" } })'
                  'events["window.open"]({ address = "0x3", class = "Spotify", workspace = { addressable_name = "1" } })', self.SET)
        self.assertIn(".window.move special:drop-my-music address:0x2", out)
        self.assertNotIn("0x3", " ".join(out))


HYPR = r'''#!/usr/bin/env python3
import json, os, re, sys
home = os.environ["HOME"]; path = home + "/windows"; a = sys.argv[1:]
w = json.load(open(path))
if a[0] == "clients": print(json.dumps(w)); sys.exit()
if a[0] == "monitors": print(json.dumps([{"id": 0, "width": 1920, "height": 1080, "transform": int(os.environ.get("TURN", 0))}])); sys.exit()
open(home + "/sent", "a").write(a[1] + "\n")
at = re.findall(r'address:(\w+)', a[1])
if "exec_cmd" in a[1]:
    app = re.search(r'(app\w+)', a[1])[1]; n = len(w)
    # the rules did not work, it comes up on workspace 1 in the order of the start, the last one on the left
    w.append({"address": "0x%d" % n, "pid": 0, "class": app, "workspace": {"id": 1, "name": "1"}, "monitor": 0, "at": [-n, -n], "floating": False, "fullscreen": 0})
elif ".swap" in a[1]:
    x, y = (next(c for c in w if c["address"] == i) for i in at); x["at"], y["at"] = y["at"], x["at"]
elif ".move" in a[1]:
    goal = re.search(r'workspace = "([^"]+)"', a[1])[1]; c = next(c for c in w if c["address"] == at[0])
    c["workspace"] = {"id": int(goal) if goal.isdigit() else -98, "name": goal}
json.dump(w, open(path, "w"))
'''


class Autostart(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name)
        (self.home / "bin").mkdir()
        (self.home / ".config/rice").mkdir(parents=True)
        (self.home / "bin/hyprctl").write_text(HYPR)
        (self.home / "bin/hyprctl").chmod(0o755)

    def run_it(self, entries, what="autostart", windows=(), turn=0, stdin=""):
        (self.home / ".config/rice/settings.json").write_text(json.dumps({"autostart": entries}))
        (self.home / "windows").write_text(json.dumps(list(windows)))
        (self.home / "sent").write_text("")
        env = os.environ | {"HOME": str(self.home), "PATH": f"{self.home}/bin:{os.environ['PATH']}", "RICE_WAIT": "1", "TURN": str(turn)}
        subprocess.run([CONF / "hypr/scripts/modes", what], env=env, check=True, timeout=20, input=stdin, text=True)
        return (self.home / "sent").read_text().splitlines(), {w["class"]: w for w in json.loads((self.home / "windows").read_text())}

    @staticmethod
    def app(name, **more):
        return {"name": name, "cmd": name, "class": name, "on": True} | more

    def test_plain_ones_as_before(self):
        sent, _ = self.run_it([self.app("appa"), self.app("appb") | {"on": False}, "bad", {"on": True}])
        self.assertEqual(sent, ['hl.dsp.exec_cmd("appa")'])

    def test_place(self):
        sent, there = self.run_it([self.app("appa", workspace=6), self.app("appb", hidden=True, workspace=2), self.app("appc", workspace=2, place="max")])
        self.assertIn('workspace = "6 silent"', sent[0])
        self.assertIn('workspace = "special:hidden silent"', sent[1])
        self.assertIn("maximize = true", sent[2])
        self.assertEqual([there[a]["workspace"]["name"] for a in ("appa", "appb", "appc")], ["6", "special:hidden", "2"])
        self.assertTrue(any("mode = \"maximized\"" in s for s in sent))

    def test_order(self):
        for turn in (0, 1):
            _, there = self.run_it([self.app("app" + c, workspace=1) for c in "abc"], turn=turn)
            self.assertEqual(sorted(there, key=lambda a: there[a]["at"]), ["appa", "appb", "appc"])

    def test_arrange_starts_only_what_is_missing(self):
        open_ = {"address": "0xa", "pid": 0, "class": "appa", "workspace": {"id": 3, "name": "3"}, "monitor": 0, "at": [0, 0], "floating": False, "fullscreen": 0}
        sent, there = self.run_it([self.app("appa", workspace=6), self.app("appb", workspace=6)], "arrange", [open_])
        self.assertEqual(sum("exec_cmd" in s for s in sent), 1)
        self.assertEqual(there["appa"]["workspace"]["id"], 6)

    def test_quotes(self):
        sent, _ = self.run_it([self.app('appa "x\\y"')])
        self.assertEqual(sent, ['hl.dsp.exec_cmd("appa \\"x\\\\y\\"")'])

    @staticmethod
    def window(name, ws, x=0, **more):
        return {"address": f"0x{name}{x}", "pid": 0, "class": name, "workspace": {"id": ws, "name": str(ws)}, "monitor": 0, "at": [x, 0], "floating": False, "fullscreen": 0} | more

    def test_session(self):
        shell = subprocess.Popen(["sh", "-c", "cd /usr/bin; sleep 20 & wait"])
        self.addCleanup(lambda: (subprocess.run(["pkill", "-P", str(shell.pid)]), shell.wait()))
        time.sleep(0.3)
        open_ = [self.window("appb", 1, 900), self.window("appa", 1, 10, pid=shell.pid), self.window("appc", 0, workspace={"id": -98, "name": "special:hidden"}),
                 self.window("appd", 0, workspace={"id": -97, "name": "special:drop-music"})]
        (self.home / "windows").write_text(json.dumps(open_))
        env = os.environ | {"HOME": str(self.home), "PATH": f"{self.home}/bin:{os.environ['PATH']}"}
        out = json.loads(subprocess.run([CONF / "hypr/scripts/modes", "session"], env=env, check=True, capture_output=True, timeout=20).stdout)
        self.assertEqual([(w["class"], w["workspace"], w["hidden"], w["dir"]) for w in out], [("appc", 0, True, ""), ("appa", 1, False, "/usr/bin"), ("appb", 1, False, "")])

    def test_restore(self):
        last = [{"command": ["appa"], "class": "appa", "workspace": 6}, {"command": ["appb"], "class": "appb", "workspace": 2},
                {"command": ["appc", "-x"], "class": "appc", "workspace": 3, "dir": "/a b", "place": "float"}, {"command": ["appd"], "class": "appd", "workspace": 4}]
        # appa is open, appd comes with autostart
        sent, there = self.run_it([self.app("appd")], "restore", [self.window("appa", 1)], stdin=json.dumps(last))
        starts = [s for s in sent if "exec_cmd" in s]
        self.assertEqual(len(starts), 2)
        self.assertIn("export RICE_START=s1; cd '/a b' 2>/dev/null; appc -x", starts[1])
        self.assertIn("float = true", starts[1])
        self.assertEqual([there[a]["workspace"]["id"] for a in ("appa", "appb", "appc")], [1, 2, 3])


if __name__ == "__main__":
    unittest.main()
