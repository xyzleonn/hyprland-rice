#!/usr/bin/env python3
"""The quick panel as a whole: typed at by wtype, with stand-ins for the system's tools."""
import glob, shutil, subprocess, time, unittest

from blood_shell import GROUND, TOOLS, ShellTest, wait

MISSING = [] if shutil.which("wtype") else ["wtype"]
LOG = 'echo "$@" >> "$HOME/{}.log"'
SINKS = """Sink #0
\tName: one
\tDescription: Built-in Audio
\tMute: no
\tVolume: front-left: 29491 /  45% / -20.81 dB
Sink #1
\tName: two
\tDescription: Desk Speakers
\tMute: no
\tVolume: front-left: 29491 /  45% / -20.81 dB"""


@unittest.skipIf(MISSING, "missing: " + ", ".join(MISSING))
class BloodQuick(ShellTest):
    height = 800
    prefix = "rice-quick-"
    tools = {
        **TOOLS,
        "pactl": f"""case "$1" in
  subscribe) echo $$ >> "$HOME/helpers"; : >> "$HOME/events"; exec tail -n0 -f "$HOME/events" ;;
  list) echo x >> "$HOME/lists"; echo "Event 'new' on client #5" >> "$HOME/events"; if [ -e "$HOME/.one" ]; then printf '%s\\n' '{SINKS}' | head -5; else printf '%s\\n' '{SINKS}'; fi ;;
  get-default-sink) cat "$HOME/sink" 2>/dev/null || echo one ;;
  set-default-sink) {LOG.format("pactl")}; echo "$2" > "$HOME/sink" ;;
esac""",
        "wpctl": LOG.format("wpctl") + """
[ "$1" = get-volume ] && echo "Volume: 0.45" && exit 0
[ -e "$HOME/.slow" ] && sleep 1
exit 0""",
        "nmcli": f"""case "$*" in
  monitor) echo $$ >> "$HOME/helpers"; exec sleep 60 ;;
  "radio wifi") echo enabled ;;
  "-t -f TYPE device") echo wifi ;;
  *"device wifi list") printf ' :60:WPA2:New\\n*:90:WPA2:Home\\n' ;;
  "-t -f TYPE,NAME connection show") echo "802-11-wireless:Home"; [ -e "$HOME/.vpn" ] && echo "vpn:New"; true ;;
  --ask*) {LOG.format("nmcli")}; read -r pw; printf '%s' "$pw" > "$HOME/password"
     [ -e "$HOME/.slow" ] && sleep 2; [ -e "$HOME/.wrong" ] && exit 4; : > "$HOME/joined" ;;
  "connection delete"*) {LOG.format("nmcli")} ;;
  *) echo "wifi:connected:Home" ;;
esac""",
        "bluetoothctl": """[ -e "$HOME/.bt-hangs" ] && exec sleep 60
case "$*" in
  show) echo "Powered: yes" ;;
  "devices Paired") echo "Device AA:BB:CC:DD:EE:FF Buds" ;;
  "devices Connected") ;;
  *) echo "$@" >> "$HOME/bluetooth.log" ;;
esac""",
        "hyprctl": LOG.format("hyprctl") + """
[ -e "$HOME/.slow" ] && sleep 1; exit 0""",
        "notify-send": LOG.format("notify"),
        "loginctl": LOG.format("loginctl"),
        "hyprshutdown": LOG.format("hyprshutdown"),
    }

    def said(self, name):
        f = self.home / f"{name}.log"
        return f.read_text().splitlines() if f.exists() else []

    def is_open(self):
        return self.pixel(1082, 100) != GROUND

    def open(self):
        self.assertEqual(self.tell("quick").returncode, 0)
        self.assertTrue(wait(self.is_open, 3), "no panel")
        time.sleep(0.8)  # until the tools have answered

    def gone(self):
        return wait(lambda: not self.is_open(), 3)

    def type(self, *words):
        subprocess.run(["wtype", "-s", "400", "-d", "40", *words], env={**self.env, "LC_ALL": "C.UTF-8"}, check=True, timeout=30)

    def keys(self, *names):
        self.type(*[w for n in names for w in ("-k", n)])

    def children(self):
        out = subprocess.run(["ps", "-o", "args=", "--ppid", str(self.bar.pid)], capture_output=True, text=True).stdout
        return [c for c in out.splitlines() if "nmcli" not in c and "pactl" not in c and "sleep 60" not in c and "tail -n0" not in c]

    def join_new(self, password):
        """To the Wi-Fi list, the second network, the password."""
        self.open()
        self.keys("Down", "Down", "Down", "Return")
        self.type("-s", "300", "-k", "Down", "-k", "Return", "-s", "400", password, "-s", "200", "-k", "Return")

    def test_open_and_close(self):
        self.open()
        self.shot("quick")
        r, g, b = self.pixel(1000, 84)  # the filled part of the volume slider
        self.assertTrue(r > 200 and g < 60 and b < 60, f"no slider: {(r, g, b)}")
        self.tell("quick")
        self.assertTrue(self.gone())
        self.open()
        self.keys("Escape")
        self.assertTrue(self.gone(), "Escape does not close it")
        self.open()
        self.mouse.click(100, 600)
        self.assertTrue(self.gone(), "a click outside does not close it")
        self.assertTrue(wait(lambda: not self.children(), 3), self.children())
        self.assertTrue(self.red(1), "the bar is gone")

    def test_one_panel_at_a_time(self):
        self.assertEqual(self.tell("launcher").returncode, 0)
        time.sleep(0.5)
        self.open()
        self.assertEqual(self.pixel(324, 200), GROUND, "the launcher is still there")
        a = subprocess.Popen([*self.order("quick")], env=self.bar_env)
        b = subprocess.Popen([*self.order("launcher")], env=self.bar_env)
        self.assertEqual((a.wait(5), b.wait(5)), (0, 0))
        time.sleep(1)
        self.assertIsNone(self.bar.poll())
        self.assertNotEqual(self.pixel(324, 200) == GROUND, self.pixel(1082, 100) == GROUND, "not exactly one panel")

    def order(self, *words):
        from blood_shell import SHELL
        return [str(SHELL), *words]

    def test_hanging_bluetooth(self):
        (self.home / ".bt-hangs").write_text("")
        start = time.monotonic()
        self.assertEqual(self.tell("quick").returncode, 0)
        self.assertTrue(wait(self.is_open, 1), "waits for bluetoothctl")
        self.assertLess(time.monotonic() - start, 1.5)
        time.sleep(6.5)
        self.tell("quick")
        self.assertTrue(self.gone())
        self.assertTrue(wait(lambda: not self.children(), 3), self.children())

    def test_volume_keeps_up(self):
        (self.home / ".slow").write_text("")
        self.open()
        before = len(self.said("wpctl"))
        self.type(*["-k", "Right"] * 8)
        time.sleep(2.5)
        said = self.said("wpctl")[before:]
        sets = [s for s in said if s.startswith("set-volume")]
        self.assertEqual(sets[-1], "set-volume -l 1 @DEFAULT_AUDIO_SINK@ 85%")
        self.assertLessEqual(len(sets), 3, sets)
        self.assertIn("get-volume @DEFAULT_AUDIO_SINK@", said, "the bar did not read the volume again")

    def test_password_goes_to_standard_input(self):
        (self.home / ".slow").write_text("")
        secret = "geheim wort ü"
        self.join_new(secret)
        self.assertTrue(wait((self.home / "password").exists, 3), "nmcli was not asked")
        for path in glob.glob("/proc/[0-9]*/cmdline"):
            try:
                with open(path, "rb") as f:
                    words = f.read()
            except OSError:
                continue
            self.assertNotIn(b"geheim wort", words.replace(b"\0", b" "), path) if b"wtype" not in words else None
        self.assertEqual((self.home / "password").read_text(), secret)
        self.assertEqual(self.said("nmcli"), ["--ask --wait 30 device wifi connect New"])
        self.shot("quick-wifi")
        # closing the panel does not stop it
        self.keys("Escape", "Escape")
        self.assertTrue(self.gone())
        self.assertTrue(wait((self.home / "joined").exists, 4), "stopped")

    def test_wrong_password(self):
        (self.home / ".wrong").write_text("")
        self.join_new("falsch123")
        self.assertTrue(wait(lambda: "connection delete id New" in self.said("nmcli"), 3), self.said("nmcli"))
        time.sleep(0.5)
        self.shot("quick-wrong")
        self.assertTrue(self.is_open())
        self.assertEqual(len(self.said("nmcli")), 2)

    def test_night_light(self):
        self.assertEqual(self.tell("night").returncode, 0)
        self.assertTrue(wait(lambda: self.said("hyprctl") == ["hyprsunset temperature 4000"], 3), self.said("hyprctl"))
        self.bar.terminate()
        self.bar.wait(5)
        self.bar = self.start(self.order(), self.bar_env)
        self.hypr.pid = self.bar.pid
        self.assertTrue(wait(lambda: len(self.said("hyprctl")) == 2, 5), "not applied at the start")
        self.assertEqual(self.said("hyprctl")[-1], "hyprsunset temperature 4000")
        self.assertTrue(wait(lambda: self.tell("night").returncode == 0, 3))
        self.assertTrue(wait(lambda: self.said("hyprctl")[-1] == "hyprsunset identity", 3), self.said("hyprctl"))

    def test_night_light_switched_twice_quickly(self):
        (self.home / ".slow").write_text("")
        self.tell("night")
        self.assertTrue(wait(lambda: len(self.said("hyprctl")) == 1, 3))
        self.tell("night")  # while the first call still runs
        self.assertTrue(wait(lambda: self.said("hyprctl")[-1] == "hyprsunset identity", 4), self.said("hyprctl"))

    def test_reading_does_not_set_off_the_next_reading(self):
        self.open()
        time.sleep(2)
        self.assertLessEqual(len((self.home / "lists").read_text().splitlines()), 3)
        with open(self.home / "events", "a") as f:
            f.write("Event 'change' on sink #0\n")
        self.assertTrue(wait(lambda: len((self.home / "lists").read_text().splitlines()) >= 2, 3))

    def area(self):
        return subprocess.run(["grim", "-t", "ppm", "-g", "890,50 390x400", "-"], env=self.env, capture_output=True, check=True).stdout

    def test_joined_while_closed(self):
        (self.home / ".slow").write_text("")
        self.open()
        self.keys("Down", "Down", "Down", "Return")
        time.sleep(0.5)
        before = self.area()
        self.type("-k", "Down", "-k", "Return", "-s", "400", "pw", "-s", "200", "-k", "Return", "-s", "200", "-k", "Escape", "-k", "Escape")
        self.assertTrue(self.gone())
        self.assertTrue(wait(lambda: (self.home / "joined").exists(), 5))
        time.sleep(0.5)
        self.open()
        self.keys("Down", "Down", "Down", "Return")
        time.sleep(0.8)
        self.shot("quick-after-join")
        self.assertTrue(self.area() == before, "still says it is joining")

    def test_a_profile_of_another_kind_stays(self):
        (self.home / ".vpn").write_text("")
        (self.home / ".wrong").write_text("")
        self.join_new("nope")
        time.sleep(1.5)
        self.assertEqual([l for l in self.said("nmcli") if "delete" in l], [])

    def test_next_output(self):
        self.assertEqual(self.tell("output").returncode, 0)
        self.assertTrue(wait(lambda: self.said("pactl") == ["set-default-sink two"], 3), self.said("pactl"))
        self.assertTrue(wait(lambda: self.said("notify") == ["-a rice -- Desk Speakers"], 3), self.said("notify"))
        self.tell("output")
        self.assertTrue(wait(lambda: self.said("pactl")[-1] == "set-default-sink one", 3), self.said("pactl"))
        self.assertTrue(wait(lambda: not self.children(), 3), self.children())

    def test_one_output_stays(self):
        (self.home / ".one").write_text("")
        self.assertEqual(self.tell("output").returncode, 0)
        time.sleep(1)
        self.assertEqual((self.said("pactl"), self.said("notify")), ([], []))

    def test_click_in_the_bar(self):
        self.mouse.click(1060, 26)  # the network in the bar
        self.assertTrue(wait(self.is_open, 3), "no panel")
        time.sleep(0.8)
        self.shot("quick-from-bar")
        self.keys("Escape")
        time.sleep(0.5)
        self.assertTrue(self.is_open(), "it was not the list that opened")
        self.keys("Escape")
        self.assertTrue(self.gone())

    def test_leaving(self):
        self.open()
        self.keys("Up", "Return")
        time.sleep(1)
        self.assertEqual(self.said("hyprshutdown"), [])
        self.assertTrue(self.is_open())
        self.keys("Return")
        self.assertTrue(wait(lambda: self.said("hyprshutdown") == ["-t Good night --post-cmd systemctl poweroff"], 4), self.said("hyprshutdown"))
        self.assertTrue(self.gone())
        self.open()
        self.keys("Up", "Up", "Up", "Up", "Return")
        self.assertTrue(wait(lambda: self.said("loginctl") == ["lock-session"], 3), self.said("loginctl"))
        self.assertTrue(self.gone())


if __name__ == "__main__":
    unittest.main()
