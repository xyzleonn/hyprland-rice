import os, subprocess, tempfile, unittest
from pathlib import Path

SCRIPT = Path.home() / ".config/hypr/scripts/share-picker"
# stands in for the shell: takes the request and answers through the pipe
QS = """#!/bin/bash
printf '%s\\n' "$@" > "$HOME/args"
[ -n "${ANSWER+x}" ] || { echo "Not ready to accept queries yet."; exit 0; }
(sleep 0.1; echo "$ANSWER" > "$5") > /dev/null 2>&1 &
echo ok
"""


class SharePicker(unittest.TestCase):
    def run_script(self, answer, *args, slurp="echo DP-1@10,20,300,200"):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            for name, body in {"qs": QS, "slurp": f"#!/bin/sh\n{slurp}\n", "hyprland-share-picker": '#!/bin/sh\necho "[SELECTION]/old $*"\n'}.items():
                (home / name).write_text(body)
                (home / name).chmod(0o755)
            env = {"HOME": tmp, "XDG_RUNTIME_DIR": tmp, "PATH": f"{tmp}:/usr/bin", "XDPH_WINDOW_SHARING_LIST": "7[HC>]a b[HT>]c;d[HE>]9[HA>]",
                "XDPH_OUTPUT_SHARING_LIST": "4:DP-1:0:0:1:1;"} | ({} if answer is None else {"ANSWER": answer})
            out = subprocess.run([str(SCRIPT), *args], env=env, capture_output=True, text=True, timeout=10).stdout
            self.assertEqual(list(home.glob("rice-share-*")), [])
            self.args = (home / "args").read_text().splitlines()
            return out

    def test_answers(self):
        self.assertEqual(self.run_script("/screen:DP-1"), "[SELECTION]/screen:DP-1\n")
        self.assertEqual(self.args[5:], ["7[HC>]a b[HT>]c;d[HE>]9[HA>]", "4:DP-1:0:0:1:1;", "false"])
        self.assertEqual(self.run_script("r/window:7", "--allow-token"), "[SELECTION]r/window:7\n")
        self.assertEqual(self.args[-1], "true")

    def test_area(self):
        self.assertEqual(self.run_script("r/area"), "[SELECTION]r/region:DP-1@10,20,300,200\n")
        self.assertEqual(self.run_script("/area", slurp="exit 1"), "")

    def test_cancel(self):
        self.assertEqual(self.run_script(""), "")

    def test_without_shell(self):
        self.assertEqual(self.run_script(None, "--allow-token"), "[SELECTION]/old --allow-token\n")


if __name__ == "__main__":
    unittest.main()
