#!/usr/bin/env python3
"""The clipboard history as a whole, with the real cliphist and wl-copy, a store of its own."""
import shutil, subprocess, time, unittest

from blood_shell import GROUND, TOOLS, ShellTest, wait

MISSING = [t for t in ("wtype", "cliphist", "wl-copy", "wl-paste", "convert") if not shutil.which(t)]


@unittest.skipIf(MISSING, "missing: " + ", ".join(MISSING))
class BloodClips(ShellTest):
    height = 800
    prefix = "rice-clips-"
    tools = TOOLS

    def prepare(self):
        cache = self.home / "cache"
        cache.mkdir()
        self.bar_env.update(XDG_CACHE_HOME=str(cache), LC_ALL="C.UTF-8")

    def store(self, data):
        subprocess.run(["cliphist", "store"], input=data, env=self.bar_env, check=True)

    def history(self):
        out = subprocess.run(["cliphist", "list"], env=self.bar_env, capture_output=True, check=True).stdout
        return out.decode("utf-8", "replace").splitlines()

    def pasted(self):
        return subprocess.run(["wl-paste", "-n"], env=self.bar_env, capture_output=True, timeout=5).stdout

    def types(self):
        return subprocess.run(["wl-paste", "-l"], env=self.bar_env, capture_output=True, text=True, timeout=5).stdout.split()

    def is_open(self):
        return self.pixel(324, 200) != GROUND

    def open(self):
        self.assertEqual(self.tell("clipboard").returncode, 0)
        self.assertTrue(wait(self.is_open, 3), "no panel")
        time.sleep(0.5)

    def gone(self):
        return wait(lambda: not self.is_open(), 3)

    def type(self, *words):
        subprocess.run(["wtype", "-s", "400", "-d", "40", *words], env={**self.env, "LC_ALL": "C.UTF-8"}, check=True, timeout=30)

    def png(self, color="red"):
        return subprocess.run(["convert", "-size", "300x200", f"xc:{color}", "png:-"], capture_output=True, check=True).stdout

    def test_copies_the_entry_byte_for_byte(self):
        text = "first line\nzweite Zeile ü\n\n".encode()
        self.store(b"apple")
        self.store(text)
        self.store(b"-rf banana")
        self.open()
        self.type("zeile", "-s", "300", "-k", "Return")
        self.assertTrue(self.gone(), "it stays open")
        self.assertTrue(wait(lambda: self.pasted() == text, 3), self.pasted())

    def test_copies_a_picture(self):
        png = self.png()
        self.store(png)
        self.open()
        time.sleep(1)
        self.shot("clipboard")
        r, g, b = self.pixel(356, 232)  # the small picture in the first row
        self.assertTrue(r > 200 and g < 60 and b < 60, f"no thumbnail: {(r, g, b)}")
        self.type("-k", "Return")
        self.assertTrue(wait(lambda: self.pasted() == png, 3))
        self.assertIn("image/png", self.types())

    def test_broken_pictures_are_no_harm(self):
        self.store(b"\x89PNG\r\n\x1a\n" + b"nonsense" * 50)
        self.store(self.png()[:60])
        self.open()
        time.sleep(1)
        self.assertTrue(self.is_open())
        self.assertIsNone(self.bar.poll())

    def test_removes_one_and_clears_all(self):
        for word in (b"one", b"two", b"three"):
            self.store(word)
        self.open()
        self.type("-M", "shift", "-k", "Delete", "-m", "shift")
        self.assertTrue(wait(lambda: len(self.history()) == 2, 3), self.history())
        self.assertEqual([line.split("\t")[1] for line in self.history()], ["two", "one"])
        self.shot("clipboard-list")
        self.mouse.click(640, 323)  # "Clear history"
        time.sleep(0.5)
        self.shot("clipboard-armed")
        self.assertEqual(len(self.history()), 2, "cleared at the first press")
        self.mouse.click(640, 323)
        self.assertTrue(wait(lambda: self.history() == [], 3), self.history())
        self.assertTrue(self.is_open())

    def test_empty_history(self):
        self.open()
        self.type("-k", "Return", "-k", "Escape")
        self.assertTrue(self.gone())
        self.tell("clipboard")
        self.assertTrue(wait(self.is_open, 3))
        self.tell("clipboard")
        self.assertTrue(self.gone())


if __name__ == "__main__":
    unittest.main()
