import functools, http.server, os, subprocess, tempfile, threading, unittest
from pathlib import Path

SCRIPTS = Path.home() / ".config/hypr/scripts"


class SetAvatar(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name)
        for d in ("bin", "login", "pics", ".config/hypr", ".config/rice", ".local/state/rice"):
            (self.home / d).mkdir(parents=True)
        fake = self.home / "bin/notify-send"
        fake.write_text('#!/bin/sh\necho "$*" >> "$HOME/notified"\n')
        fake.chmod(0o755)
        (self.home / ".config/rice/settings.json").write_text("{}")
        (self.home / ".local/state/rice/colors.json").write_text("{}")
        self.env = {**os.environ, "HOME": str(self.home), "PATH": f"{fake.parent}:{os.environ['PATH']}",
            "RICE_GREETER_DIR": str(self.home / "login")}
        self.face = self.home / ".face"

    def picture(self, name, size="300x200", *more):
        path = self.home / "pics" / name
        subprocess.run(["magick", "-size", size, "xc:red", *more, str(path)], check=True)
        return path

    def run_script(self, arg, name="set-avatar"):
        return subprocess.run([str(SCRIPTS / name), str(arg)], capture_output=True, text=True, env=self.env)

    def info(self):
        return subprocess.run(["magick", "identify", "-format", "%m %wx%h", str(self.face)], capture_output=True, text=True).stdout

    def test_crops_the_middle(self):
        # blue sides that must be gone
        p = self.picture("wide.png", "900x300", "-fill", "blue", "-draw", "rectangle 0,0 299,299 rectangle 600,0 899,299")
        r = self.run_script(p)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.info(), "PNG 512x512")
        blue = subprocess.run(["magick", str(self.face), "-crop", "490x490+11+11", "-format", "%[fx:mean.b]", "info:"], capture_output=True, text=True)
        self.assertLess(float(blue.stdout), 0.01)

    def test_reaches_lock_and_login_screen(self):
        self.run_script(self.picture("a.jpg"))
        self.assertIn(f"path = {self.face}", (self.home / ".config/hypr/hyprlock.conf").read_text())
        self.assertEqual((self.home / "login/face").read_bytes(), self.face.read_bytes())

    def test_dropped_address_with_special_signs(self):
        p = self.picture("mein bild #1 ü.webp")
        self.assertEqual(self.run_script(p.as_uri()).returncode, 0)
        self.assertTrue(self.face.exists())
        self.assertTrue(p.exists())

    def test_from_the_web(self):
        self.picture("web.png")
        handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(self.home / "pics"))
        handler.log_message = lambda *a: None
        with http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
            threading.Thread(target=server.serve_forever, daemon=True).start()
            r = self.run_script(f"http://127.0.0.1:{server.server_port}/web.png?size=1")
            server.shutdown()
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.info(), "PNG 512x512")

    def test_bad_input_keeps_the_old_picture(self):
        self.run_script(self.picture("a.png"))
        before = self.face.read_bytes()
        text = self.home / "pics/text.png"
        text.write_text("not a picture")
        broken = self.home / "pics/broken.png"
        broken.write_bytes(self.picture("b.png").read_bytes()[:60])
        for bad in (text, broken, self.home / "missing.png", "ftp://x/y.png", ""):
            self.assertNotEqual(self.run_script(bad).returncode, 0, bad)
        self.assertEqual(self.face.read_bytes(), before)
        self.assertEqual(len((self.home / "notified").read_text().splitlines()), 5)
        self.assertEqual([p.name for p in self.home.glob(".face*")], [".face"])

    def test_link_target_is_not_overwritten(self):
        own = self.picture("own.png")
        before = own.read_bytes()
        self.face.symlink_to(own)
        self.run_script(self.picture("new.jpg"))
        self.assertEqual(own.read_bytes(), before)
        self.assertFalse(self.face.is_symlink())

    def test_remove(self):
        self.run_script(self.picture("a.png"))
        self.assertEqual(self.run_script("--remove").returncode, 0)
        self.assertFalse(self.face.exists())
        self.assertFalse((self.home / "login/face").exists())
        self.assertNotIn("/.face", (self.home / ".config/hypr/hyprlock.conf").read_text())

    def test_wallpaper_import_still_works(self):
        p = self.picture("tapete 1.png")
        r = self.run_script(p.as_uri(), "import-wallpaper")
        self.assertEqual(r.stdout.strip(), str(self.home / "Pictures/Wallpapers/tapete 1.png"))
        self.assertNotEqual(self.run_script("ftp://x", "import-wallpaper").returncode, 0)


if __name__ == "__main__":
    unittest.main()
