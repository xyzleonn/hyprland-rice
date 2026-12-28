import json, os, re, shutil, signal, subprocess, tempfile, time, unittest
from datetime import date, timedelta
from pathlib import Path

CONF = Path(__file__).resolve().parents[2]
SCRIPTS = CONF / "hypr/scripts"


class Home(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name).resolve()
        self.env = {k: v for k, v in os.environ.items() if not k.startswith("XDG_")} | {"HOME": str(self.home)}

    def run_script(self, *args, **env):
        return subprocess.run(list(map(str, [SCRIPTS / args[0], *args[1:]])), env=self.env | env, capture_output=True, text=True, timeout=30)


class Calc(Home):
    def run_script(self, name, *args, **env):
        # RICE_CALC=/path/to/binary runs these tests against another build of calc
        return super().run_script(os.environ.get("RICE_CALC") or name, *args, **env)

    def ask(self, text, **env):
        r = self.run_script("calc", text, **env)
        self.assertEqual((r.returncode, r.stderr), (0, ""), text)
        answers = [json.loads(line) for line in r.stdout.splitlines()]
        self.assertEqual({a.pop("for") for a in answers}, {text})
        self.assertEqual(answers.pop(), {})  # done
        return answers

    def test_sums_and_units(self):
        for text, copy in {"(3 + 4) * 1,5": "10.5", "50 + 10%": "55", "80 - 15%": "68", "20% of 80": "16", "0.1+0.2": "0.3", "-2^2": "-4", "2(3+4)": "14", "5!": "120",
                           "2 x 4": "8", "sqrt(16)+1": "5", "log(100)": "2", "1.234,5+1": "1235.5", "(3+4": "7", "255 to hex": "0xff", "0xff in dec": "255",
                           "10 km to m": "10000", "5 in in cm": "12.7", "20 c in f": "68", "-10 c to f": "14", "1.5 h to min": "90", "1 gib to mib": "1024", "1.234.567 + 1": "1234568", "1,000,000 * 2": "2000000", "2.500 * 2": "5000", "0.500 * 2": "1", "1.234 * 2": "2.468",
                           "1/2 cup to ml": "118.2941", "1e3 m to km": "1", "2 cups to ml": "473.1765", "5 kg in pfund": "10", "200 ft2 in m2": "18.58061", "20 grad in f": "68", "$ 5+5": None}.items():
            with self.subTest(text=text):
                self.assertEqual([a["copy"] for a in self.ask(text)], [copy] if copy else [])

    def test_no_sum(self):
        for text in ("5", "firefox", "7-zip", "c++", "3d model", "2026-12-24", "1/0", "9^9^9", "999!", "3 to 4", "5 km to kg", "how to", "-", "", "5*",
                     "__import__('os')", "(" * 150, "-400 c to f"):
            with self.subTest(text=text):
                self.assertEqual(self.ask(text), [])

    def test_dates(self):
        soon = lambda n: (date.today() + timedelta(days=n)).isoformat()
        for text, copy in {"in 6 weeks": soon(42), "today + 45 days": soon(45), "vor 3 tagen": soon(-3), "5 days ago": soon(-5), "2026-01-31 + 1 month": "2026-02-28", "24.12.2026 - 1 year": "2025-12-24",
                           "2026-01-01 to 2026-03-01": "59", "days until " + soon(12): "12", "days since " + soon(-9): "9", "1. märz 2027 bis 4 mar 2027": "3",
                           "days until 30.2.2027": None, "in 99999 years": None, "1.2 to 1.3": None}.items():
            with self.subTest(text=text):
                self.assertEqual([a["copy"] for a in self.ask(text)], [copy] if copy else [])

    def test_time_elsewhere(self):
        # Tokyo has no summer time
        for text, shown in {"15:00 in tokyo": "00:00", "3pm in Japan": "00:00", "9 uhr in tokio": "18:00", "15:00 in nowhere": None, "15 in tokyo": None}.items():
            with self.subTest(text=text):
                self.assertEqual([a["text"] for a in self.ask(text, TZ="UTC0")], [shown] if shown else [])
        self.assertRegex(self.ask("time in san francisco", TZ="UTC0")[0]["hint"], "^San Francisco, .* [78] h behind$")

    def test_big_numbers_are_grouped_but_copied_plain(self):
        self.assertEqual(self.ask("1000000*3"), [{"text": "3\u202f000\u202f000", "copy": "3000000", "hint": ""}])

    def test_money(self):
        rates, saved = self.home / "rates.xml", self.home / ".cache/rice/rates.json"
        here = {"RICE_RATES_URL": rates.as_uri()}
        self.assertEqual(self.ask("100 usd to eur", **here)[0]["text"], "No exchange rates")
        rates.write_text("<Cube time='2026-12-23'><Cube currency='USD' rate='1.25'/><Cube currency='GBP' rate='0.8'/></Cube>")
        self.assertEqual(self.ask("100 usd to eur", **here), [{"text": "80.00 EUR", "copy": "80.00", "hint": "ECB rate of 2026-12-23"}])
        rates.unlink()  # from now on they are saved
        self.assertEqual([a["copy"] for a in self.ask("$100 in £", **here)], ["64.00"])
        old = json.loads(saved.read_text()) | {"got": time.time() - 90_000}
        saved.write_text(json.dumps(old))
        self.assertEqual([a["copy"] for a in self.ask("100€ to usd", **here)], ["125.00"])
        rates.write_text("<Cube time='2026-12-24'><Cube currency='USD' rate='1.5'/></Cube>")
        self.assertEqual([a["copy"] for a in self.ask("100€ to usd", **here)], ["125.00", "150.00"])


@unittest.skipUnless(shutil.which("fd"), "needs fd")
class SearchFiles(Home):
    def setUp(self):
        super().setUp()
        for f in ("Documents/invoice.pdf", "Documents/2024/my invoice.pdf", "Documents/2024/preinvoice.txt", "Work/invoice/notes.md", ".config/app/invoice.conf",
                  "code/node_modules/invoice.js", "Bilder/Übersicht (1).png", "a+b.txt", "-rf.txt"):
            (self.home / f).parent.mkdir(parents=True, exist_ok=True)
            (self.home / f).write_text("x")

    def find(self, *args):
        r = self.run_script("search-files", *args)
        self.assertEqual((r.returncode, r.stderr), (0, ""), args)
        return [str(Path(f["path"]).relative_to(self.home)) for f in json.loads(r.stdout)["files"]]

    def test_best_first(self):
        self.assertEqual(self.find("--", "invoice"), ["Work/invoice", "Documents/invoice.pdf", "Documents/2024/my invoice.pdf", "Documents/2024/preinvoice.txt"])

    def test_every_word_counts(self):
        self.assertEqual(self.find("--", "2024", "INVOICE", "my"), ["Documents/2024/my invoice.pdf"])
        self.assertEqual(self.find("--", "invoice/notes"), ["Work/invoice/notes.md"])
        self.assertEqual(self.find("--", "nothing", "invoice"), [])

    def test_hidden(self):
        self.assertIn(".config/app/invoice.conf", self.find("--hidden", "--", "invoice"))
        self.assertIn(".config/app/invoice.conf", self.find("--", ".config", "invoice"))
        self.assertEqual(sorted(self.find("--", ".pdf")), ["Documents/2024/my invoice.pdf", "Documents/invoice.pdf"])

    def test_paths_and_patterns(self):
        for word in (str(self.home / "Documents/invoice"), "~/Documents/invoice", "documents/invoice"):
            self.assertEqual(self.find("--", word), ["Documents/invoice.pdf"], word)
        self.assertEqual(self.find("--", "*.txt", "prein*"), ["Documents/2024/preinvoice.txt"])

    def test_ignored_by_git_is_still_a_file(self):
        subprocess.run(["git", "init", "-q", self.home / "code"], check=True)
        (self.home / "code/.gitignore").write_text("*.iso")
        (self.home / "code/disk.iso").touch()
        self.assertEqual(self.find("--", "disk"), ["code/disk.iso"])

    def test_odd_names(self):
        self.assertEqual(self.find("--", "übersicht", "(1)"), ["Bilder/Übersicht (1).png"])
        self.assertEqual(self.find("--", "a+b"), ["a+b.txt"])
        self.assertEqual(self.find("--", "-rf"), ["-rf.txt"])

    def test_without_words_the_last_changed(self):
        for f in self.home.rglob("*"):
            os.utime(f, (time.time() - 5000,) * 2)
        os.utime(self.home / "a+b.txt")
        os.utime(self.home / "Documents/invoice.pdf", (1, 1))
        found = self.find()
        self.assertEqual(found[0], "a+b.txt")
        self.assertNotIn("Documents/invoice.pdf", found)

    def test_other_folders(self):
        with tempfile.TemporaryDirectory() as other:
            (Path(other) / "invoice-old.pdf").touch()
            r = self.run_script("search-files", "--also=" + other, "--also=/does/not/exist", "--", "invoice-old")
        self.assertEqual([(f["name"], f["folder"], f["icon"]) for f in json.loads(r.stdout)["files"]], [("invoice-old.pdf", other, "application-pdf")])


@unittest.skipUnless(shutil.which("rg"), "needs ripgrep")
class InsideFiles(Home):
    def test_text(self):
        for f, text in {"a.txt": "one\ntwo\n  The secret: (x) is here\nsecret: (x)", "deep/b.md": "nothing", "node_modules/c.js": "secret: (x)", ".hidden": "secret: (x)", "bin": "secret: (x)\0\1"}.items():
            (self.home / f).parent.mkdir(exist_ok=True)
            (self.home / f).write_text(text)
        ask = lambda *a: json.loads(self.run_script("search-files", "--inside", *a).stdout)
        found = ask("--", "SECRET:", "(x)")
        self.assertEqual((found["for"], [(f["name"], f["line"], f["text"]) for f in found["files"]]), ("SECRET: (x)", [("a.txt", 3, "The secret: (x) is here")]))
        self.assertEqual({f["name"] for f in ask("--hidden", "--", "secret:")["files"]}, {"a.txt", ".hidden"})
        self.assertEqual(ask("--", "--nothing")["files"], [])


class Programs(Home):
    def test_quit(self):
        program = self.home / "some-program"
        shutil.copy(shutil.which("sleep"), program)
        runs = [subprocess.Popen([program, "60"]) for _ in range(3)]
        self.addCleanup(lambda: [p.kill() or p.wait() for p in runs])
        time.sleep(0.3)
        mine = {p["name"]: p["count"] for p in json.loads(self.run_script("programs", "list").stdout)}
        self.assertEqual(mine.get("some-program"), 3)
        self.assertFalse({"Hyprland", "qs", "systemd", "bash"} & mine.keys())
        self.run_script("programs", "quit", "some-program")
        self.assertEqual([p.wait(5) for p in runs], [-signal.SIGTERM] * 3)


class Small(Home):
    def test_emoji(self):
        found = {e["text"]: e for e in json.loads(self.run_script("emoji").stdout)}
        self.assertEqual(found["❤\ufe0f"]["name"], "Red heart")
        self.assertIn("laugh", found["😂"]["words"])
        self.assertIn("Germany", found["🇩🇪"]["name"])
        self.assertTrue({"→", "ä", "€", "🚀"} <= found.keys())

    def test_quick_note(self):
        self.assertEqual(self.run_script("notes", "add", " --buy $(milk) ").returncode, 0)
        self.assertEqual([n["text"] for n in json.loads(self.run_script("notes", "list").stdout)], ["--buy $(milk)\n"])
        self.assertNotEqual(self.run_script("notes", "add", " ").returncode, 0)


PAGE = """import Quickshell
import QtQuick
ShellRoot {
    readonly property bool early: Config.ready
    function say(n, v) { console.log("SAY" + JSON.stringify([n, v]) + "END"); }
    Timer { interval: 500; running: true; onTriggered: {
        say("timers", TIMES.map(t => { const p = Timers.parse(t); return p ? [p.seconds, p.name] : null; }));
        say("rates", ["code", "Code Runner", "Visual Studio Code", "Barcode", "Editor"].map(n => Apps.rate(n, "code", "code")));
        say("initials", Apps.rate("Visual Studio Code", "", "vsc"));
        say("defaults", ["launchHide", "launchHidden", "launchFolders", "launchWeb", "launchKeys", "launchPins"].filter(k => JSON.stringify(Config.s[k]) !== JSON.stringify(Config.defaults[k])));
        say("pages", Pages.all.map(p => p.file));
        say("commands", Commands.all.filter(c => !c.name || !c.icon || !c.mode && !c.run).length);
        Apps.took("fire", "app firefox"); Qt.callLater(() => Apps.took("fi", "page Files"));
        say("powers", Commands.all.filter(c => ["Log off", "Reboot", "Power off", "Empty trash"].includes(c.name) && c.sure).length);
        Timers.add(600, "tea"); Timers.add(60, "");
        then.start();
    } }
    Timer { id: then; interval: 200; onTriggered: { say("usual", [Apps.usual("fire", true), Apps.usual("fi", true), Apps.usual("fir", true), Apps.usual("fir", false), Apps.usual("f", true)]); say("list", Timers.list.map(t => t.name)); Qt.quit(); } }
}
"""
TIMES = {"10": [600, ""], "10m tea": [600, "tea"], "1h30": [5400, ""], "1h 30m eggs": [5400, "eggs"], "90 s": [90, ""], "1,5 h break": [5400, "break"], "5 min": [300, ""],
         "10 eggs": [600, "eggs"], "10m 2 eggs": [600, "2 eggs"], "2 Stunden": [7200, ""], "tea": None, "": None, "0": None, "9999h": None}


@unittest.skipUnless(shutil.which("qs"), "needs quickshell")
class Shell(Home):
    def test_logic(self):
        conf = self.home / ".config"
        shutil.copytree(CONF / "quickshell", conf / "quickshell")
        (conf / "rice").mkdir()
        (conf / "rice/settings.json").write_text("{}")
        (self.home / ".local/state/rice").mkdir(parents=True)
        (conf / "quickshell/test.qml").write_text(PAGE.replace("TIMES", json.dumps(list(TIMES))))
        env = {k: v for k, v in self.env.items() if k != "HYPRLAND_INSTANCE_SIGNATURE"} | {"QT_QPA_PLATFORM": "offscreen"}
        r = subprocess.run(["qs", "-p", str(conf / "quickshell/test.qml")], env=env, capture_output=True, text=True, timeout=30)
        said = dict(json.loads(x) for x in re.findall(r"SAY(.*?)END", r.stdout + r.stderr))
        self.assertEqual(dict(zip(TIMES, said.get("timers", []))), TIMES, r.stdout + r.stderr)
        self.assertEqual(said["rates"], [0, 1, 2, 4, 5])
        self.assertEqual(said["initials"], 3)
        self.assertEqual(said["usual"], ["app firefox", "page Files", "app firefox", "", ""])
        self.assertEqual(said["defaults"], [])
        self.assertEqual([f for f in said["pages"] if not (CONF / f"quickshell/pages/{f}.qml").exists()], [])
        self.assertEqual((said["commands"], said["powers"]), (0, 4))
        self.assertEqual(said["list"], ["Timer", "tea"])


if __name__ == "__main__":
    unittest.main()
