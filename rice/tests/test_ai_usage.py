import json, os, subprocess, tempfile, time, unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path

SCRIPT = Path.home() / ".config/hypr/scripts/ai-usage"


class Base(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name)
        fake = self.home / "bin"
        fake.mkdir()
        (fake / "notify-send").write_text('#!/bin/sh\necho "$*" >> "$HOME/notified"\n')
        (fake / "notify-send").chmod(0o755)
        self.env = {**os.environ, "HOME": str(self.home), "PATH": f"{fake}:{os.environ['PATH']}"}
        self.env.pop("CLAUDE_CONFIG_DIR", None)
        self.env.pop("CODEX_HOME", None)
        self.state = self.home / ".local/state/rice/ai-limits.json"
        self.soon = int(time.time()) + 3600

    def run_script(self, cmd, stdin=""):
        r = subprocess.run([str(SCRIPT), cmd], input=stdin, capture_output=True, text=True, env=self.env)
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout.strip()

    def line(self, **limits):
        return self.run_script("statusline", json.dumps({"model": {"display_name": "Opus 5.6"},
            "rate_limits": {k: {"used_percentage": p, "resets_at": t} for k, (p, t) in limits.items()}}))

    def used(self, window, tool="claude"):
        return self.stored(tool)[window]["used"]

    def stored(self, tool):
        return json.loads(self.state.read_text()).get(tool, {})

    def codex_log(self, name, *entries):
        f = self.home / ".codex/sessions/2026/12/22" / f"rollout-{name}.jsonl"
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_text("\n".join(e if isinstance(e, str) else json.dumps(e) for e in entries))

    def codex_event(self, total, last, ago=0, primary=None, secondary=None, **limits):
        """total and last: (input, cached, output). A window: (percent, minutes, resets_at)."""
        usage = lambda v: {"input_tokens": v[0], "cached_input_tokens": v[1], "output_tokens": v[2],
            "reasoning_output_tokens": 0, "total_tokens": v[0] + v[2]}
        window = lambda w: w and {"used_percent": w[0], "window_minutes": w[1], "resets_at": w[2]}
        at = datetime.now(timezone.utc) - timedelta(seconds=ago)
        return {"timestamp": at.isoformat().replace("+00:00", "Z"), "type": "event_msg", "payload": {"type": "token_count",
            "info": {"total_token_usage": usage(total), "last_token_usage": usage(last)} if total else None,
            "rate_limits": {"primary": window(primary), "secondary": window(secondary), **limits}}}

    def notified(self):
        return len(self.messages())

    def messages(self):
        time.sleep(0.3)
        f = self.home / "notified"
        return f.read_text().splitlines() if f.exists() else []

    def put(self, **tools):
        self.state.parent.mkdir(parents=True, exist_ok=True)
        self.state.write_text(json.dumps(tools))

    def window(self, used, resets, title="5 hours", span=18000, **more):
        return {"title": title, "span": span, "used": used, "resets_at": int(time.time() + resets),
            "updated": int(time.time()), "notified": False, "full_at": None, "history": [], **more}


class StatusLine(Base):
    def test_prints_and_stores(self):
        out = self.line(five_hour=(42.4, self.soon), seven_day=(18, self.soon + 9999))
        self.assertEqual(out, "Opus 5.6 · 5 hours 42% · Week 18%")
        self.assertEqual(self.used("five_hour"), 42.4)

    def test_no_limits_keeps_stored(self):
        self.line(five_hour=(42, self.soon))
        out = self.run_script("statusline", '{"model": {"display_name": "Opus 5.6"}}')
        self.assertEqual(out, "Opus 5.6 · 5 hours 42%")

    def test_one_window_keeps_other(self):
        self.line(five_hour=(42, self.soon), seven_day=(18, self.soon))
        self.line(five_hour=(43, self.soon))
        self.assertEqual(self.used("seven_day"), 18)

    def test_older_numbers_do_not_win(self):
        self.line(five_hour=(42, self.soon))
        self.line(five_hour=(30, self.soon))
        self.line(five_hour=(99, self.soon - 3000))
        self.assertEqual(self.used("five_hour"), 42)

    def test_new_window_replaces(self):
        self.line(five_hour=(80, self.soon))
        self.line(five_hour=(2, self.soon + 18000))
        self.assertEqual(self.used("five_hour"), 2)

    def test_expired_is_not_shown(self):
        self.assertEqual(self.line(five_hour=(80, int(time.time()) - 5)), "Opus 5.6")

    def test_notifies_once_per_window(self):
        self.line(five_hour=(89, self.soon))
        self.assertEqual(self.notified(), 0)
        self.line(five_hour=(90, self.soon))
        self.line(five_hour=(95, self.soon))
        self.assertEqual(self.notified(), 1)
        self.line(five_hour=(91, self.soon + 18000))
        self.assertEqual(self.notified(), 2)

    def test_broken_input_and_state(self):
        self.run_script("statusline", "nope")
        self.state.parent.mkdir(parents=True, exist_ok=True)
        self.state.write_text("{broken")
        self.line(five_hour=(5, self.soon))
        self.assertEqual(self.used("five_hour"), 5)


class Antigravity(Base):
    def quota(self, **buckets):
        return self.run_script("statusline", json.dumps({"product": "antigravity", "model": {"display_name": "Gemini 4 Argon"},
            "quota": {k.replace("_", "-"): v for k, v in buckets.items()}}))

    def bucket(self, left, seconds=3600, **more):
        at = datetime.fromtimestamp(self.soon - 3600 + seconds, timezone.utc)
        return {"remaining_fraction": left, "reset_time": at.strftime("%Y-%m-%dT%H:%M:%SZ"), "reset_in_seconds": seconds, **more}

    def test_stores_next_to_claude(self):
        self.line(five_hour=(42, self.soon))
        out = self.quota(gemini_weekly=self.bucket(0.9378))
        self.assertEqual(out, "Gemini 4 Argon · Gemini Week 6%")
        self.assertAlmostEqual(self.used("gemini-weekly", "antigravity"), 6.22)
        self.assertEqual(self.stored("antigravity")["gemini-weekly"]["resets_at"], self.soon)
        self.assertEqual(self.used("five_hour"), 42)

    def test_leaves_out_unusable_buckets(self):
        self.quota(a=self.bucket(0.5, disabled=True), b={"remaining_amount": 3}, c=self.bucket(None), d="x", e=self.bucket(0.5))
        self.assertEqual(list(self.stored("antigravity")), ["e"])

    def test_real_buckets(self):
        # as sent by agy 1.6.1: a limit nobody has used yet has no reset time
        out = self.run_script("statusline", json.dumps({"product": "antigravity", "model": {"display_name": "Gemini Neon (High)"},
            "quota": {"3p-5h": {"remaining_fraction": 1}, "3p-weekly": self.bucket(0.5, 455085),
                "gemini-weekly": self.bucket(0.16155703, 173469), "gemini-5h": self.bucket(1, 17999)}}))
        self.assertEqual(out, "Gemini Neon (High) · Claude/GPT Week 50% · Gemini 5 hours 0% · Gemini Week 84%")

    def test_no_quota_or_model(self):
        self.assertEqual(self.run_script("statusline", '{"product": "antigravity", "model": null}'), "Antigravity")

    def test_shifting_reset_time_is_the_same_window(self):
        self.quota(w=self.bucket(0.08, 3600))
        self.quota(w=self.bucket(0.05, 3590))
        self.assertAlmostEqual(self.used("w", "antigravity"), 95)
        self.assertEqual(self.notified(), 1)


class Codex(Base):
    def test_not_installed(self):
        self.assertEqual(self.run_script("poll"), "")
        self.assertFalse(self.state.exists())

    def test_newest_answer_wins(self):
        week = self.soon + 86400
        self.codex_log("old", self.codex_event(None, None, 500, (70, 300, self.soon), (30, 10080, week)))
        self.codex_log("new", self.codex_event(None, None, 60, (12.5, 299, self.soon), (31, 10080, week)), "{broken token_count")
        os.utime(self.home / ".codex/sessions/2026/12/22/rollout-new.jsonl", (time.time() - 100,) * 2)
        self.line(five_hour=(42, self.soon))
        self.run_script("poll")
        self.assertEqual([(w["title"], w["used"]) for w in self.stored("codex").values()], [("5 hours", 12.5), ("Week", 31)])
        self.assertAlmostEqual(self.stored("codex")["primary"]["updated"], time.time() - 60, delta=3)
        self.assertEqual(self.used("five_hour"), 42)

    def test_only_a_weekly_window_and_other_limits(self):
        self.codex_log("a", self.codex_event(None, None, 90, (8, 10080, self.soon)),
            self.codex_event(None, None, 10, (99, 300, self.soon), limit_id="some_other_model"))
        self.run_script("poll")
        self.assertEqual([(w["title"], w["used"]) for w in self.stored("codex").values()], [("Week", 8)])

    def test_older_format_with_seconds(self):
        e = self.codex_event(None, None, 100, (10, 300, 0))
        del e["payload"]["rate_limits"]["primary"]["resets_at"]
        e["payload"]["rate_limits"]["primary"]["resets_in_seconds"] = 1000
        self.codex_log("a", e)
        self.run_script("poll")
        self.assertAlmostEqual(self.stored("codex")["primary"]["resets_at"], time.time() + 900, delta=3)

    def test_warns_once(self):
        self.codex_log("a", self.codex_event(None, None, 10, (93, 300, self.soon)))
        self.run_script("poll")
        self.run_script("poll")
        self.assertEqual(self.notified(), 1)

    def test_tokens(self):
        turn = {"type": "turn_context", "payload": {"model": "gpt-5.1-codex"}}
        first = self.codex_event((1000, 400, 50), (1000, 400, 50))
        second = self.codex_event((3000, 2300, 100), (2000, 1900, 50))
        self.codex_log("a", turn, first, first, second)
        self.codex_log("fork", turn, first, second)
        out = json.loads(self.run_script("tokens"))
        self.assertEqual(out["days"][-1]["tokens"], 650 + 150)
        self.assertEqual(out["models"], [{"name": "GPT 5.1 codex", "share": 1}])


class Forecast(Base):
    def full_in(self, tool="claude", window="five_hour"):
        at = self.stored(tool)[window]["full_at"]
        return at and (at - time.time()) / 60

    def test_recent_pace(self):
        # 40 to 60 percent in half an hour: the rest takes one more hour
        now = int(time.time())
        self.put(claude={"five_hour": self.window(40, 7200, history=[[now - 1800, 40]])})
        self.line(five_hour=(60, now + 7200))
        self.assertAlmostEqual(self.full_in(), 60, delta=1)

    def test_only_the_last_hour_counts(self):
        now = int(time.time())
        self.put(claude={"five_hour": self.window(50, 3600, history=[[now - 9000, 0], [now - 3000, 50]])})
        self.line(five_hour=(50, now + 3600))
        self.assertIsNone(self.full_in())

    def test_average_without_history(self):
        # 2.5 of 5 hours gone, half used: full exactly at the reset, 10 percent more: earlier
        self.line(five_hour=(60, int(time.time()) + 9000))
        self.assertAlmostEqual(self.full_in(), 100, delta=1)

    def test_week_uses_the_average(self):
        day = 86400
        self.line(seven_day=(80, int(time.time()) + 3 * day))
        self.assertAlmostEqual(self.full_in(window="seven_day"), 1440, delta=2)

    def test_too_early_to_tell(self):
        self.line(five_hour=(5, int(time.time()) + 17900), seven_day=(3, int(time.time()) + 600000))
        self.assertIsNone(self.full_in())
        self.assertIsNone(self.full_in(window="seven_day"))

    def test_new_window_forgets_the_old_history(self):
        now = int(time.time())
        self.put(claude={"five_hour": self.window(90, 10, history=[[now - 1800, 10]])})
        self.line(five_hour=(1, now + 18000))
        self.assertEqual([u for _, u in self.stored("claude")["five_hour"]["history"]], [1])

    def test_history_stays_small(self):
        now = int(time.time())
        self.put(claude={"five_hour": self.window(20, 7200, history=[[now - 60 * i, 20] for i in range(300, 0, -1)])})
        self.line(five_hour=(21, now + 7200))
        self.assertLess(len(self.stored("claude")["five_hour"]["history"]), 70)


class Advice(Base):
    def test_names_the_tool_with_most_room(self):
        self.put(codex={"primary": self.window(10, 3600), "secondary": self.window(46, 90000, "Week", 604800)},
            antigravity={"gemini-weekly": self.window(84, 90000, "Gemini Week", 604800),
                "3p-weekly": self.window(50, 90000, "Claude/GPT Week", 604800)})
        self.line(five_hour=(92, self.soon))
        self.assertEqual(len(self.messages()), 1)
        self.assertIn("5 hours: 92% used. Most room: Codex, 46% used.", self.messages()[0])

    def test_other_models_of_the_same_tool(self):
        self.put(antigravity={"3p-weekly": self.window(20, 90000, "Claude/GPT Week", 604800)})
        bucket = {"remaining_fraction": 0.05, "reset_time": datetime.fromtimestamp(self.soon, timezone.utc).isoformat()}
        self.run_script("statusline", json.dumps({"product": "antigravity", "quota": {"gemini-weekly": bucket}}))
        self.assertIn("Gemini Week: 95% used. Most room: Claude/GPT in Antigravity, 20% used.", self.messages()[0])

    def test_no_advice_when_all_are_full_or_old(self):
        self.put(codex={"primary": self.window(80, 3600)},
            antigravity={"gemini-weekly": self.window(5, 90000, updated=int(time.time()) - 9 * 86400)})
        self.line(five_hour=(92, self.soon))
        self.assertNotIn("Most room", self.messages()[0])


class Reset(Base):
    def test_tells_once_when_a_full_limit_is_free(self):
        self.put(claude={"five_hour": self.window(97, -30, notified=True), "seven_day": self.window(20, -30, "Week")})
        self.run_script("poll")
        self.run_script("poll")
        self.assertEqual(len(self.messages()), 1)
        self.assertIn("Claude is free again 5 hours", self.messages()[0])

    def test_not_before_and_not_long_after(self):
        self.put(claude={"five_hour": self.window(97, 60, notified=True), "seven_day": self.window(97, -90000, "Week", notified=True)})
        self.run_script("poll")
        self.assertEqual(self.messages(), [])
        self.assertTrue(self.stored("claude")["five_hour"]["notified"])

    def test_entries_from_before_this_version(self):
        self.put(claude={"five_hour": {"title": "5 hours", "used": 30, "resets_at": self.soon, "updated": 1, "notified": False}})
        self.run_script("poll")
        self.line(five_hour=(31, self.soon))
        self.assertEqual(self.used("five_hour"), 31)


class Tokens(Base):
    def log(self, name, *entries):
        f = self.home / ".claude/projects" / name
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_text("\n".join(e if isinstance(e, str) else json.dumps(e) for e in entries))

    def answer(self, id, tokens, model="claude-opus-5-6", ago=0):
        at = datetime.now(timezone.utc) - timedelta(days=ago)
        return {"type": "assistant", "timestamp": at.isoformat().replace("+00:00", "Z"), "message": {"id": id, "model": model,
            "usage": {"input_tokens": 1, "cache_creation_input_tokens": 2, "cache_read_input_tokens": 5000, "output_tokens": tokens - 3}}}

    def test_empty(self):
        out = json.loads(self.run_script("tokens"))
        self.assertEqual([d["tokens"] for d in out["days"]], [0] * 7)
        self.assertEqual(out["models"], [])

    def test_counts_each_answer_once(self):
        self.log("a/one.jsonl", self.answer("m1", 100), self.answer("m1", 100), "{broken", self.answer("m2", 200, ago=2))
        self.log("a/s/subagents/two.jsonl", self.answer("m1", 100), self.answer("m3", 100, "claude-haiku-5-5-20260101"),
                 self.answer("m4", 900, ago=9), self.answer("m5", 50, "<synthetic>"))
        out = json.loads(self.run_script("tokens"))
        self.assertEqual([d["tokens"] for d in out["days"]], [0, 0, 0, 0, 200, 0, 200])
        self.assertEqual(out["models"], [{"name": "Opus 5.6", "share": 0.75}, {"name": "Haiku 5.5", "share": 0.25}])

    def test_reads_only_changed_logs(self):
        self.log("a/one.jsonl", self.answer("m1", 100))
        self.log("a/two.jsonl", self.answer("m1", 100), self.answer("m2", 50))
        today = lambda: json.loads(self.run_script("tokens"))["days"][-1]["tokens"]
        self.assertEqual((today(), today()), (150, 150))
        # what is kept counts as long as the file stays the same
        cache = self.home / ".cache/rice/ai-tokens.json"
        kept = json.loads(cache.read_text())
        next(v for k, v in kept.items() if k.endswith("two.jsonl"))["answers"].append(["m3", time.time(), "claude-opus-5-6", 7])
        cache.write_text(json.dumps(kept))
        self.assertEqual(today(), 157)
        self.log("a/two.jsonl", self.answer("m2", 50), self.answer("m4", 1000))
        self.assertEqual(today(), 1150)
        (self.home / ".claude/projects/a/one.jsonl").unlink()
        cache.write_text("broken")
        self.assertEqual(today(), 1050)


class Refresh(Base):
    def claude(self, text, code=0):
        f = self.home / "bin/claude"
        f.write_text(f"#!/bin/sh\necho '{json.dumps({'result': text})}'\nexit {code}\n")
        f.chmod(0o755)
        return json.loads(self.run_script("refresh"))["problem"]

    def test_limits_of_right_now(self):
        self.line(five_hour=(80, self.soon), seven_day=(90, self.soon))
        at = lambda s: datetime.fromtimestamp(time.time() + s, timezone.utc)
        text = f"Current session: 12% used · resets {at(7200):%I:%M%p} (UTC)\\nCurrent week (all models): 34.5% used · resets {at(3 * 86400):%b %d, %I%p} (UTC)\\nCurrent week (Opus): 99% used"
        self.assertEqual(self.claude(text), "")
        self.assertEqual((self.used("five_hour"), self.used("seven_day")), (12, 34.5)) # lower than before, but the truth
        self.assertAlmostEqual(self.stored("claude")["five_hour"]["resets_at"], time.time() + 7200, delta=61)
        self.assertEqual(self.claude("Current session\\n13% used\\nResets in 1 hr 30 min"), "")
        self.assertEqual((self.used("five_hour"), self.used("seven_day")), (13, 34.5))

    def test_from_what_claude_code_keeps(self):
        iso = lambda s: (datetime.now(timezone.utc) + timedelta(seconds=s)).isoformat()
        def keep(age, five=None, week=80):
            (self.home / ".claude.json").write_text(json.dumps({"other": 1, "cachedUsageUtilization": {"fetchedAtMs": int((time.time() - age) * 1000),
                "utilization": {"five_hour": five and {"utilization": five, "resets_at": iso(3600)}, "seven_day": {"utilization": week, "resets_at": iso(86400)}}}}))
        keep(5, five=20)
        self.assertEqual(self.claude("You are using your subscription"), "")
        self.assertEqual((self.used("five_hour"), self.used("seven_day")), (20, 80))
        keep(3000, five=99) # older than what is known
        self.claude("nothing")
        self.assertEqual(self.used("five_hour"), 20)
        self.state.unlink()
        keep(3000)
        self.assertIn("not connected", self.claude("nothing")) # old numbers are shown, and it still says why no new ones came
        self.assertEqual(self.used("seven_day"), 80)
        self.state.unlink()
        keep(2 * 86400)
        self.claude("nothing")
        self.assertFalse(self.state.exists())

    def test_says_what_is_wrong(self):
        self.assertIn("not connected", self.claude("Estimated cost: 0"))
        (self.home / ".claude").mkdir()
        (self.home / ".claude/settings.json").write_text('{"statusLine": {"command": "x/ai-usage statusline"}}')
        self.assertIn("no plan limits", self.claude("Estimated cost: 0"))
        self.assertIn("error", self.claude("", 1))
        self.assertFalse(self.stored("claude") if self.state.exists() else {})


if __name__ == "__main__":
    unittest.main()
