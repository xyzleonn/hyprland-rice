import json, os, shutil, subprocess, tempfile, unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[2] / "hypr/scripts/rice-update"


@unittest.skipUnless(shutil.which("git"), "needs git")
class Update(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name).resolve()
        self.conf, self.git_dir = self.home / ".config", self.home / ".local/share/rice.git"
        self.bin, self.origin, self.dev = self.home / "bin", self.home / "origin.git", self.home / "dev"
        self.bin.mkdir()
        self.env = {k: v for k, v in os.environ.items() if not k.startswith(("XDG_", "GIT_", "RICE_"))} | {
            "HOME": str(self.home), "PATH": f"{self.bin}:{os.environ['PATH']}", "RICE_RESTART_WAIT": "0",
            "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t", "GIT_CONFIG_NOSYSTEM": "1"}
        self.fake("notify-send", "exit 0")
        self.fake("pacman", "shift 2; for p; do [ $p = jq ] || echo $p; done")
        self.sh("git", "init", "-q", "--bare", "-b", "main", self.origin)
        self.sh("git", "clone", "-q", self.origin, self.dev)
        self.publish("first", {"a.conf": "one\n", "b.conf": "bee\n", "hypr/scripts/restart-shell": "#!/bin/sh\necho x >> \"$HOME/restarted\"\n",
                               "rice/packages.txt": "jq\n", ".gitignore": "secret*\n"}, executable="hypr/scripts/restart-shell")
        # as in the README: a bare clone, the work tree is ~/.config
        self.sh("git", "clone", "-q", "--bare", self.origin, self.git_dir)
        self.conf.mkdir()
        self.git("config", "status.showUntrackedFiles", "no")
        self.git("checkout", "-q", "-f", "main")

    def fake(self, name, script):
        (self.bin / name).write_text("#!/bin/sh\n" + script + "\n")
        (self.bin / name).chmod(0o755)

    def sh(self, *args, cwd=None):
        return subprocess.run([str(a) for a in args], env=self.env, cwd=cwd or self.home, check=True, capture_output=True, text=True).stdout.strip()

    def git(self, *args):
        return self.sh("git", f"--git-dir={self.git_dir}", f"--work-tree={self.conf}", *args, cwd=self.conf)

    def publish(self, subject, files, executable=None):
        for name, text in files.items():
            path = self.dev / name
            if text is None:
                path.unlink()
                continue
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
        if executable:
            (self.dev / executable).chmod(0o755)
        self.sh("git", "add", "-A", "-f", cwd=self.dev)
        self.sh("git", "commit", "-qm", subject, cwd=self.dev)
        self.sh("git", "push", "-q", "origin", "HEAD:main", cwd=self.dev)

    def run_it(self, *args):
        r = subprocess.run([str(SCRIPT), *args], env=self.env, capture_output=True, text=True, timeout=60)
        self.assertNotIn("Traceback", r.stderr)
        return json.loads(r.stdout)

    def read(self, name):
        return (self.conf / name).read_bytes()

    def head(self):
        return self.git("rev-parse", "HEAD")

    def blocked(self, word):
        """apply refuses, says why and changes nothing"""
        state = self.snapshot()
        check = self.run_it("check")
        self.assertIn(word, check["blocked"])
        r = self.run_it("apply")
        self.assertFalse(r["ok"], r)
        self.assertIn(word, r["text"])
        self.assertEqual(self.snapshot(), state)
        self.assertFalse((self.home / "restarted").exists())

    def snapshot(self):
        files = {str(p.relative_to(self.conf)): os.readlink(p) if p.is_symlink() else p.read_bytes() for p in self.conf.rglob("*") if p.is_symlink() or p.is_file()}
        return files, (self.git_dir / "HEAD").read_text(), self.git("for-each-ref", "refs/heads", "refs/rice/previous")

    def test_check_changes_nothing_but_the_ref(self):
        r = self.run_it("check")
        self.assertEqual((r["available"], r["commits"], r["blocked"], r["problem"], r["undo"]), (False, [], "", "", False))
        self.publish("second", {"a.conf": "two\n"})
        state = self.snapshot()
        r = self.run_it("check")
        self.assertEqual([c["subject"] for c in r["commits"]], ["second"])
        self.assertTrue(r["available"] and r["commits"][0]["hash"] and r["commits"][0]["date"] and "first" in r["current"])
        self.assertEqual(self.snapshot(), state)
        self.assertEqual(self.git("rev-parse", "refs/rice/upstream"), r["upstream"])

    def test_daily_fetches_once(self):
        self.run_it("check")
        self.publish("second", {"a.conf": "two\n"})
        self.assertFalse(self.run_it("check", "--daily")["available"])
        os.utime(self.home / ".local/state/rice/update-checked", (0, 0))
        self.assertTrue(self.run_it("check", "--daily")["available"])

    def test_offline(self):
        self.git("remote", "set-url", "origin", str(self.home / "gone"))
        r = self.run_it("check")
        self.assertIn("could not be reached", r["problem"])
        self.assertFalse(self.run_it("apply")["ok"])

    def test_apply_keeps_other_edits_and_undo(self):
        first = self.head()
        self.publish("second", {"a.conf": "two\n", "new.conf": "n\n"})
        self.run_it("check")
        (self.conf / "b.conf").write_bytes(b"my \xff edit\r\n")
        (self.conf / "own.conf").write_text("mine")
        r = self.run_it("apply")
        self.assertTrue(r["ok"], r)
        self.assertIn("1 new change applied", r["text"])
        self.assertNotIn("package", r["text"])
        self.assertEqual((self.read("a.conf"), self.read("b.conf"), self.read("own.conf")), (b"two\n", b"my \xff edit\r\n", b"mine"))
        self.assertEqual(self.git("rev-parse", "refs/rice/previous"), first)
        self.assertEqual(self.git("symbolic-ref", "--short", "HEAD"), "main")
        self.assertTrue((self.home / "restarted").exists())
        self.assertEqual(json.loads((self.home / ".local/state/rice/update.json").read_text())["text"], r["text"])
        new = self.head()

        self.assertTrue(self.run_it("check")["undo"])
        r = self.run_it("undo")
        self.assertTrue(r["ok"], r)
        self.assertEqual((self.head(), self.git("rev-parse", "main")), (first, new))
        self.assertEqual((self.read("a.conf"), self.read("b.conf"), self.read("own.conf")), (b"one\n", b"my \xff edit\r\n", b"mine"))
        self.assertFalse((self.conf / "new.conf").exists())
        self.assertNotEqual(subprocess.run(["git", f"--git-dir={self.git_dir}", "symbolic-ref", "-q", "HEAD"], capture_output=True).returncode, 0)

        check = self.run_it("check")
        self.assertEqual((check["available"], check["blocked"], check["undo"]), (True, "", False))
        self.assertFalse(self.run_it("undo")["ok"])
        # and forward again, back onto main
        r = self.run_it("apply", check["upstream"])
        self.assertTrue(r["ok"], r)
        self.assertEqual((self.git("symbolic-ref", "--short", "HEAD"), self.head()), ("main", new))
        self.assertEqual(self.read("b.conf"), b"my \xff edit\r\n")

    def test_undo_blocked_by_edit_and_untracked(self):
        self.publish("second", {"a.conf": "two\n", "b.conf": None})
        self.run_it("check")
        self.assertTrue(self.run_it("apply")["ok"])
        for name in ("a.conf", "b.conf"):
            (self.conf / name).write_text("edit after the update")
            state = self.snapshot()
            r = self.run_it("undo")
            self.assertFalse(r["ok"], r)
            self.assertIn(name, r["text"])
            self.assertEqual(self.snapshot(), state)
            (self.conf / name).write_text("two\n") if name == "a.conf" else (self.conf / name).unlink()
        self.assertTrue(self.run_it("undo")["ok"])

    def test_undo_blocked_by_local_commit(self):
        self.publish("second", {"a.conf": "two\n"})
        self.run_it("check")
        self.run_it("apply")
        (self.conf / "b.conf").write_text("x")
        self.git("commit", "-qam", "mine")
        state = self.snapshot()
        r = self.run_it("undo")
        self.assertIn("local commits", r["text"])
        self.assertEqual(self.snapshot(), state)

    def test_blocked_edit(self):
        self.publish("second", {"a.conf": "two\n"})
        (self.conf / "a.conf").write_text("mine\n")
        self.blocked("a.conf")

    def test_blocked_staged_edit(self):
        self.publish("second", {"a.conf": "two\n"})
        (self.conf / "a.conf").write_text("mine\n")
        self.git("add", "a.conf")
        (self.conf / "a.conf").write_text("one\n")
        self.blocked("a.conf")

    def test_blocked_edit_hidden_from_the_index(self):
        self.publish("second", {"a.conf": "two\n"})
        self.git("update-index", "--assume-unchanged", "a.conf")
        (self.conf / "a.conf").write_text("mine\n")
        self.blocked("a.conf")

    def test_blocked_deleted_and_mode(self):
        self.publish("second", {"a.conf": "two\n", "b.conf": "B\n"})
        (self.conf / "a.conf").unlink()
        self.blocked("a.conf")
        (self.conf / "a.conf").write_text("one\n")
        (self.conf / "b.conf").chmod(0o755)
        self.blocked("b.conf")

    def test_blocked_untracked(self):
        self.publish("second", {"new.conf": "theirs\n"})
        (self.conf / "new.conf").write_text("mine\n")
        self.blocked("new.conf")

    def test_blocked_ignored_file(self):
        self.publish("second", {"secret.conf": "theirs\n"})
        (self.conf / "secret.conf").write_text("mine\n")
        self.blocked("secret.conf")

    def test_blocked_file_where_a_folder_comes(self):
        self.publish("second", {"app/x.conf": "theirs\n"})
        (self.conf / "app").write_text("mine\n")
        self.blocked("app")

    def test_blocked_linked_folder(self):
        self.publish("second", {"app/x.conf": "theirs\n"})
        (self.home / "elsewhere").mkdir()
        (self.conf / "app").symlink_to(self.home / "elsewhere")
        self.blocked("app")
        self.assertEqual(list((self.home / "elsewhere").iterdir()), [])

    def test_blocked_folder_where_a_file_comes(self):
        self.publish("second", {"thing": "theirs\n"})
        (self.conf / "thing").mkdir()
        (self.conf / "thing/mine").write_text("mine\n")
        self.blocked("thing/mine")

    def test_blocked_diverged(self):
        self.publish("second", {"a.conf": "two\n"})
        (self.conf / "b.conf").write_text("x")
        self.git("commit", "-qam", "mine")
        self.blocked("local commits")

    def test_only_ahead_is_up_to_date(self):
        (self.conf / "b.conf").write_text("x")
        self.git("commit", "-qam", "mine")
        r = self.run_it("check")
        self.assertEqual((r["available"], r["blocked"]), (False, ""))
        head = self.head()
        self.assertFalse(self.run_it("apply")["ok"])
        self.assertEqual(self.head(), head)

    def test_blocked_other_git_operation(self):
        self.publish("second", {"a.conf": "two\n"})
        for name in ("index.lock", "MERGE_HEAD", "rebase-merge"):
            (self.git_dir / name).write_text(self.head())
            self.blocked(name)
            (self.git_dir / name).unlink()

    def test_blocked_other_branch(self):
        self.publish("second", {"a.conf": "two\n"})
        self.git("checkout", "-qb", "try")
        self.blocked("branch try")

    def test_detached_goes_back_to_main(self):
        first = self.head()
        self.publish("second", {"a.conf": "two\n"})
        self.git("checkout", "-q", "--detach")
        self.run_it("check")
        r = self.run_it("apply")
        self.assertTrue(r["ok"], r)
        self.assertEqual(self.git("symbolic-ref", "--short", "HEAD"), "main")
        self.assertEqual(self.head(), self.git("rev-parse", "refs/rice/upstream"))
        self.assertEqual(self.git("rev-parse", "refs/rice/previous"), first)
        self.assertEqual(self.git("status", "--porcelain"), "")

    def test_detached_with_commits_on_main(self):
        self.publish("second", {"a.conf": "two\n"})
        (self.conf / "b.conf").write_text("x")
        self.git("commit", "-qam", "mine")
        self.git("checkout", "-q", "--detach", "HEAD~1")
        self.blocked("main has local commits")

    def test_detached_with_own_commit(self):
        self.publish("second", {"a.conf": "two\n"})
        self.git("checkout", "-q", "--detach")
        (self.conf / "b.conf").write_text("x")
        self.git("commit", "-qam", "mine")
        self.blocked("local commits")

    def test_stale_hash(self):
        self.publish("second", {"a.conf": "two\n"})
        seen = self.run_it("check")["upstream"]
        self.publish("third", {"a.conf": "three\n"})
        self.run_it("check")
        self.assertIn("in the meantime", self.run_it("apply", seen)["text"])
        self.assertEqual(self.read("a.conf"), b"one\n")

    def test_packages(self):
        self.publish("second", {"rice/packages.txt": "# tools\njq\nnewtool\n"})
        self.run_it("check")
        r = self.run_it("apply")
        self.assertIn("sudo pacman -S --needed newtool", r["text"])


if __name__ == "__main__":
    unittest.main()
