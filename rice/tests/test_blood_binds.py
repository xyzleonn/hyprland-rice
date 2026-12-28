#!/usr/bin/env python3
"""Commands in hyprland.lua that Hyprland would not run."""
import re
import unittest
from pathlib import Path

LUA = Path(__file__).resolve().parents[2] / "hypr/hyprland.lua"


class Binds(unittest.TestCase):
    def test_no_command_starts_with_a_shell_bracket(self):
        # Hyprland reads a leading [...] of exec_cmd as window rules and cuts it off.
        found = [line.strip() for line in LUA.read_text().splitlines() if re.search(r'"\[ ', line)]
        self.assertEqual(found, [])


if __name__ == "__main__":
    unittest.main()
