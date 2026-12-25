import os, subprocess, unittest
from pathlib import Path

RUNNER = Path("/usr/lib/qt6/bin/qmltestrunner")
QML = Path(__file__).resolve().parent / "qml"


@unittest.skipUnless(RUNNER.exists(), "needs qt6-declarative")
class NoteEditor(unittest.TestCase):
    def test_formats_lists_and_files(self):
        """The cases are in qml/tst_notes.qml, with real key presses but without a window on the screen."""
        env = {**os.environ, "QT_QPA_PLATFORM": "offscreen", "QT_FORCE_STDERR_LOGGING": "1"}
        r = subprocess.run([str(RUNNER), "-input", str(QML)], capture_output=True, text=True, env=env, timeout=120)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)


if __name__ == "__main__":
    unittest.main()
