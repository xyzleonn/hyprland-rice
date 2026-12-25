import json, os, subprocess, tempfile, time, unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[2] / "hypr/scripts/cleanup"
MONTHS = time.time() - 90 * 86400


class Cleanup(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        self.home, self.outside, self.bin = self.root / "home", self.root / "outside", self.root / "bin"
        for d in (self.home, self.outside, self.bin):
            d.mkdir()
        self.env = {k: v for k, v in os.environ.items() if not k.startswith("XDG_")} | {"HOME": str(self.home), "PATH": f"{self.bin}:{os.environ['PATH']}", "LOG": str(self.root / "log")}
        self.fake("paccache", "printf '\\n==> finished dry run: 12 candidates (disk space saved: 1.50 GiB)\\n'")
        self.fake("pacman", """case $1 in
-Qdtq) printf 'old-lib\\nleftover\\n';;
-Qi) printf 'Name : old-lib\\nInstalled Size  : 2.00 MiB\\nName : leftover\\nInstalled Size  : 512.00 KiB\\n';;
*) echo "pacman $*" >> "$LOG";; esac""")
        self.fake("sudo", "echo \"sudo $*\" >> \"$LOG\"")
        self.fake("yay", "echo \"yay $*\" >> \"$LOG\"")
        # stands in for the real trash: moves into a folder
        self.fake("gio", "echo \"gio $*\" >> \"$LOG\"; if [ \"$2\" = -- ]; then mkdir -p \"$HOME/trashed\"; mv -- \"$3\" \"$HOME/trashed/\"; fi")

    def fake(self, name, script):
        (self.bin / name).write_text("#!/bin/sh\n" + script + "\n")
        (self.bin / name).chmod(0o755)

    def file(self, path, size=10, age=None):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(b"x" * size)
        if age:
            os.utime(path, (age, age))
        return path

    def run_it(self, *args, stdin=""):
        r = subprocess.run([str(SCRIPT), *args], env=self.env, input=stdin, capture_output=True, text=True, timeout=60)
        self.assertNotIn("Traceback", r.stderr)
        return r

    def scan(self):
        return {i["id"]: i for i in json.loads(self.run_it("scan").stdout)["items"]}

    def remove(self, *args):
        return json.loads(self.run_it("remove", *args).stdout)

    def log(self):
        return (self.root / "log").read_text().splitlines() if (self.root / "log").exists() else []

    def test_empty(self):
        self.fake("paccache", "echo '==> no candidate packages found for pruning'")
        self.fake("pacman", "exit 1")
        items = self.scan()
        self.assertEqual(sorted(items), ["cache", "orphans", "recordings", "thumbnails", "trash"])
        self.assertTrue(all(i["size"] == 0 and i["count"] == 0 and not i["note"] for i in items.values()), items)
        self.assertTrue(self.remove("thumbnails")["ok"])

    def test_scan(self):
        rec = self.home / "Videos/Recordings"
        self.file(rec / "old.mp4", 100, MONTHS)
        self.file(rec / "new.mp4", 100)
        self.file(rec / "notes.txt", 100, MONTHS)
        (rec / "link.mp4").symlink_to(self.file(self.outside / "keep.mp4", 100, MONTHS))
        self.file(self.home / ".local/share/Trash/files/a", 30)
        self.file(self.home / ".cache/thumbnails/large/t.png", 40)
        (self.home / ".cache/thumbnails/out").symlink_to(self.outside)
        self.file(self.home / ".cache/yay/pkg/x", 70)
        items = self.scan()
        self.assertEqual((items["cache"]["count"], items["cache"]["size"]), (12, 1610612736))
        self.assertEqual((items["orphans"]["names"], items["orphans"]["size"]), (["old-lib", "leftover"], 2621440))
        self.assertEqual((items["recordings"]["names"], items["recordings"]["size"]), (["old.mp4"], 100))
        self.assertEqual((items["trash"]["count"], items["trash"]["size"]), (1, 30))
        link = len(str(self.outside))
        self.assertEqual((items["thumbnails"]["count"], items["thumbnails"]["size"]), (2, 40 + link))
        self.assertEqual((items["yay"]["size"], items["yay"]["command"]), (70, "yay -Sc --aur"))
        self.assertNotIn("paru", items)
        self.assertEqual(self.log(), [])

    def test_broken_tools(self):
        self.fake("paccache", "exit 1")
        self.fake("pacman", "echo 'error: database' >&2; exit 1")
        items = self.scan()
        self.assertIn("could not", items["cache"]["note"])
        self.assertIn("could not", items["orphans"]["note"])

    def test_recordings_are_checked_again(self):
        rec = self.home / "Videos/Recordings"
        for name in ("old.mp4", "touched.mp4", "-n odd $(x).mp4"):
            self.file(rec / name, age=MONTHS)
        self.file(rec / "sub/deep.mp4", age=MONTHS)
        outside = self.file(self.outside / "keep.mp4", age=MONTHS)
        (rec / "link.mp4").symlink_to(outside)
        os.utime(rec / "touched.mp4")
        r = self.remove("recordings", "old.mp4", "touched.mp4", "-n odd $(x).mp4", "link.mp4", "sub/deep.mp4", "../../outside/keep.mp4", str(outside), "gone.mp4", "..")
        self.assertTrue(r["ok"], r)
        self.assertIn("2 recordings moved", r["text"])
        self.assertEqual(sorted(p.name for p in (self.home / "trashed").iterdir()), ["-n odd $(x).mp4", "old.mp4"])
        self.assertTrue(outside.exists() and (rec / "link.mp4").is_symlink() and (rec / "touched.mp4").exists() and (rec / "sub/deep.mp4").exists())

    def test_trash_that_fails_keeps_the_recording(self):
        video = self.file(self.home / "Videos/Recordings/old.mp4", age=MONTHS)
        self.fake("gio", "exit 1")
        r = self.remove("recordings", "old.mp4")
        self.assertFalse(r["ok"])
        self.assertTrue(video.exists())
        self.assertFalse(self.remove("trash")["ok"])

    def test_linked_folders_are_left_alone(self):
        video = self.file(self.outside / "old.mp4", age=MONTHS)
        thumb = self.file(self.outside / "t.png")
        (self.home / "Videos").mkdir()
        (self.home / "Videos/Recordings").symlink_to(self.outside)
        (self.home / ".cache").mkdir()
        (self.home / ".cache/thumbnails").symlink_to(self.outside)
        items = self.scan()
        self.assertIn("is a link", items["recordings"]["note"])
        self.assertIn("is a link", items["thumbnails"]["note"])
        self.assertFalse(self.remove("recordings", "old.mp4")["ok"])
        self.assertFalse(self.remove("thumbnails")["ok"])
        self.assertTrue(video.exists() and thumb.exists())
        # a link further up counts as well
        (self.home / ".cache/thumbnails").unlink()
        (self.home / ".cache").rmdir()
        (self.outside / "thumbnails").mkdir()
        thumb = self.file(self.outside / "thumbnails/t.png")
        (self.home / ".cache").symlink_to(self.outside)
        self.assertFalse(self.remove("thumbnails")["ok"])
        self.assertTrue(thumb.exists())

    def test_thumbnails_do_not_follow_links(self):
        keep = self.file(self.outside / "keep")
        thumbs = self.home / ".cache/thumbnails"
        self.file(thumbs / "large/t.png")
        (thumbs / "large/deep").symlink_to(self.outside)
        (thumbs / "top").symlink_to(self.outside)
        (thumbs / "file").symlink_to(keep)
        other = self.file(self.home / ".cache/other/o")
        self.assertTrue(self.remove("thumbnails")["ok"])
        self.assertEqual(list(thumbs.iterdir()), [])
        self.assertTrue(keep.exists() and other.exists())

    def test_nothing_else_can_be_removed(self):
        for args in (["remove", "cache"], ["remove", "thumbnails", "x"], ["remove", "home"], ["term", "cache", "--noconfirm"], ["term", "orphans"]):
            self.assertNotEqual(self.run_it(*args).returncode, 0, args)
        self.assertEqual(self.log(), [])

    def test_terminal(self):
        self.run_it("term", "cache", stdin="\n")
        r = self.run_it("term", "orphans", "old-lib", "wanted", "--noconfirm", stdin="\n")
        self.assertIn("left alone", r.stdout)
        self.run_it("term", "yay", stdin="\n")
        self.assertEqual(self.log(), ["sudo paccache -rk2", "sudo pacman -Rns -- old-lib", "yay -Sc --aur"])


if __name__ == "__main__":
    unittest.main()
