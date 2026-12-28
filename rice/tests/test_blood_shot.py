#!/usr/bin/env python3
"""Screenshots as a whole, with the real grim, wl-copy and tesseract; slurp and satty are stand-ins."""
import shutil, subprocess, time, unittest

from blood_shell import GROUND, TOOLS, ShellTest, data, wait

MISSING = [t for t in ("wtype", "wl-copy", "wl-paste", "convert", "tesseract") if not shutil.which(t)]


@unittest.skipIf(MISSING, "missing: " + ", ".join(MISSING))
class BloodShot(ShellTest):
    height = 800
    prefix = "rice-shot-"
    tools = {
        **TOOLS,
        "slurp": """[ -e "$HOME/.cancel" ] && exit 1; cat "$HOME/.area" 2>/dev/null || echo "100,100 200x150" """,
        "satty": """echo "$@" > "$HOME/satty.log"; exec cat > "$HOME/satty.png" """,
        "notify-send": """echo "$@" >> "$HOME/notify.log" """,
    }

    def folder(self):
        return sorted((self.home / "Pictures/Screenshots").glob("*.png"))

    def said(self):
        f = self.home / "notify.log"
        return f.read_text() if f.exists() else ""

    def pasted(self, *words):
        return subprocess.run(["wl-paste", "-n", *words], env=self.bar_env, capture_output=True, timeout=5).stdout

    def size(self, png):
        self.assertEqual(png[:8], b"\x89PNG\r\n\x1a\n")
        return int.from_bytes(png[16:20], "big"), int.from_bytes(png[20:24], "big")

    def color(self, png, x, y):
        out = subprocess.run(["convert", "png:-", "-crop", f"1x1+{x}+{y}", "-depth", "8", "rgb:-"], input=png, capture_output=True, check=True).stdout
        return tuple(out[:3])

    def focus(self, name):
        monitors, spaces, clients = data()
        monitors[0]["name"] = name
        self.hypr.set(monitors, spaces, clients)

    def test_copy(self):
        self.assertEqual(self.tell("shot", "copy").returncode, 0)
        png = self.pasted("-t", "image/png")
        self.assertEqual(self.size(png), (200, 150))
        self.assertEqual(self.color(png, 10, 10), GROUND)
        self.assertEqual(self.folder(), [])

    def test_given_up(self):
        subprocess.run(["wl-copy", "before"], env=self.bar_env, check=True)
        (self.home / ".cancel").write_text("")
        for mode in ("copy", "save", "text", "edit"):
            self.assertEqual(self.tell("shot", mode).returncode, 0, mode)
        self.assertEqual(self.pasted(), b"before")
        self.assertEqual(self.folder(), [])
        self.assertEqual(self.said(), "")

    def test_save_twice_and_screen(self):
        self.assertEqual(self.tell("shot", "save").returncode, 0)
        self.assertEqual(self.tell("shot", "save").returncode, 0)
        self.assertEqual([self.size(f.read_bytes()) for f in self.folder()], [(200, 150)] * 2)
        self.assertIn("Saved", self.said())
        for f in self.folder():
            f.unlink()
        self.focus("HEADLESS-2")
        self.assertEqual(self.tell("shot", "screen").returncode, 0)
        self.assertEqual([self.size(f.read_bytes()) for f in self.folder()], [(1280, 800)])

    def test_edit(self):
        self.assertEqual(self.tell("shot", "edit").returncode, 0)
        self.assertEqual(self.size((self.home / "satty.png").read_bytes()), (200, 150))
        said = (self.home / "satty.log").read_text()
        self.assertIn("--filename -", said)
        self.assertIn(f"--output-filename {self.home}/Pictures/Screenshots/", said)

    def test_text(self):
        picture = self.dir / "words.png"
        subprocess.run(["convert", "-size", "1280x800", "xc:white", "-pointsize", "40", "-fill", "black", "-annotate", "+420+420", "Hello 42", str(picture)], check=True)
        self.sway("output", "HEADLESS-1", "bg", str(picture), "fill")
        time.sleep(1)
        (self.home / ".area").write_text("380,340 400x140\n")
        self.assertEqual(self.tell("shot", "text").returncode, 0)
        self.assertEqual(self.pasted().strip(), b"Hello 42")
        (self.home / ".area").write_text("900,600 100x100\n")
        self.assertEqual(self.tell("shot", "text").returncode, 0)
        self.assertIn("No text found", self.said())
        self.assertEqual(self.pasted().strip(), b"Hello 42")

    def test_failures_are_told(self):
        (self.bin / "grim").write_text("#!/bin/sh\nexit 1\n")
        (self.bin / "grim").chmod(0o755)
        self.assertEqual(self.tell("shot", "copy").returncode, 1)
        self.assertIn("Screenshot failed", self.said())
        self.assertEqual(self.tell("shot", "sideways").returncode, 2)

    def test_no_open_panel_in_the_picture(self):
        self.focus("HEADLESS-1")
        self.assertEqual(self.tell("shots").returncode, 0)
        self.assertTrue(wait(lambda: self.pixel(640, 400) != GROUND, 3), "no panel")
        self.assertEqual(self.tell("shot", "screen").returncode, 0)
        self.assertEqual(self.color(self.folder()[0].read_bytes(), 640, 400), GROUND)

    def test_from_the_panel(self):
        self.focus("HEADLESS-1")
        self.assertEqual(self.tell("shots").returncode, 0)
        self.assertTrue(wait(lambda: self.pixel(640, 400) != GROUND, 3), "no panel")
        time.sleep(0.5)
        self.shot("shots")
        subprocess.run(["wtype", "-s", "400", "5"], env=self.env, check=True, timeout=30)
        self.assertTrue(wait(self.folder, 5), "no picture")
        time.sleep(0.5)
        png = self.folder()[0].read_bytes()
        self.assertEqual(self.size(png), (1280, 800))
        self.assertEqual(self.color(png, 640, 400), GROUND)  # the panel is not in it
        self.assertEqual(self.pixel(640, 400), GROUND)


if __name__ == "__main__":
    unittest.main()
