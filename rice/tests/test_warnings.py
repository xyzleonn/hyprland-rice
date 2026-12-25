import json, os, shutil, subprocess, unittest
from pathlib import Path

CONF = Path(__file__).resolve().parents[2]
SCRIPT = CONF / "hypr/scripts/resources"
RULES = CONF / "quickshell/WarningRules.js"


class Check(unittest.TestCase):
    def test_one_line(self):
        r = subprocess.run([SCRIPT, "check"], capture_output=True, text=True, timeout=10)
        self.assertEqual(r.returncode, 0, r.stderr)
        line = json.loads(r.stdout)
        self.assertEqual(set(line), {"temp", "disks"})
        for d in line["disks"]:
            self.assertEqual(set(d), {"name", "used", "total"})
            self.assertLessEqual(d["used"], d["total"])

    def test_percent_as_df_counts(self):
        from importlib.machinery import SourceFileLoader
        from importlib.util import module_from_spec, spec_from_loader
        from unittest import mock
        loader = SourceFileLoader("resources", str(SCRIPT))
        r = module_from_spec(spec_from_loader("resources", loader))
        loader.exec_module(r)
        # 100 blocks, 30 free, 10 of them only for root
        stat = os.statvfs_result((1, 1, 100, 30, 20, 0, 0, 0, 0, 255))
        with mock.patch.object(r.Path, "read_text", return_value="/dev/a / btrfs rw 0 0"), mock.patch.object(r.os, "statvfs", return_value=stat):
            self.assertEqual(r.disks(usable=True), [{"name": "System", "used": 70, "total": 90}])
            self.assertEqual(r.disks(), [{"name": "System", "used": 70, "total": 100}])

    def test_usage(self):
        r = subprocess.run([SCRIPT, "nonsense"], capture_output=True, text=True, timeout=10)
        self.assertNotEqual(r.returncode, 0)
        self.assertIn("resources check", r.stderr)


@unittest.skipUnless(shutil.which("node"), "needs node")
class Rules(unittest.TestCase):
    def js(self, expression):
        # .pragma is only known to QML
        code = RULES.read_text().replace(".pragma library", "") + f"\nprocess.stdout.write(JSON.stringify({expression}))"
        return json.loads(subprocess.run(["node", "-e", code], capture_output=True, text=True, check=True, timeout=10).stdout)

    def forecast(self, codes, chances, now=2, at="2026-12-25T14:15"):
        return json.dumps({"current": {"time": at, "weather_code": now},
            "hourly": {"time": [f"2026-12-25T{h}:00" for h in (14, 15, 16, 17)], "weather_code": codes, "precipitation_probability": chances}})

    def test_rain(self):
        def rain(*a, age=0, **k):
            return self.js(f"rain({self.forecast(*a, **k)}, {age})")
        self.assertEqual(rain([0, 61, 61, 0], [0, 70, 90, 0]), {"kind": "Rain", "time": "15:00", "chance": 70})
        self.assertEqual(rain([0, 2, 73, 0], [0, 90, 60, 0])["kind"], "Snow")
        self.assertEqual(rain([0, 95, 0, 0], [0, 80, 0, 0])["kind"], "Thunderstorm")
        self.assertIsNone(rain([0, 61, 61, 0], [0, 59, 10, 0])) # not likely
        self.assertIsNone(rain([0, 3, 3, 61], [0, 90, 90, 90])) # later than two hours
        self.assertIsNone(rain([0, 61, 61, 0], [0, 90, 90, 0], now=63)) # it rains already
        # an hour after loading, the two hours have moved on
        self.assertEqual(rain([0, 0, 0, 61], [0, 0, 0, 90], age=3600000)["time"], "17:00")

    def test_full_disk(self):
        def full(used, told, now=1000):
            return self.js(f'full([{{name: "System", used: {used}, total: 1000}}], {json.dumps(told)}, 90, {now})')
        first = full(895, {}) # 89.5 % is 90 for df
        self.assertEqual(first, {"warn": [{"name": "System", "percent": 90, "free": 105}], "told": {"System": 1000}})
        self.assertEqual(full(950, first["told"], 2000)["warn"], [])
        self.assertEqual(full(890, first["told"], 2000)["told"], {"System": 1000}) # 89: not far enough below
        self.assertEqual(full(880, first["told"], 2000)["told"], {})
        self.assertEqual(len(full(950, first["told"], 1000 + 86400000)["warn"]), 1)
        self.assertEqual(full(100, {"Stick": 500})["told"], {"Stick": 500}) # unplugged for a moment

    def test_heat(self):
        def run(*temps):
            return self.js(f"{json.dumps(temps)}.reduce((a, t) => {{ const s = heat(a.s, t, 90); return {{ s, out: [...a.out, s.warn] }}; }}, {{ s: {{ count: 0, told: false }}, out: [] }}).out")
        self.assertEqual(run(95, 95, 95, 95), [False, False, True, False])
        self.assertEqual(run(95, 95, 80, 95, 95, None, 95), [False] * 7)
        self.assertEqual(run(90, 90, 90, 86, 90, 90, 90), [False, False, True, False, False, False, False])
        self.assertEqual(run(90, 90, 90, 85, 90, 90, 90), [False, False, True, False, False, False, True])


if __name__ == "__main__":
    unittest.main()
