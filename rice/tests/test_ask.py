import json, os, signal, subprocess, tempfile, time, unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[2] / "hypr/scripts/ask"
PIECE = '{"type":"stream_event","event":{"type":"content_block_delta","delta":{"type":"text_delta","text":"%s"}}}'


class Ask(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)
        (self.home / "bin").mkdir()
        self.env = {"HOME": tmp.name, "TMPDIR": tmp.name, "PATH": f"{self.home}/bin:/usr/bin:/bin"}

    def claude(self, script):
        f = self.home / "bin/claude"
        f.write_text('#!/bin/sh\nprintf "%s\\n" "$@" > "$HOME/args"; pwd > "$HOME/where"; cat > "$HOME/prompt"\n' + script)
        f.chmod(0o755)

    def ask(self, *turns, model="haiku"):
        r = subprocess.run([str(SCRIPT)], input=json.dumps({"model": model, "turns": turns}), capture_output=True, text=True, env=self.env)
        self.assertEqual((r.returncode, r.stderr), (0, ""))
        return [json.loads(line) for line in r.stdout.splitlines()]

    def test_pieces(self):
        self.claude("cat <<'X'\nnot json\n" + PIECE % "Hal" + "\n" + PIECE % "lo" + '\n{"type":"result","is_error":false,"result":"Hallo"}\nX\n')
        self.assertEqual(self.ask({"me": True, "text": "Hi?"}), [{"text": "Hal"}, {"text": "lo"}])
        self.assertEqual((self.home / "prompt").read_text(), "Hi?")
        args = (self.home / "args").read_text().split("\n")
        self.assertEqual(args[args.index("--model") + 1], "haiku")
        self.assertEqual(args[args.index("--tools") + 1], "")  # it can only answer
        self.assertIn("--no-session-persistence", args)
        self.assertFalse(Path((self.home / "where").read_text().strip()).exists())

    def test_talk_with_marked_text(self):
        self.claude("""echo '{"type":"result","is_error":false,"result":"ok"}'""")
        out = self.ask({"me": True, "text": "Shorten", "marked": "long text"}, {"me": False, "text": "short"}, {"me": True, "text": "More"}, model="--bad")
        self.assertEqual(out, [{"text": "ok"}])
        prompt = (self.home / "prompt").read_text()
        self.assertIn("Person: <marked>\nlong text\n</marked>\n\nShorten", prompt)
        self.assertIn("You: short", prompt)
        self.assertTrue(prompt.endswith("More"))
        self.assertIn("sonnet", (self.home / "args").read_text())

    def test_errors(self):
        self.claude("""echo '{"type":"result","is_error":true,"result":"Invalid API key · Please run /login"}'; exit 1""")
        self.assertIn("not signed in", self.ask({"me": True, "text": "x"})[0]["error"])
        self.claude("""echo '{"type":"result","is_error":true,"result":"You have hit your limit"}'; exit 1""")
        self.assertEqual(self.ask({"me": True, "text": "x"}), [{"error": "You have hit your limit"}])
        self.claude("echo broken >&2; exit 3")
        self.assertEqual(self.ask({"me": True, "text": "x"}), [{"error": "broken"}])

    def test_stop_ends_claude_too(self):
        self.claude('echo $$ > "$HOME/pid"; exec sleep 60\n')
        p = subprocess.Popen([str(SCRIPT)], stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, env=self.env)
        p.stdin.write(b'{"turns":[{"me":true,"text":"x"}]}')
        p.stdin.close()
        for _ in range(100):
            if (self.home / "pid").exists() and (self.home / "pid").read_text().strip():
                break
            time.sleep(0.05)
        pid = int((self.home / "pid").read_text())
        time.sleep(0.2)
        p.send_signal(signal.SIGTERM)
        self.assertEqual(p.wait(5), 0)
        time.sleep(0.3)
        stat = Path(f"/proc/{pid}/stat")
        self.assertTrue(not stat.exists() or stat.read_text().split(") ")[1][0] == "Z")

    def test_missing(self):
        self.env["PATH"] = "/usr/bin:/bin"
        if subprocess.run(["sh", "-c", "command -v claude"], env=self.env, capture_output=True).returncode == 0:
            self.skipTest("claude is installed for everyone")
        self.assertEqual(self.ask({"me": True, "text": "x"}), [{"error": "Claude Code is not installed."}])


if __name__ == "__main__":
    unittest.main()
