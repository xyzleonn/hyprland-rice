import json, os, subprocess, tempfile, unittest
from pathlib import Path

SCRIPT = Path.home() / ".config/hypr/scripts/notes"


class Notes(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name)
        (self.home / "bin").mkdir()
        fake = self.home / "bin/gio"
        fake.write_text('#!/bin/sh\n[ "$1" = trash ] && mkdir -p "$HOME/trash" && shift && [ "$1" = -- ] && mv -- "$2" "$HOME/trash/"\n')
        fake.chmod(0o755)
        self.env = {**os.environ, "HOME": str(self.home), "PATH": f"{fake.parent}:{os.environ['PATH']}"}
        self.dir = self.home / "Documents/Notes"

    def run_script(self, *args):
        return subprocess.run([str(SCRIPT), *args], capture_output=True, text=True, env=self.env)

    def list(self):
        r = self.run_script("list")
        self.assertEqual(r.returncode, 0, r.stderr)
        return json.loads(r.stdout)

    def test_first_start_makes_the_folder(self):
        self.assertEqual(self.list(), [])
        self.assertTrue(self.dir.is_dir())

    def test_newest_first_with_special_signs(self):
        self.list()
        for i, (name, text) in enumerate((("a.txt", "Grüße 🐰\nzweite \"Zeile\""), ("ä b.txt", ""), ("c.txt", "neu"))):
            (self.dir / name).write_text(text)
            os.utime(self.dir / name, (1000 + i, 1000 + i))
        notes = self.list()
        self.assertEqual([n["file"] for n in notes], ["c.txt", "ä b.txt", "a.txt"])
        self.assertEqual(notes[2]["text"], "Grüße 🐰\nzweite \"Zeile\"")

    def test_leaves_out_what_it_could_damage(self):
        self.list()
        (self.dir / "latin.txt").write_bytes(b"Gr\xfc\xdfe")
        (self.dir / "nul.txt").write_bytes(b"a\0b")
        (self.dir / "big.txt").write_bytes(b"x" * 1_100_000)
        (self.dir / "picture.png").write_text("x")
        (self.dir / ".hidden.txt").write_text("x")
        (self.dir / "folder.txt").mkdir()
        (self.dir / "gone.txt").symlink_to("nowhere")
        self.assertEqual(self.list(), [])

    def test_trash(self):
        self.list()
        (self.dir / "a.txt").write_text("x")
        self.assertEqual(self.run_script("trash", "a.txt").returncode, 0)
        self.assertEqual((self.home / "trash/a.txt").read_text(), "x")
        self.assertEqual(self.list(), [])

    def test_trash_stays_in_the_folder(self):
        self.list()
        other = self.home / "Documents/other.txt"
        other.write_text("x")
        for bad in ("../other.txt", str(other), "", ".", ".."):
            self.assertNotEqual(self.run_script("trash", bad).returncode, 0, bad)
        self.assertTrue(other.exists() and self.dir.exists())


if __name__ == "__main__":
    unittest.main()
