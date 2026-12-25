import json, os, shutil, signal, subprocess, tempfile, time, unittest
from email.utils import formatdate
from pathlib import Path

CONF = Path(__file__).resolve().parents[2]
SCRIPTS = CONF / "hypr/scripts"


class Home(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name).resolve()
        self.bin = self.home / "bin"
        self.bin.mkdir()
        self.env = {k: v for k, v in os.environ.items() if not k.startswith(("XDG_", "GIT_", "RICE_"))} | {"HOME": str(self.home), "PATH": f"{self.bin}:{os.environ['PATH']}"}

    def fake(self, name, script):
        (self.bin / name).write_text("#!/bin/sh\n" + script)
        (self.bin / name).chmod(0o755)

    def run_script(self, *args, stdin="", **env):
        return subprocess.run([str(SCRIPTS / args[0]), *args[1:]], input=stdin, env=self.env | env, capture_output=True, text=True, timeout=30)


def item(title, day, text="", link="https://archlinux.org/news/x/"):
    return f"<item><title>{title}</title><link>{link}</link><description>{text}</description><pubDate>{day} Dec 2026 10:00:00 +0000</pubDate></item>"


class Updates(Home):
    def setUp(self):
        super().setUp()
        (self.home / "feed").write_text("<rss><channel></channel></rss>")
        (self.home / "pacman.log").write_text("[2026-12-01T10:00:00+0100] [PACMAN] starting full system upgrade\n"
            "[2026-12-10T10:00:00+0100] [PACMAN] starting full system upgrade\n[2026-12-10T10:01:00+0100] [ALPM] transaction completed\n"
            "[2026-12-20T10:00:00+0100] [PACMAN] Running 'pacman -Syu'\n[2026-12-20T10:00:00+0100] [PACMAN] starting full system upgrade\n"  # called off
            "[2026-12-21T10:00:00+0100] [PACMAN] Running 'pacman -S x'\n[2026-12-21T10:00:00+0100] [ALPM] transaction completed\n")
        self.env |= {"RICE_PACMAN_LOG": str(self.home / "pacman.log")}
        self.fake("curl", 'echo "$@" >> "$HOME/curl"; cat "$HOME/feed"')

    def feed(self, *items):
        (self.home / "feed").write_text(f"<rss version='2.0'><channel>{''.join(items)}</channel></rss>")

    def listed(self, **env):
        self.fake("checkupdates", "exit 2")
        self.fake("paru", "exit 1")
        return json.loads(self.run_script("updates", "list", **env).stdout)

    def test_news(self):
        self.feed(item("glibc &gt;= 3 requires manual intervention", "20"), item("Calm", "12", "&lt;p&gt;You &lt;b&gt;requires&lt;/b&gt; nothing&lt;/p&gt;"),
                  item("Split", "13", "&lt;p&gt;This needs Manual &lt;em&gt;Intervention&lt;/em&gt;.&lt;/p&gt;"), item("Before the upgrade", "05"),
                  item("Elsewhere", "20", link="https://archlinux.org.example.com/a"), item("Plain http", "20", link="http://archlinux.org/a"))
        r = self.listed()
        self.assertEqual(r["newsProblem"], "")
        self.assertEqual([(n["title"], n["date"], n["manual"]) for n in r["news"]],
            [("glibc >= 3 requires manual intervention", "2026-12-20", True), ("Calm", "2026-12-12", False), ("Split", "2026-12-13", True)])
        self.assertIn("https://archlinux.org/feeds/news/", (self.home / "curl").read_text())

    def test_since_the_last_upgrade(self):
        self.feed(item("Early", "05"), item("Late", "20"))
        self.assertEqual([n["title"] for n in self.listed()["news"]], ["Late"])
        (self.home / "pacman.log").write_text("[2026-12-01 10:00] [ALPM] starting full system upgrade\n[2026-12-01 10:01] [ALPM] transaction completed\n")
        self.assertEqual([n["title"] for n in self.listed()["news"]], ["Early", "Late"])
        # without a log the last 30 days, whenever this runs
        now = formatdate(time.time() - 86400)
        old = formatdate(time.time() - 40 * 86400)
        self.feed(*(f"<item><title>{t}</title><link>https://archlinux.org/a</link><pubDate>{d}</pubDate></item>" for t, d in (("new", now), ("old", old))))
        self.assertEqual([n["title"] for n in self.listed(RICE_PACMAN_LOG=str(self.home / "none"))["news"]], ["new"])

    def test_news_failure_keeps_the_list(self):
        for script in ("exit 22", "echo '<rss>broken'", "head -c 3000000 /dev/zero"):
            self.fake("curl", script)
            r = self.listed()
            self.assertEqual((r["news"], r["problem"]), ([], ""))
            self.assertIn("could not be loaded", r["newsProblem"])

    def upgrade(self, code=0, stdin="\n\n", built=True, build=0):
        self.fake("curl", 'echo news >> "$HOME/order"; cat "$HOME/feed"')
        self.fake("paru", f'echo "paru $*" >> "$HOME/order"; exit {code}')
        self.fake("pacman", '[ "$2" = snap-pac ]') # snap-pac is there, so no snapshot by hand
        folder = self.home / ".config/rice/hyprbars"
        folder.mkdir(parents=True, exist_ok=True)
        (folder / "build").write_text(f'#!/bin/sh\necho "build $*" >> "$HOME/order"; exit {build}\n')
        (folder / "build").chmod(0o755)
        if built:
            (self.home / ".local/share/rice/hyprbars").mkdir(parents=True, exist_ok=True)
        (self.home / "order").write_text("")
        out = self.run_script("updates", "run", stdin=stdin).stdout
        return out, (self.home / "order").read_text().splitlines()

    def test_run(self):
        self.feed(item("x requires manual intervention", "20"))
        out, order = self.upgrade()
        self.assertEqual(order, ["news", "paru -Syu", "build --installed"])
        self.assertLess(out.index("Needs manual steps: x"), out.index("Enter goes on"))
        self.assertIn("https://archlinux.org/news/x/", out)
        self.assertIn("ready for the next login", out)
        # no answer: nothing is updated
        self.assertEqual(self.upgrade(stdin="")[1], ["news"])

    def test_run_without_news_or_bars(self):
        out, order = self.upgrade(built=False)
        self.assertEqual(order, ["news", "paru -Syu"])
        self.assertNotIn("Enter goes on", out)

    def test_run_failures(self):
        self.assertEqual(self.upgrade(code=1)[1], ["news", "paru -Syu", "build --installed"])
        self.assertIn("could not be built", self.upgrade(build=1)[0])
        (self.home / "feed").write_text("")
        out, order = self.upgrade()
        self.assertIn("could not be loaded", out)
        self.assertEqual(order[1], "paru -Syu")

    def test_waiting(self):
        self.fake("checkupdates", "printf 'linux 1 -> 2\\nmesa 3 -> 4\\n'")
        self.fake("paru", "[ \"$1\" = -Qua ] && echo 'spicetify-cli 1 -> 2'")
        self.assertEqual(json.loads(self.run_script("updates", "list").stdout), {"repo": ["linux", "mesa"], "aur": ["spicetify-cli"], "problem": "", "news": [], "newsProblem": ""})
        self.fake("checkupdates", "exit 2") # nothing to do
        self.fake("paru", "exit 1")
        self.assertEqual(json.loads(self.run_script("updates", "list").stdout), {"repo": [], "aur": [], "problem": "", "news": [], "newsProblem": ""})
        self.fake("checkupdates", "exit 1")
        self.assertIn("could not", json.loads(self.run_script("updates", "list").stdout)["problem"])


@unittest.skipUnless(shutil.which("bash"), "needs bash")
class TitleBars(Home):
    def build(self, *args):
        return subprocess.run([str(CONF / "rice/hyprbars/build"), *args], env=self.env, capture_output=True, text=True, timeout=30)

    def test_for_the_installed_hyprland(self):
        commit = "a" * 40
        self.fake("hyprctl", "exit 1") # not needed
        self.fake("pkg-config", "true")
        self.fake("cpp", f"echo '#define GIT_COMMIT_HASH \"{commit}\"'")
        self.fake("git", f"[ \"$1\" = clone ] && mkdir -p \"$4/hyprbars\" && echo '  [\"{commit}\", \"bbbb\"],' > \"$4/hyprpm.toml\"; exit 0")
        self.fake("make", 'echo built >> "$HOME/made"; echo so > "$3/hyprbars.so"')
        r = self.build("--installed")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertTrue((self.home / f".local/share/rice/hyprbars/{commit}.so").exists())
        self.assertIn("Already there", self.build("--installed").stdout)
        self.assertEqual(self.build("--force", "--installed").returncode, 0)
        self.assertEqual((self.home / "made").read_text().split(), ["built"] * 2)
        self.assertNotEqual(self.build().returncode, 0) # without --installed it asks the running one


class Modes(Home):
    def test_starts_only_what_is_missing(self):
        clients = json.dumps([{"class": "firefox", "workspace": {"id": 1}}, {"class": "foot", "workspace": {"id": -98}}])
        self.fake("hyprctl", f"[ \"$1\" = clients ] && echo '{clients}' || printf '%s\\n' \"$2\" >> \"$HOME/sent\"")
        self.assertEqual(json.loads(self.run_script("modes", "open").stdout), [{"class": "firefox", "workspace": 1}])
        wanted = [{"class": "Firefox", "command": ["firefox"], "workspace": 1}, {"class": "Firefox", "command": ["firefox", "--new-window"], "workspace": 2},
                  {"class": "code", "command": ["code", 'a "b" \\c'], "workspace": 3}]
        self.assertEqual(self.run_script("modes", "start", stdin=json.dumps(wanted)).returncode, 0)
        self.assertEqual((self.home / "sent").read_text().splitlines(), [
            'hl.dsp.exec_cmd("firefox --new-window", { workspace = "2 silent" })',
            'hl.dsp.exec_cmd("code \'a \\"b\\" \\\\c\'", { workspace = "3 silent" })'])


class Record(Home):
    def test_command(self):
        self.fake("wf-recorder", "printf '%s\\n' \"$@\" > \"$HOME/args\"")
        self.fake("wpctl", "echo '  * node.name = \"alsa_output.usb\"'")
        r = self.run_script("record", "screen", "DP-1", RICE_AUDIO="1")
        self.assertEqual(r.returncode, 0, r.stderr)
        file = r.stdout.split("recording ", 1)[1].strip()
        self.assertTrue(file.startswith(str(self.home / "Videos/Recordings/")) and file.endswith(".mp4"))
        self.assertEqual((self.home / "args").read_text().splitlines(), ["-r", "60", "-o", "DP-1", "--audio=alsa_output.usb.monitor", "-f", file])

    def test_cancelled_area(self):
        self.fake("wf-recorder", "touch \"$HOME/ran\"")
        self.fake("slurp", "exit 1")
        self.assertEqual(self.run_script("record", "area").stdout, "")
        self.assertFalse((self.home / "ran").exists())

    def test_voice(self):
        self.fake("wf-recorder", "touch \"$HOME/ran\"")
        self.fake("slurp", "echo 640x360+10+20")
        self.fake("gpu-screen-recorder", "printf '%s\\n' \"$@\" > \"$HOME/args\"")
        tail = ["-f", "60", "-c", "mp4", "-ac", "aac", "-a"]
        self.run_script("record", "screen", "DP-1", RICE_AUDIO="1", RICE_VOICE="1")
        self.assertEqual((self.home / "args").read_text().splitlines()[:-2], ["-w", "DP-1", *tail, "default_output|default_input"])
        file = self.run_script("record", "area", RICE_VOICE="1").stdout.split("recording ", 1)[1].strip()
        self.assertEqual((self.home / "args").read_text().splitlines(), ["-w", "region", "-region", "640x360+10+20", *tail, "default_input", "-o", file])
        self.assertFalse((self.home / "ran").exists())


class Replay(Home):
    def test_command(self):
        self.fake("gpu-screen-recorder", "printf '%s\\n' \"$@\" > \"$HOME/args\"")
        self.assertEqual(self.run_script("replay", "run", "DP-1", "30", RICE_AUDIO="1", RICE_VOICE="0").returncode, 0)
        args = (self.home / "args").read_text().splitlines()
        self.assertEqual(args[:2] + args[args.index("-r"):args.index("-r") + 2], ["-w", "DP-1", "-r", "30"])
        self.assertEqual(args[args.index("-a") + 1], "default_output")
        self.assertEqual(args[args.index("-sc") + 1], str(SCRIPTS / "replay"))
        self.assertTrue((self.home / "Videos/Clips").is_dir())
        self.run_script("replay", "run", "DP-1", "30", RICE_AUDIO="0", RICE_VOICE="0")
        self.assertNotIn("-a", (self.home / "args").read_text().splitlines())
        self.assertEqual(self.run_script("replay", "run", "DP-1", "x").returncode, 2)

    @unittest.skipIf(shutil.which("gpu-screen-recorder"), "it is installed")
    def test_missing(self):
        self.assertEqual(self.run_script("replay", "run", "DP-1", "30").returncode, 127)

    def test_saved(self):
        clip = self.home / "a b.mp4"
        clip.touch()
        self.fake("notify-send", "echo copy")
        self.fake("pw-play", "")
        self.fake("wl-copy", "cat > \"$HOME/clipboard\"")
        self.assertEqual(self.run_script("replay", str(clip), "replay").returncode, 0)
        self.assertEqual((self.home / "clipboard").read_bytes(), clip.as_uri().encode() + b"\r\n")


@unittest.skipUnless(shutil.which("git"), "needs git")
class Backup(Home):
    def setUp(self):
        super().setUp()
        self.conf, self.git_dir, self.remote = self.home / ".config", self.home / ".local/share/rice.git", self.home / "remote.git"
        (self.conf / "rice").mkdir(parents=True)
        subprocess.run(["git", "init", "-q", "--bare", self.remote], check=True, env=self.env)
        subprocess.run(["git", "init", "-q", "--bare", "-b", "main", self.git_dir], check=True, env=self.env)
        for key, value in {"user.name": "t", "user.email": "t@t", "remote.origin.url": "https://github.com/me/rice.git", "remote.origin.pushurl": str(self.remote)}.items():
            self.git("config", key, value)
        (self.conf / "a.conf").write_text("1")
        self.git("add", "a.conf")
        self.git("commit", "-qm", "a")
        (self.conf / "rice/settings.json").write_text(json.dumps({"dark": True, "placeName": "Hamburg", "launchPins": [{"key": "file /x"}],
            "launchKeys": [{"key": "g", "text": "https://g/{query}"}, {"key": "iban", "text": "DE00 1234"}]}))
        (self.conf / "secret-new-file").write_text("x")

    def git(self, *args):
        return subprocess.run(["git", f"--git-dir={self.git_dir}", f"--work-tree={self.conf}", *args], cwd=self.conf, env=self.env, check=True, capture_output=True, text=True).stdout

    def pushed(self):
        return subprocess.run(["git", f"--git-dir={self.remote}", "ls-tree", "-r", "--name-only", "main"], capture_output=True, text=True, env=self.env).stdout.split()

    def save(self):
        return json.loads(self.run_script("rice-backup", "save").stdout)

    def test_saves_changes_and_settings_when_private(self):
        self.fake("gh", "echo true")
        (self.conf / "a.conf").write_text("2")
        self.assertEqual(json.loads(self.run_script("rice-backup", "status").stdout)["changed"], ["a.conf"])
        self.assertEqual(self.save(), {"ok": True, "text": "Saved to GitHub."})
        self.assertEqual(self.pushed(), ["a.conf", "rice/backup/settings.json"])
        self.assertEqual(json.loads((self.conf / "rice/backup/settings.json").read_text()), {"dark": True, "launchKeys": [{"key": "g", "text": "https://g/{query}"}]})

    def test_no_settings_when_not_sure(self):
        self.fake("gh", "exit 1")
        self.assertIn("Without the settings", self.save()["text"])
        self.assertEqual(self.pushed(), ["a.conf"])

    def test_not_from_a_test_version(self):
        self.git("checkout", "-q", "--detach")
        r = self.save()
        self.assertFalse(r["ok"])
        self.assertIn("rice-git checkout main", r["text"])


class Search(Home):
    def test_takes_fd_along(self):
        self.fake("fd", 'echo $$ > "$HOME/pid"; exec sleep 30')
        job = subprocess.Popen([str(SCRIPTS / "search-files"), "--", "abc"], env=self.env, stdout=subprocess.DEVNULL)
        pid = self.home / "pid"
        for _ in range(100):
            if pid.exists() and pid.read_text().strip():
                break
            time.sleep(0.05)
        job.terminate()
        job.wait(5)
        time.sleep(0.2)
        stat = Path(f"/proc/{pid.read_text().strip()}/stat")
        self.assertTrue(not stat.exists() or stat.read_text().rpartition(")")[2].split()[0] == "Z")


class Clips(Home):
    def clips(self, *args, **env):
        return json.loads(self.run_script("clips", *args, **env).stdout)

    def test_pins(self):
        (self.home / "7").write_bytes(b"two  lines\n" + b"x" * 200)
        (self.home / "8").write_bytes(b"\x89PNG\r\n\x1a\n" + bytes(3000))
        self.fake("cliphist", '[ "$1" = decode ] && cat "$HOME/$(cat)"')
        self.fake("wl-copy", 'echo "$@" > "$HOME/args"; cat > "$HOME/copied"')
        self.assertEqual(self.clips("list"), [])
        self.clips("add", RICE_ID="7")
        self.clips("add", RICE_ID="7")
        text = self.clips("list")[0]
        self.assertEqual((text["text"], text["image"]), ("two lines " + "x" * 90 + "…", False))
        time.sleep(0.02)
        both = self.clips("add", RICE_ID="8")
        self.assertEqual([p["image"] for p in both], [True, False])
        self.assertEqual(os.stat(both[0]["file"]).st_mode & 0o077, 0)
        self.run_script("clips", "copy", text["id"])
        self.assertEqual((self.home / "copied").read_bytes(), (self.home / "7").read_bytes())
        self.run_script("clips", "copy", both[0]["id"])
        self.assertEqual((self.home / "args").read_text(), "--type image/png\n")
        self.assertNotEqual(self.run_script("clips", "remove", "../../ai-limits.json").returncode, 0)
        self.assertEqual(self.clips("remove", text["id"]), both[:1])


if __name__ == "__main__":
    unittest.main()
