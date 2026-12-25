import os, shutil, subprocess, tempfile, unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[2] / "hypr/scripts"


class Home(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name).resolve()
        self.bin = self.home / "bin"
        self.run_dir = self.home / "run"
        self.bin.mkdir()
        self.run_dir.mkdir()
        self.env = {k: v for k, v in os.environ.items() if not k.startswith(("XDG_", "RICE_"))} | {
            "HOME": str(self.home), "PATH": f"{self.bin}:{os.environ['PATH']}", "XDG_RUNTIME_DIR": str(self.run_dir)}

    def fake(self, name, script):
        (self.bin / name).write_text("#!/bin/sh\n" + script)
        (self.bin / name).chmod(0o755)

    def run_script(self, *args):
        return subprocess.run([str(SCRIPTS / args[0]), *args[1:]], env=self.env, capture_output=True, text=True, timeout=60)

    def read(self, name):
        file = self.home / name
        return file.read_text() if file.exists() else ""


class Screenshot(Home):
    def setUp(self):
        super().setUp()
        self.fake("slurp", "echo '0,0 10x10'")
        self.fake("grim", "for last; do :; done; echo png > \"$last\"")
        self.fake("wl-copy", "cat > \"$HOME/clipboard\"")
        self.fake("notify-send", "echo \"$@\" >> \"$HOME/said\"")

    def shell(self, answer):
        self.fake("qs", f"echo \"$@\" >> \"$HOME/asked\"; echo {answer}")

    def test_preview_instead_of_notification(self):
        self.shell("ok")
        for _ in range(2):
            self.assertEqual(self.run_script("screenshot", "copy").returncode, 0)
        pictures = list((self.run_dir / "rice-shot").iterdir())
        self.assertEqual(len(pictures), 1)
        self.assertIn(f"ipc call shot taken {pictures[0]} false", self.read("asked"))
        self.assertEqual(self.read("clipboard"), "png\n")
        self.assertEqual(self.read("said"), "")
        self.assertEqual(self.run_script("screenshot", "save").returncode, 0)
        self.assertIn(" true\n", self.read("asked"))

    def test_notification_without_the_shell(self):
        for answer in ("", "no"):
            self.shell(answer)
            self.assertEqual(self.run_script("screenshot", "screen").returncode, 0)
        self.assertEqual(self.read("said").count("Saved"), 2)

    def test_cancel_keeps_the_last_one(self):
        self.shell("ok")
        self.run_script("screenshot", "copy")
        self.fake("slurp", "exit 1")
        self.assertEqual(self.run_script("screenshot", "copy").returncode, 0)
        self.assertEqual(len(list((self.run_dir / "rice-shot").iterdir())), 1)

    def test_keep(self):
        shot_dir = self.run_dir / "rice-shot"
        shot_dir.mkdir(parents=True, exist_ok=True)
        picture = shot_dir / "a b.png"
        picture.write_text("png")
        out = self.run_script("screenshot", "keep", str(picture)).stdout.strip()
        self.assertEqual(out, str(self.home / "Pictures/Screenshots/a b.png"))
        self.assertEqual(Path(out).read_text(), "png")


@unittest.skipUnless(shutil.which("ffmpeg"), "needs ffmpeg")
class Gif(Home):
    def setUp(self):
        super().setUp()
        self.fake("wl-copy", "echo \"$@\" > \"$HOME/type\"; cat > \"$HOME/clipboard\"")

    def video(self, size, seconds=1):
        gif_dir = self.run_dir / "rice-gif"
        gif_dir.mkdir(parents=True, exist_ok=True)
        file = gif_dir / "a b.mp4"
        subprocess.run(["ffmpeg", "-v", "error", "-f", "lavfi", "-i", f"testsrc=size={size}:rate=30:duration={seconds}", "-pix_fmt", "yuv420p", str(file)], check=True)
        return file

    def convert(self, size, seconds=1):
        video = self.video(size, seconds)
        r = self.run_script("record", "togif", str(video))
        self.assertEqual(r.returncode, 0, r.stderr)
        gif = self.home / "Videos/Recordings/a b.gif"
        self.assertEqual(r.stdout.strip(), str(gif))
        self.assertFalse(video.exists())
        data = gif.read_bytes()
        return data[:6], int.from_bytes(data[6:8], "little"), int.from_bytes(data[8:10], "little")

    def test_large_is_made_smaller(self):
        self.assertEqual(self.convert("1600x400"), (b"GIF89a", 800, 200))
        self.assertEqual(self.read("type"), "--type text/uri-list\n")
        self.assertEqual((self.home / "clipboard").read_bytes(), (self.home / "Videos/Recordings/a b.gif").as_uri().encode() + b"\r\n")

    def test_small_stays(self):
        self.assertEqual(self.convert("322x200"), (b"GIF89a", 322, 200))

    def test_failure_keeps_the_video(self):
        gif_dir = self.run_dir / "rice-gif"
        gif_dir.mkdir(parents=True, exist_ok=True)
        video = gif_dir / "x.mp4"
        video.write_text("not a video")
        r = self.run_script("record", "togif", str(video))
        kept = self.home / "Videos/Recordings/x.mp4"
        self.assertEqual((r.returncode, r.stdout.strip()), (1, str(kept)))
        self.assertTrue(kept.exists())
        self.assertFalse(kept.with_suffix(".gif").exists())

    def test_films_without_sound_into_a_temporary_file(self):
        self.fake("slurp", "echo '1,2 3x4'")
        self.fake("wf-recorder", "printf '%s\\n' \"$@\" > \"$HOME/args\"")
        self.env["RICE_AUDIO"] = "1"
        r = self.run_script("record", "gif")
        file = r.stdout.split("recording ", 1)[1].strip()
        self.assertTrue(file.startswith(str(self.run_dir / "rice-gif") + "/"))
        self.assertEqual(self.read("args").splitlines(), ["-r", "30", "-g", "1,2 3x4", "-f", file])


if __name__ == "__main__":
    unittest.main()
