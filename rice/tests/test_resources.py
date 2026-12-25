import json, subprocess, unittest
from importlib.machinery import SourceFileLoader
from importlib.util import module_from_spec, spec_from_loader
from pathlib import Path

SCRIPT = Path.home() / ".config/hypr/scripts/resources"
loader = SourceFileLoader("resources", str(SCRIPT))
r = module_from_spec(spec_from_loader("resources", loader))
loader.exec_module(r)


class Resources(unittest.TestCase):
    def test_core_load(self):
        a = r.core_times("cpu  9 9 9 9 9 9 9 9\ncpu0 10 0 0 80 10 0 0 0 0 0\nintr 5")
        b = r.core_times("cpu  9 9 9 9 9 9 9 9\ncpu0 60 0 0 120 20 0 0 0 0 0\nintr 5")
        self.assertEqual(r.core_loads(a, b), [0.5])
        self.assertEqual(r.core_loads(a, a), [0])

    def test_default_device_has_the_lowest_metric(self):
        head = "Iface Destination Gateway Flags RefCnt Use Metric Mask MTU\n"
        rows = "wlan0 00000000 01 3 0 0 600 00000000 0\nlan0 00000000 01 3 0 0 100 00000000 0\nlan1 0000A8C0 00 1 0 0 1 00FFFFFF 0"
        self.assertEqual(r.default_device(head + rows), "lan0")
        self.assertIsNone(r.default_device(head))

    def test_net(self):
        text = "Inter-| x\n face | y\n  lan0: 100 1 0 0 0 0 0 0 40 1 0 0 0 0 0 0\n"
        self.assertEqual(r.net_bytes(text, "lan0"), (100, 40))
        self.assertIsNone(r.net_bytes(text, None))

    def test_each_disk_once(self):
        text = "/dev/a / btrfs rw 0 0\n/dev/a /home btrfs rw 0 0\n/dev/b /boot vfat rw 0 0\ntmpfs /tmp tmpfs rw 0 0\n/dev/c /run/media/My\\040Disk ntfs3 rw 0 0"
        self.assertEqual(r.mounts(text), [("System", "/"), ("My Disk", "/run/media/My Disk")])

    def test_process_name_with_brackets(self):
        stat = "7 (a (b) c) S 1 1 1 0 -1 0 0 0 0 0 30 12 0 0 20 0 1 0 5 0 0"
        self.assertEqual(r.process(stat, "900 50 20 1 0 1 0"), ("a (b) c", 42, 30 * r.PAGE))

    def test_top_adds_up_one_program(self):
        t = r.TICKS
        before = {"1": ("web", 0, 5), "2": ("web", 0, 5), "3": ("old", 0, 1)}
        now = {"1": ("web", t, 5), "2": ("web", t, 5), "3": ("new", 9 * t, 90)}
        got = r.top(before, now, 2, 4)
        self.assertEqual(got["cpu"][0], {"name": "web", "cpu": 0.25, "mem": 10})
        # a reused process number does not count the time of the one before
        self.assertEqual(got["mem"][0], {"name": "new", "cpu": 0, "mem": 90})

    def test_real_line(self):
        with subprocess.Popen([SCRIPT], stdout=subprocess.PIPE, text=True) as p:
            line = json.loads(p.stdout.readline())
            p.terminate()
        self.assertEqual(set(line), {"cores", "temp", "down", "up", "disks", "apps"})
        self.assertTrue(line["cores"] and line["disks"] and line["apps"]["mem"])


if __name__ == "__main__":
    unittest.main()
