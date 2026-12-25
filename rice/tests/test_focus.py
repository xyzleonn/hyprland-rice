import json, os, shutil, subprocess, tempfile, unittest
from pathlib import Path

SHELL = Path(__file__).resolve().parents[2] / "quickshell"
NODE = shutil.which("node")
RUNNER = shutil.which("qmltestrunner", path="/usr/lib/qt6/bin:" + os.environ.get("PATH", ""))

# Stands in for Quickshell and the other singletons, so Focus.qml runs without a shell.
STUBS = {
    "Quickshell/qmldir": "module Quickshell\nSingleton 1.0 Singleton.qml\n",
    # not an Item, Focus.left would clash with the anchor line
    "Quickshell/Singleton.qml": "import QtQuick\nQtObject { default property list<QtObject> parts }\n",
    "Quickshell/Io/qmldir": "module Quickshell.Io\nFileView 1.0 FileView.qml\nJsonAdapter 1.0 JsonAdapter.qml\n",
    "Quickshell/Io/FileView.qml": """import QtQuick
Item {
    default property QtObject adapter
    property string path
    property bool blockLoading
    property bool printErrors
    signal loaded()
    function writeAdapter() {}
}
""",
    "Quickshell/Io/JsonAdapter.qml": "import QtQuick\nQtObject {}\n",
    "app/qmldir": "singleton Focus 1.0 Focus.qml\nsingleton Config 1.0 Config.qml\nsingleton Notifs 1.0 Notifs.qml\nsingleton UI 1.0 UI.qml\n",
    "app/Config.qml": """pragma Singleton
import QtQuick
QtObject {
    property string stateDir: "/nowhere"
    property QtObject s: QtObject { property int focusMinutes: 25; property int breakMinutes: 5; property int focusRounds: 2 }
}
""",
    "app/Notifs.qml": """pragma Singleton
import QtQuick
QtObject {
    property bool dnd: false
    property var sent: []
    function send(title, body, icon) { sent = [...sent, { title: title, dnd: dnd }]; }
}
""",
    "app/UI.qml": """pragma Singleton
import QtQuick
QtObject {
    property var ran: []
    function run(command) { ran = [...ran, { command: command, dnd: Notifs.dnd }]; }
    function sh(script) {}
}
""",
}

SESSION = """import QtQuick
import QtTest
import "."

TestCase {
    name: "Focus"
    function init() { Focus.stop(); Notifs.dnd = false; Notifs.sent = []; UI.ran = []; Config.s.breakMinutes = 5; Config.s.focusRounds = 2; }
    // lets the phase look as if this many seconds were over
    function pass(seconds) { Focus.endsAt = Date.now() + (Focus.length - seconds) * 1000; }

    function test_rounds_and_dnd() {
        const before = Focus.today;
        Focus.start(10);
        verify(Focus.working && Notifs.dnd);
        compare(Focus.round, 1);
        pass(600); Focus.tick();
        verify(Focus.running && Focus.onBreak && !Focus.working && !Notifs.dnd);
        compare(Notifs.sent[0].dnd, false);
        compare(Focus.left, 300);
        compare(Focus.today - before, 10);
        pass(300); Focus.tick();
        verify(Focus.working && Notifs.dnd);
        compare(Focus.round, 2);
        // sent while DND is still off, and critical
        compare(UI.ran[0].dnd, false);
        verify(UI.ran[0].command.includes("critical"));
        pass(600); Focus.tick();
        verify(!Focus.running && !Notifs.dnd);
        compare(Notifs.sent[1].title, "Focus time is over");
        compare(Focus.today - before, 20);
    }
    function test_counts_once_and_at_most_the_phase() {
        const before = Focus.today;
        Focus.start(10);
        pass(120); Focus.tick(); Focus.tick();
        compare(Focus.today - before, 2);
        pass(180); Focus.stop(); Focus.stop();
        compare(Focus.today - before, 3);
        Focus.start(10);
        pass(900); Focus.skip();
        compare(Focus.today - before, 13);
    }
    function test_dnd_by_hand() {
        Notifs.dnd = true;
        Focus.start(10);
        Notifs.dnd = false;
        Focus.stop();
        verify(Notifs.dnd);
        Focus.start(10); Focus.skip();
        verify(Focus.onBreak && Notifs.dnd);
        Notifs.dnd = false;
        Focus.skip();
        verify(Notifs.dnd);
        Focus.stop();
        verify(!Notifs.dnd);
    }
    function test_no_break_and_one_round() {
        Config.s.breakMinutes = 0;
        Focus.start(10); Focus.skip();
        verify(Focus.working);
        compare(Focus.round, 2);
        Focus.stop();
        Config.s.focusRounds = 1;
        Focus.start(10); Focus.skip();
        verify(!Focus.running);
    }
    function test_slept() {
        const before = Focus.today;
        Focus.start(10);
        Focus.endsAt = Date.now() - 8 * 3600000; Focus.tick();
        verify(!Focus.running && !Notifs.dnd);
        compare(Focus.today - before, 10);
    }
    function test_restore() {
        Focus.restore({ endsAt: Date.now() - 11 * 60000, length: 600, round: 1 });
        verify(!Focus.running);
        Focus.restore({ endsAt: Date.now() + 100000, length: 600, workLength: 600, round: 2, onBreak: false, dndBefore: false, counted: 480 });
        verify(Focus.working && Notifs.dnd);
        compare(Focus.round, 2);
        const before = Focus.today;
        pass(600); Focus.stop();
        compare(Focus.today - before, 2);
        verify(!Notifs.dnd);
    }
}
"""

# the statistics, run as plain JavaScript
STATS = """
const check = require("assert").strict;
let days = {};
for (const [day, min] of [["2026-10-01", 9], ["2026-12-20", 30], ["2026-12-21", 25], ["2026-12-23", 0.5], ["2026-12-24", 50]]) days = add(days, day, min);
check.deepEqual(Object.keys(days), ["2026-12-20", "2026-12-21", "2026-12-23", "2026-12-24"]);  // older than 60 days is gone
check.equal(week(days, "2026-12-25"), 75.5);  // from Monday the 21st
check.equal(streak(days, "2026-12-25"), 1);
check.equal(streak(add(days, "2026-12-25", 1), "2026-12-25"), 2);
check.equal(streak(days, "2026-12-27"), 0);
const seven = last7(days, "2026-12-25");
check.deepEqual(seven.map(d => d.label), ["Sat", "Sun", "Mon", "Tue", "Wed", "Thu", "Fri"]);
check.deepEqual(seven.map(d => d.minutes), [0, 30, 25, 0, 0, 50, 0]);
check.equal(seven[6].today, true);
check.equal(back("2027-03-29", 1), "2027-03-28");
check.equal(text(0), "0 min"); check.equal(text(60), "1 h"); check.equal(text(85), "1 h 25 min");
check.equal(worked(600, 1000000, 999000 + 3600000), 600);
check.equal(worked(600, 1000000, 700000), 300);
"""


class Focus(unittest.TestCase):
    @unittest.skipUnless(NODE, "needs node")
    def test_statistics(self):
        code = (SHELL / "FocusStats.js").read_text().replace(".pragma library", "") + STATS
        r = subprocess.run([NODE, "-"], input=code, capture_output=True, text=True, timeout=60)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)

    @unittest.skipUnless(RUNNER, "needs qt6-declarative")
    def test_session(self):
        with tempfile.TemporaryDirectory() as tmp:
            for name, text in {**STUBS, "app/tst_focus.qml": SESSION}.items():
                path = Path(tmp, name)
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(text)
            for name in ("Focus.qml", "FocusStats.js"):
                shutil.copy(SHELL / name, Path(tmp, "app"))
            env = {**os.environ, "QT_QPA_PLATFORM": "offscreen", "QT_FORCE_STDERR_LOGGING": "1"}
            r = subprocess.run([RUNNER, "-import", tmp, "-input", str(Path(tmp, "app"))], capture_output=True, text=True, env=env, timeout=120)
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)


if __name__ == "__main__":
    unittest.main()
