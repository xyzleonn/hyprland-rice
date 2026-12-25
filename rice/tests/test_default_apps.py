import json, os, subprocess, tempfile, unittest
from pathlib import Path

SCRIPT = Path.home() / ".config/hypr/scripts/default-apps"
WEB = "x-scheme-handler/http;x-scheme-handler/https;text/html;"


class DefaultApps(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        self.apps = self.home / "system/applications"
        self.apps.mkdir(parents=True)
        (self.home / ".config/rice").mkdir(parents=True)
        self.env = {**os.environ, "HOME": tmp.name, "XDG_DATA_DIRS": str(self.home / "system"), "XDG_CURRENT_DESKTOP": "Hyprland"}
        for k in ("XDG_CONFIG_HOME", "XDG_DATA_HOME"):
            self.env.pop(k, None)
        self.app("firefox", "/usr/lib/firefox/firefox %u", WEB)
        self.app("helium", "helium-browser %U", WEB)
        self.app("org.files", "luciole %U", "inode/directory;")
        self.app("yazi", "yazi %f", "inode/directory;", "Terminal=true\n")

    def app(self, name, command, mime, extra=""):
        (self.apps / f"{name}.desktop").write_text(
            f"[Desktop Entry]\nType=Application\nName={name}\nExec={command}\nMimeType={mime}\n{extra}\n[Desktop Action new]\nName=New\nExec=other --new\n")

    def run_with(self, ok=True, **settings):
        (self.home / ".config/rice/settings.json").write_text(json.dumps(settings))
        r = subprocess.run([str(SCRIPT)], capture_output=True, text=True, env=self.env)
        self.assertEqual(r.returncode == 0, ok, r.stderr)
        file = self.home / ".config/mimeapps.list"
        lines = file.read_text().splitlines() if file.exists() else []
        return dict(l.split("=", 1) for l in lines if "=" in l)

    def test_browser_by_path(self):
        got = self.run_with(browser="/usr/lib/firefox/firefox")
        for m in ("x-scheme-handler/http", "x-scheme-handler/https", "text/html", "x-scheme-handler/about", "x-scheme-handler/unknown"):
            self.assertEqual(got[m], "firefox.desktop")

    def test_by_name_with_arguments_and_by_id(self):
        self.assertEqual(self.run_with(browser="firefox --private-window")["text/html"], "firefox.desktop")
        self.assertEqual(self.run_with(browser="helium")["text/html"], "helium.desktop")

    def test_files(self):
        self.assertEqual(self.run_with(files="luciole")["inode/directory"], "org.files.desktop")

    def test_app_in_the_terminal(self):
        self.assertEqual(self.run_with(files="foot yazi")["inode/directory"], "yazi.desktop")

    def test_other_entries_stay(self):
        (self.home / ".config/mimeapps.list").write_text("[Default Applications]\nx-scheme-handler/discord=vesktop.desktop\ntext/html=helium.desktop\n")
        got = self.run_with(browser="firefox")
        self.assertEqual((got["x-scheme-handler/discord"], got["text/html"]), ("vesktop.desktop", "firefox.desktop"))

    def test_unknown_app_changes_nothing_but_the_rest_is_set(self):
        got = self.run_with(ok=False, browser="nonsense", files="luciole")
        self.assertNotIn("text/html", got)
        self.assertEqual(got["inode/directory"], "org.files.desktop")

    def test_app_that_is_no_browser(self):
        self.assertNotIn("text/html", self.run_with(ok=False, browser="luciole"))


if __name__ == "__main__":
    unittest.main()
