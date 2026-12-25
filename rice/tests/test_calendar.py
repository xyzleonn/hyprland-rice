import http.server, json, os, subprocess, tempfile, threading, unittest
from pathlib import Path

SCRIPT = Path.home() / ".config/hypr/scripts/calendar"


def ics(*events, extra=""):
    body = "".join("BEGIN:VEVENT\r\n" + e.strip().replace("\n", "\r\n") + "\r\nEND:VEVENT\r\n" for e in events)
    return "BEGIN:VCALENDAR\r\nVERSION:2.0\r\n" + extra + body + "END:VCALENDAR\r\n"


class Calendar(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name)
        self.env = {**os.environ, "HOME": self.tmp.name, "TZ": "Europe/Berlin"}
        self.own = self.home / "Documents/Calendar/calendar.ics"
        self.settings = self.home / ".config/rice/settings.json"
        self.settings.parent.mkdir(parents=True)
        self.settings.write_text('{"holidays": "de"}')

    def call(self, *args, data=None, ok=True):
        r = subprocess.run([str(SCRIPT), *args], input=None if data is None else json.dumps(data), capture_output=True, text=True, env=self.env)
        self.assertEqual(r.returncode == 0, ok, r.stderr)
        return json.loads(r.stdout) if r.stdout.strip() else r.stderr

    def list(self, a, b):
        return [e for e in self.call("list", a, b)["events"] if not e.get("holiday")]

    def holidays(self, a, b):
        return {e["start"][:10]: (e["title"], e["note"]) for e in self.call("list", a, b)["events"] if e.get("holiday")}

    def write(self, text):
        self.own.parent.mkdir(parents=True, exist_ok=True)
        self.own.write_text(text, newline="")

    def starts(self, a, b):
        return [e["start"] for e in self.list(a, b)]

    def save(self, **kw):
        return self.call("save", data={"title": "Gym", "start": "2026-12-22T18:00:00", "end": "2026-12-22T19:30:00", "allDay": False, "where": "", "repeat": "", **kw})

    def test_empty(self):
        self.assertEqual(self.call("list", "2026-12-01", "2026-12-25"), {"events": [], "problems": []})

    def test_save_and_read(self):
        self.save(title="Gym; Beine, Rücken\\", where="Köln\nMitte")
        e, = self.list("2026-12-01", "2027-01-01")
        self.assertEqual((e["title"], e["where"], e["start"], e["end"], e["allDay"], e["own"], e["repeat"]),
                         ("Gym; Beine, Rücken\\", "Köln\nMitte", "2026-12-22T18:00:00", "2026-12-22T19:30:00", False, True, ""))

    def test_long_titles_are_folded(self):
        self.save(title="ü" * 200)
        self.assertTrue(all(len(l) <= 75 for l in self.own.read_bytes().split(b"\r\n")))
        self.assertEqual(self.list("2026-12-01", "2027-01-01")[0]["title"], "ü" * 200)

    def test_all_day_ends_the_day_after(self):
        self.save(allDay=True, start="2026-12-24T00:00:00", end="2026-12-27T00:00:00")
        self.assertIn("DTEND;VALUE=DATE:20261227", self.own.read_text())
        self.assertEqual(len(self.list("2026-12-26", "2026-12-27")), 1)
        self.assertEqual(len(self.list("2026-12-27", "2026-12-28")), 0)

    def test_refuses_nonsense(self):
        for bad in ({"title": " "}, {"end": "2026-12-22T17:00:00"}, {"start": "x"}, {"repeat": "HOURLY"}, {"uid": "unknown"}):
            data = {"title": "a", "start": "2026-12-22T18:00:00", "end": "2026-12-22T19:00:00", "allDay": False, "where": "", "repeat": "", **bad}
            self.assertTrue(self.call("save", data=data, ok=False))
        self.assertFalse(self.own.exists())

    def test_repeat_and_change_from_a_later_date(self):
        self.save(repeat="WEEKLY")
        later = self.list("2027-01-04", "2027-01-11")[0]
        self.assertEqual((later["start"], later["repeat"]), ("2027-01-05T18:00:00", "WEEKLY"))
        self.save(uid=later["uid"], occurrence=later["start"], start="2027-01-05T20:00:00", end="2027-01-05T21:00:00", repeat="WEEKLY")
        self.assertEqual(self.starts("2026-12-01", "2027-01-01"), ["2026-12-22T20:00:00", "2026-12-29T20:00:00"])

    def test_change_keeps_what_it_does_not_know(self):
        self.write(ics("UID:1\nSUMMARY:A\nDESCRIPTION:mine\nDTSTART:20261222T100000\nDURATION:PT1H\nRRULE:FREQ=MONTHLY;BYDAY=4TU\nBEGIN:VALARM\nSUMMARY:alarm\nEND:VALARM",
                       "UID:2\nSUMMARY:B\nDTSTART:20261223T100000"))
        e = [x for x in self.list("2026-12-01", "2027-01-01") if x["uid"] == "1"][0]
        self.assertEqual(e["repeat"], "other")
        self.save(uid="1", occurrence=e["start"], title="C", start=e["start"], end=e["end"], repeat="other")
        text = self.own.read_text()
        for part in ("DESCRIPTION:mine", "BYDAY=4TU", "SUMMARY:alarm", "SUMMARY:C", "SUMMARY:B"):
            self.assertIn(part, text)
        self.assertNotIn("DURATION", text)

    def test_delete(self):
        self.save(); self.save(title="Other")
        uid = [e["uid"] for e in self.list("2026-12-01", "2027-01-01") if e["title"] == "Gym"][0]
        self.call("delete", uid)
        self.assertEqual([e["title"] for e in self.list("2026-12-01", "2027-01-01")], ["Other"])
        self.call("delete", uid, ok=False)

    def test_time_zones(self):
        zone = ("BEGIN:VTIMEZONE\r\nTZID:W. Europe Standard Time\r\nBEGIN:STANDARD\r\nDTSTART:16010101T030000\r\nTZOFFSETFROM:+0200\r\nTZOFFSETTO:+0100\r\n"
                "RRULE:FREQ=YEARLY;BYDAY=-1SU;BYMONTH=10\r\nEND:STANDARD\r\nBEGIN:DAYLIGHT\r\nDTSTART:16010101T020000\r\nTZOFFSETFROM:+0100\r\nTZOFFSETTO:+0200\r\n"
                "RRULE:FREQ=YEARLY;BYDAY=-1SU;BYMONTH=3\r\nEND:DAYLIGHT\r\nEND:VTIMEZONE\r\n")
        self.write(ics("UID:1\nDTSTART:20260701T100000Z", "UID:2\nDTSTART;TZID=America/New_York:20260702T100000",
                       "UID:3\nDTSTART;TZID=W. Europe Standard Time:20260703T100000", extra=zone))
        self.assertEqual(self.starts("2026-07-01", "2026-08-01"), ["2026-07-01T12:00:00", "2026-07-02T16:00:00", "2026-07-03T10:00:00"])

    def test_series_keeps_its_hour_over_daylight_saving(self):
        self.write(ics("UID:1\nDTSTART;TZID=Europe/Berlin:20261020T180000\nRRULE:FREQ=WEEKLY;UNTIL=20261103T170000Z"))
        self.assertEqual(self.starts("2026-10-01", "2026-12-01"), ["2026-10-20T18:00:00", "2026-10-27T18:00:00", "2026-11-03T18:00:00"])

    def test_until_as_a_date(self):
        self.write(ics("UID:1\nDTSTART;VALUE=DATE:20261220\nRRULE:FREQ=DAILY;UNTIL=20261222"))
        self.assertEqual(len(self.starts("2026-12-01", "2027-01-01")), 3)

    def test_moved_and_cancelled_dates_of_a_series(self):
        self.write(ics("UID:1\nSUMMARY:S\nDTSTART;TZID=Europe/Berlin:20261201T100000\nRRULE:FREQ=WEEKLY;COUNT=4\nEXDATE;TZID=Europe/Berlin:20261208T100000",
                       "UID:1\nSUMMARY:moved\nRECURRENCE-ID:20261215T090000Z\nDTSTART;TZID=Europe/Berlin:20261216T120000",
                       "UID:1\nSTATUS:CANCELLED\nRECURRENCE-ID;TZID=Europe/Berlin:20261222T100000\nDTSTART;TZID=Europe/Berlin:20261222T100000"))
        self.assertEqual([(e["title"], e["start"]) for e in self.list("2026-12-01", "2027-01-01")],
                         [("S", "2026-12-01T10:00:00"), ("moved", "2026-12-16T12:00:00")])

    def test_over_midnight_shows_on_both_days(self):
        self.save(start="2026-12-31T22:00:00", end="2027-01-01T03:00:00")
        self.assertEqual(len(self.list("2026-12-31", "2027-01-01")), 1)
        self.assertEqual(len(self.list("2027-01-01", "2027-01-02")), 1)

    def test_one_broken_event_does_not_hide_the_rest(self):
        self.write(ics("UID:1\nDTSTART:rubbish", "UID:2\nDTSTART:20261222T100000\nRRULE:FREQ=NEVER", "SUMMARY:ok\nDTSTART:20261223T100000"))
        self.assertIn("ok", [e["title"] for e in self.list("2026-12-01", "2027-01-01")])

    # ---- holidays ----
    def test_no_holidays_unless_asked_for(self):
        for text in ("{}", '{"holidays": ""}', "[]", "{", None):
            self.settings.unlink() if text is None else self.settings.write_text(text)
            self.assertEqual(self.holidays("2027-01-01", "2028-01-01"), {})

    def test_national_holidays(self):
        found = self.holidays("2027-01-01", "2028-01-01")
        self.assertEqual([d for d, (_, note) in found.items() if note == "National holiday"],
                         ["2027-01-01", "2027-03-26", "2027-03-29", "2027-05-01", "2027-05-06", "2027-05-17", "2027-10-03", "2027-12-25", "2027-12-26"])
        self.assertEqual(found["2027-03-26"][0], "Karfreitag")

    def test_regional_holidays(self):
        found = self.holidays("2027-01-01", "2028-01-01")
        self.assertEqual([d for d, (_, note) in found.items() if note.startswith("Regional holiday: ")],
                         ["2027-01-06", "2027-03-08", "2027-03-28", "2027-05-16", "2027-05-27", "2027-08-08", "2027-08-15", "2027-09-20", "2027-10-31", "2027-11-01", "2027-11-17"])
        self.assertEqual(found["2027-11-17"], ("Buß- und Bettag", "Regional holiday: Sachsen"))
        self.assertEqual(found["2027-03-08"][1], "Regional holiday: Berlin, Mecklenburg-Vorpommern")

    def test_repentance_day_is_the_wednesday_before_23_november(self):
        for day in ("2022-11-16", "2023-11-22", "2026-11-18"):
            self.assertIn(day, self.holidays(day[:8] + "01", day[:8] + "30"))

    def test_holidays_that_changed_over_the_years(self):
        self.assertEqual(self.holidays("2017-10-31", "2017-11-01")["2017-10-31"][1], "National holiday")
        self.assertNotIn("Hamburg", self.holidays("2016-10-31", "2016-11-01")["2016-10-31"][1])
        self.assertIn("Hamburg", self.holidays("2018-10-31", "2018-11-01")["2018-10-31"][1])
        self.assertEqual(self.holidays("2018-03-08", "2018-03-09"), {})
        self.assertEqual(self.holidays("2022-03-08", "2022-03-09")["2022-03-08"][1], "Regional holiday: Berlin")
        self.assertEqual(self.holidays("2028-06-17", "2028-06-18")["2028-06-17"][1], "Regional holiday: Berlin")
        self.assertEqual(self.holidays("2027-06-17", "2027-06-18"), {})

    def test_two_holidays_on_one_day(self):
        both = [e["title"] for e in self.call("list", "2008-05-01", "2008-05-02")["events"]]
        self.assertEqual(sorted(both), ["Christi Himmelfahrt", "Tag der Arbeit"])

    def test_holidays_over_new_year_come_first_and_are_read_only(self):
        self.save(allDay=True, title="A", start="2027-01-01T00:00:00", end="2027-01-02T00:00:00")
        self.assertEqual(list(self.holidays("2026-12-26", "2027-01-02")), ["2026-12-26", "2027-01-01"])
        first, second = self.call("list", "2027-01-01", "2027-01-02")["events"]
        self.assertEqual((first["title"], first["allDay"], first["own"], first["end"]), ("Neujahr", True, False, "2027-01-02T00:00:00"))
        self.assertEqual(second["title"], "A")
        self.assertNotIn("Neujahr", self.own.read_text())

    # ---- links ----
    def serve(self, body, status=200):
        test = self

        class H(http.server.BaseHTTPRequestHandler):
            def do_GET(self):
                self.send_response(test.status); self.end_headers(); self.wfile.write(test.body.encode())

            def log_message(self, *a): pass
        self.body, self.status = body, status
        s = http.server.HTTPServer(("127.0.0.1", 0), H)
        threading.Thread(target=s.serve_forever, daemon=True).start()
        self.addCleanup(lambda: (s.shutdown(), s.server_close()))
        return f"http://127.0.0.1:{s.server_port}/secret-token/basic.ics"

    def test_link(self):
        url = self.serve(ics("UID:1\nSUMMARY:Online\nDTSTART:20261222T100000Z"))
        self.call("link-add", data={"name": "Google", "url": url})
        links = self.call("links")
        self.assertEqual([l["name"] for l in links], ["Google"])
        self.assertNotIn("secret", json.dumps(links))
        e, = self.list("2026-12-01", "2027-01-01")
        self.assertEqual((e["title"], e["own"], e["calendar"]), ("Online", False, "Google"))
        store = self.home / ".local/state/rice/calendars.json"
        self.assertEqual(store.stat().st_mode & 0o777, 0o600)
        self.assertTrue(self.call("delete", "1", ok=False))
        # no answer: old events stay, the message keeps the secret
        self.status = 500
        self.call("refresh")
        out = self.call("list", "2026-12-01", "2027-01-01")
        self.assertEqual(len([e for e in out["events"] if not e["holiday"]]), 1)
        self.assertIn("Google", out["problems"][0])
        self.assertNotIn("secret", json.dumps(out))
        self.status = 200
        self.call("refresh")
        self.assertEqual(self.call("list", "2026-12-01", "2027-01-01")["problems"], [])
        self.call("link-remove", links[0]["id"])
        self.assertEqual(self.list("2026-12-01", "2027-01-01"), [])

    def test_refuses_links_that_are_no_calendar(self):
        for url in (self.serve("<html>"), "file:///etc/passwd", "nothing"):
            message = self.call("link-add", data={"name": "x", "url": url}, ok=False)
            self.assertNotIn("secret", message)
        self.assertEqual(self.call("links"), [])


unittest.main()
