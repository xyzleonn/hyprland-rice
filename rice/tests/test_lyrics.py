import json, os, subprocess, tempfile, threading, time, unittest, urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[2] / "hypr/scripts/lyrics"
SONG = {"duration": 200, "instrumental": False, "plainLyrics": "one\ntwo", "syncedLyrics": "[00:01.00] one\n[00:02.50] two"}


class Server(BaseHTTPRequestHandler):
    answers = {}  # path -> (status, body)
    asked = []

    def do_GET(self):
        url = urllib.parse.urlsplit(self.path)
        self.asked.append((url.path, dict(urllib.parse.parse_qsl(url.query)), self.headers["User-Agent"]))
        status, body = self.answers.get(url.path, (404, {"name": "TrackNotFound"}))
        self.send_response(status)
        self.end_headers()
        self.wfile.write(body.encode() if isinstance(body, str) else json.dumps(body).encode())

    def log_message(self, *a):
        pass


class Lyrics(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.server = ThreadingHTTPServer(("127.0.0.1", 0), Server)
        threading.Thread(target=cls.server.serve_forever, daemon=True).start()

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.server.server_close()

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.cache = Path(self.tmp.name) / ".cache/rice/lyrics"
        Server.answers, Server.asked = {}, []

    def run_it(self, *args, url=None):
        env = {**os.environ, "HOME": self.tmp.name, "no_proxy": "127.0.0.1",
               "RICE_LYRICS_URL": url or f"http://127.0.0.1:{self.server.server_port}/api"}
        r = subprocess.run([SCRIPT, *args], env=env, capture_output=True, text=True, timeout=30)
        self.assertEqual(r.returncode, 0, r.stderr)
        return json.loads(r.stdout)

    def test_exact_song_then_cache(self):
        Server.answers = {"/api/get": (200, SONG)}
        args = ("Über $(x) & y", "--artist", "Album", "200.4")
        a = self.run_it(*args)
        self.assertEqual(a["for"], list(args))
        self.assertEqual(a["synced"], [{"t": 1.0, "text": "one"}, {"t": 2.5, "text": "two"}])
        self.assertEqual((a["plain"], a["instrumental"]), ("one\ntwo", False))
        self.assertEqual(Server.asked, [("/api/get", {"track_name": args[0], "artist_name": "--artist", "album_name": "Album", "duration": "200"}, "rice-lyrics")])
        self.assertEqual(self.run_it(*args), a)
        self.assertEqual(len(Server.asked), 1)

    def test_search_takes_the_closest_with_times(self):
        Server.answers = {"/api/search": (200, [
            {"duration": 204, "syncedLyrics": "[00:00.00] too long"},
            {"duration": 200, "plainLyrics": "only plain"},
            {"duration": 202.6, "syncedLyrics": "[00:00.00] far"},
            {"duration": 199, "syncedLyrics": "[00:00.00] near"},
            {"duration": 200}])}
        a = self.run_it("t", "a", "b", "200")
        self.assertEqual([x["text"] for x in a["synced"]], ["near"])
        self.assertEqual([p for p, *_ in Server.asked], ["/api/get", "/api/search"])

    def test_without_album_only_search(self):
        Server.answers = {"/api/search": (200, [{"duration": 100, "instrumental": True}])}
        self.assertTrue(self.run_it("t", "a", "", "0")["instrumental"])
        self.assertEqual([p for p, *_ in Server.asked], ["/api/search"])

    def test_none_is_kept_for_a_week(self):
        Server.answers = {"/api/search": (200, [{"duration": 300, "plainLyrics": "another song"}])}
        for _ in range(2):
            a = self.run_it("t", "a", "", "200")
            self.assertEqual((a["synced"], a["plain"], a.get("error")), ([], "", None))
        self.assertEqual(len(Server.asked), 1)
        entry = next(self.cache.glob("*.json"))
        data = json.loads(entry.read_text())
        data["at"] = time.time() - 8 * 86400
        entry.write_text(json.dumps(data))
        self.run_it("t", "a", "", "200")
        self.assertEqual(len(Server.asked), 2)

    def test_problems_are_not_kept(self):
        for answers in ({"/api/search": (503, "no")}, {"/api/search": (200, "<html>")}):
            Server.answers = answers
            self.assertIn("error", self.run_it("t", "a", "", "200"))
        self.assertIn("error", self.run_it("t", "a", "", "200", url="http://127.0.0.1:1/api"))
        self.assertEqual(list(self.cache.glob("*")), [])

    def test_nothing_is_sent_without_title_and_artist(self):
        self.run_it("t", " ", "b", "200")
        self.run_it("", "a", "b", "200")
        self.assertEqual(Server.asked, [])

    def test_at_most_500_files(self):
        self.cache.mkdir(parents=True)
        for i in range(505):
            p = self.cache / f"{i}.json"
            p.write_text("{}")
            os.utime(p, (1000 + i, 1000 + i))
        self.run_it("t", "a", "", "200")
        names = {p.name for p in self.cache.glob("*.json")}
        self.assertEqual(len(names), 500)
        self.assertNotIn("5.json", names)
        self.assertIn("6.json", names)

    def test_lrc(self):
        Server.answers = {"/api/search": (200, [{"duration": 9, "syncedLyrics":
            "[ar: x]\n[offset:+500]\n[00:10.5][00:02] twice\r\n[01:00.250]\nno time"}])}
        self.assertEqual(self.run_it("t", "a", "", "9")["synced"],
                         [{"t": 1.5, "text": "twice"}, {"t": 10.0, "text": "twice"}, {"t": 59.75, "text": ""}])


if __name__ == "__main__":
    unittest.main()
