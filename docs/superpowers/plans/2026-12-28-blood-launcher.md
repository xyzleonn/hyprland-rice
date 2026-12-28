# Blood Launcher Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Super + Space opens a launcher drawn in Blood that finds apps, open windows and files, and does sums.

**Architecture:** The launcher is one more window of the running `rice-shell`. `rice-shell launcher` tells it to open over a socket. Everything slow or risky (file search, calculator, decoding icons) runs as a child process, so neither the bar nor typing ever waits for it.

**Tech Stack:** Blood 0.0.23 with `ui`, `regex`, `time`, `svg`, `image`; `fd`, `wl-copy`, `xdg-open`, `foot`; Python `unittest` with headless Sway, `wtype` for typing.

**Spec:** `docs/superpowers/specs/2026-12-28-blood-rice-design.md`. This plan is step 2 of its "Order".

## Global Constraints

- One look: colors only from `~/.local/state/rice/colors.json`, through `Look`.
- Terminal, lock and session keys never go through the shell.
- Blood windows live on one thread; no call in the loop may wait for a program.
- Old parts are switched off, not deleted. Without the new shell, the keys open the old launcher.
- `main` stays untouched. Work and pushes go to `claude/tender-cray-kn0ftz`.
- `blood check` passes, `blood lint` has no new warnings. New dependencies come from the `v0.0.23` tag, pinned in `package.lock`.

## Scope

**In:** apps, windows, files, calculator with units, money, dates and time zones.
**Out, as the design has it:** commands, settings search, notes, to-dos, timers, calendar, Ask, pins, keywords.
**Out, a call made here:** web search, color values, quitting programs, and searching the text inside files.
**Unchanged:** the emoji picker (Super + period) stays in the old shell for now. The design does not mention it, so whether to keep it has to be settled before step 5.

## What a test showed

Tried with a throwaway window on headless Sway:

- The window opens in 60 to 110 ms and shows its first frame after 80 to 140 ms, with a software graphics driver.
- Typing works, also `ü`. Over four openings with one lasting keyboard no letter was lost. A keyboard that connects at that very moment, such as a new `wtype` process, can lose its first keys: tests use **one** `wtype` process with `-s` pauses, and wait before the first key.
- The field gets the focus only through `Cmds.focus`. A Tab goes to the first thing that can be clicked. So the scene is sent an unused key (`F { n: 24 }`) whose message calls `cmds.focus(...)`.
- A window anchored to all four edges with `exclusive_zone: -1` covers the screen, and a click beside the panel arrives.
- An SVG icon at 64 px takes under 1 ms to decode, a PNG under 2 ms.

## Review Focus

1. Typing fast, then Enter before the calculator or `fd` has answered: Enter takes the row that is on top at that moment, never one from an older search. (Task 5, 6)
2. A `.desktop` file or icon that is broken, huge or not UTF-8: that entry or picture is missing, the shell keeps running. (Task 2, 4)
3. Super + Space twice quickly, or while the bar is restarting: open or closed, never two windows and never a dead key. (Task 1, 6)
4. File names with spaces, quotes, a leading `-` or a line break: opened as they are, never run through a shell. (Task 3)
5. An app started from the launcher lives on when the shell restarts or crashes. (Task 6)

## Files

| File | Job |
|---|---|
| `shell/calc/` | The finished calculator, moved from `rice/blood/calc/`, now also a library |
| `shell/bar/control.blood` | The socket: `rice-shell launcher` to the running shell |
| `shell/bar/apps.blood` | `.desktop` files: reading, matching, commands |
| `shell/bar/files.blood` | `fd`: arguments, reading, ranking |
| `shell/bar/icons.blood` | Finding, decoding and keeping icons |
| `shell/bar/launcher.blood` | State and rows, what a key does; no windows, no processes |
| `shell/bar/launcher_view.blood` | How it looks |
| `shell/bar/panel.blood` | Its window, its children, starting things |
| `rice/tests/test_blood_launcher.py` | The launcher as a whole |

---

### Task 1: Control socket and calculator inside `rice-shell`

**Files:** Move `rice/blood/calc/` to `shell/calc/`. Create `shell/bar/control.blood`, `control_tests.blood`. Modify `shell/workspace.blood`, `shell/bar/package.blood`, `shell/bar/main.blood`, `rice/blood/README.md`. Test: `rice/tests/test_blood_bar.py`.

**Interfaces:**
- Produces:
  - `pub fn calc.run(text: str) -> u8 needs { std.sys.Host }`, printing the same JSON lines as today
  - `enum Ask { Launcher { files: bool } }`; `fn parse_ask(line: str) -> Option<Ask>` for `launcher` and `launcher files`
  - `linear struct Control`; `fn Control.open(path: str) -> Option<Control>`; `fn Control.take(mut c: Control) -> Vec<Ask>` (never waits); `fn Control.fd(c: Control) -> i32`; `fn Control.close(move c: Control)`
  - `fn tell(path: str, words: Vec<str>) -> u8`: 0 when the shell answered `ok`, 1 when none runs, at most 1 second

The socket is `$XDG_RUNTIME_DIR/rice-shell.sock`, mode 0600. The shell removes a left-over one, but only while it holds the lock `rice-shell`, and removes its own at the end.

- [ ] **Step 1: Failing Blood tests:** `parse_ask` for both orders, for `launcher x`, an empty line and 5,000 characters (`.None`); two orders arriving in one read give two; half a line gives none until the rest arrives; a client that connects and says nothing does not hold up `take`.
- [ ] **Step 2: Failing whole-program tests:** `rice-shell calc '2+3'` prints `"copy": "5"`; `rice-shell launcher` without a running shell exits 1 within a second; with one it exits 0; a left-over socket file does not stop the shell from starting; `rice-shell launcher nonsense` exits 2 and prints the usage.
- [ ] **Step 3:** Implement. `wake` watches the control socket next to Hyprland's, so an order is taken at once and not after 100 ms.
- [ ] **Step 4:** Run the old calculator's tests against the new program, expect the same result as for `hypr/scripts/calc`:

```bash
printf '#!/bin/sh\nexec "%s/shell/out/rice-shell" calc "$@"\n' "$PWD" > /tmp/calc-test && chmod +x /tmp/calc-test && RICE_CALC=/tmp/calc-test python3 -B -m unittest rice.tests.test_launcher.Calc
```

- [ ] **Step 5:** Commit "feat(shell): control socket, calculator built in".

### Task 2: Apps

**Files:** Create `shell/bar/apps.blood`, `apps_tests.blood`.

**Interfaces:**
- Produces:
  - `struct App { id: str, name: str, generic: str, words: str, icon: str, exec: Vec<str>, dir: str, terminal: bool, class: str }`
  - `fn parse_app(id: str, text: str, languages: Vec<str>) -> Option<App>`
  - `fn read_apps(dirs: Vec<str>, languages: Vec<str>) -> Vec<App>`, sorted by name; the first folder with an id wins
  - `fn rate(name: str, words: str, q: str) -> u64`: 0 same, 1 starts with, 2 a word starts with, 3 initials, 4 contains, 5 every word somewhere, 9 not at all (the rules of `Apps.rate` in `quickshell/Apps.qml`)
  - `fn find_apps(apps: Vec<App>, recent: Vec<str>, q: str) -> Vec<u64>`, places in `apps`, best first, then last started, then by name
  - `fn start_words(a: App) -> Vec<str>`

- [ ] **Step 1: Failing tests:**
  - `Name[de]` is used for `de_DE.UTF-8`, `Name` otherwise. `NoDisplay=true`, `Hidden=true`, `Type=Link` and an entry without `Exec` give `.None`. Keys of `[Desktop Action new]` are ignored.
  - `OnlyShowIn=GNOME;` is left out, `OnlyShowIn=Hyprland;` stays, `NotShowIn=Hyprland;` is left out.
  - `Exec=code --new "%F" %U` gives `code`, `--new`; `Exec="/opt/My App/run" --x=%%` gives `/opt/My App/run`, `--x=%`; an open quote gives `.None`.
  - Hidden in `~/.local/share/applications`: the one with the same id in `/usr/share/applications` does not come back.
  - `vsc` finds "Visual Studio Code"; `fire` puts "Firefox" before "Campfire"; of two equal ones the last started is first.
  - `start_words` begins with `setsid`, `-f`; with a folder `env`, `-C`, the folder follow; with a terminal `foot` stands before the program.
  - A file of 2 MB and one that is not UTF-8 are skipped, the others are read.
- [ ] **Step 2:** Run them (fail), implement, run them (pass).
- [ ] **Step 3:** Commit "feat(shell): read and match apps".

### Task 3: Files

**Files:** Create `shell/bar/files.blood`, `files_tests.blood`.

**Interfaces:**
- Produces:
  - `struct Hit { path: str, name: str, folder: str, dir: bool }`, `folder` with `~`
  - `fn fd_words(home: str, q: str) -> Vec<str>`
  - `fn read_hits(raw: [u8], home: str, q: str, max: u64) -> Vec<Hit>`, best first

`fd` gets the arguments and the skipped folders of `hypr/scripts/search-files`, plus `--max-results 20000`. Ranking as in its `rank`, then the shorter path. `fd` marks folders with a `/` at the end, so no `stat` is needed.

- [ ] **Step 1: Failing tests:** `inv 24` finds `invoice-2024.pdf` with every word in the path and one in the name; a name that is the search comes first; names with a line break, a quote and a leading `-` arrive unchanged; one that is not UTF-8 is left out and the next is kept; `.config` searches hidden folders, `.pdf` does not; the search `--exec rm` arrives behind `--` as plain text; 20,000 hits are ranked in under 50 ms.
- [ ] **Step 2:** Run them (fail), implement, run them (pass). Compare with `hypr/scripts/search-files` for five searches on a folder with 200 made-up files: same first five.
- [ ] **Step 3:** Commit "feat(shell): search files".

### Task 4: Icons

**Files:** Create `shell/bar/icons.blood`, `icons_tests.blood`. Modify `shell/bar/main.blood`, `shell/bar/package.blood`, `rice/packages.txt` if a needed package is missing.

**Interfaces:**
- Produces:
  - `fn find_icon(name: str, dirs: Vec<str>) -> Option<str>`: a path as it is; else `Papirus-Dark`, then `hicolor`, then `pixmaps`; the size closest to 64 from above, SVG before PNG
  - `rice-shell icon PATH`: exactly 64 x 64 x 4 bytes RGBA on stdout and exit 0, or exit 1
  - `linear struct Icons`; `fn Icons.want(mut i: Icons, name: str)`; `fn Icons.collect(mut i: Icons, mut win: ui.Window) -> bool`; `fn Icons.get(i: Icons, name: str) -> ui.ImageId` (`ImageId.none()` until it is there); `fn Icons.forget_window(mut i: Icons)`

Decoding runs as its own process, so a broken picture cannot take the bar along. At most 4 at a time, each at most 2 seconds. Pictures are kept as pixels for the next opening, at most 200; a new window gets them uploaded again.

- [ ] **Step 1: Failing tests:** the right file out of a made-up theme folder; an icon name with `../` is not looked up; a PNG of 256 x 256 comes out as 64 x 64; a cut-off PNG, an empty SVG and a 20 MB file exit 1; a name without a file is asked for once, not on every frame.
- [ ] **Step 2:** Run them (fail), implement, run them (pass).
- [ ] **Step 3:** Commit "feat(shell): app icons".

### Task 5: What the launcher shows and does

**Files:** Create `shell/bar/launcher.blood`, `launcher_view.blood` and their tests. Modify `shell/bar/hypr.blood`.

**Interfaces:**
- Consumes: `App`, `find_apps`, `rate`, `Hit`, `Look`.
- Produces:
  - `struct Win { address: str, title: str, class: str, space: str }`; `fn read_windows(clients: str) -> Vec<Win>`, last used first; `fn window_command(address: str) -> str`, only for `0x` and hex digits: `dispatch hl.dsp.focus({ window = "address:0x..." })`, sent after the launcher has closed
  - `struct Sum { text: str, copy: str, hint: str }`; `fn parse_sum(line: str, asked: str) -> Option<Sum>`
  - `enum Act { App { at: u64 }, Window { address: str }, Copy { text: str }, Open { path: str }, Folder { path: str }, AllFiles }`
  - `struct Row { section: str, title: str, hint: str, icon: str, act: Act }`
  - `struct Launcher`, an `ui.App<Key>`; `fn Launcher.rows(l: Launcher) -> Vec<Row>`; `fn Launcher.take_sum(mut l, line: str)`, `fn Launcher.take_hits(mut l, asked: str, hits: Vec<Hit>)`; what is to happen is left in `l.todo: Option<Act>` and `l.closing: bool`

Panel 640 wide, a fifth of the screen from the top, at most 9 rows of 44, in `surface` at 92% opacity:

```
  󰍉  fire
  ------------------------------------------
  Apps
  [icon] Firefox            Web Browser        <- chosen: background primary, text ink
  Open windows
  [icon] Fireworks - YouTube       Workspace 3
  Files
  󰈔  fire-safety.pdf               ~/Documents
```

Order: calculator, then apps (8) and windows (4), the group with the better best match first, then files (5) and "All files with ..." if there are more. Without a search: apps, last started first. Files from two letters on. In file mode (Super + Shift + Space) only files, up to 80.

| Key | Does |
|---|---|
| Up, Down, Tab, Shift + Tab | Choose, going round at the ends |
| Page Up, Page Down | Nine rows |
| Enter | Start, focus, copy the result, open the file |
| Ctrl + Enter | Open the folder of a file |
| Escape, click outside | Close |

- [ ] **Step 1: Failing tests:**
  - Rows for `fire` in the order above; for an empty search recent apps first; nothing found shows "Nothing found.", and "Searching…" while `fd` still runs in file mode.
  - A new letter chooses the first row again. Hits and sums for an older search are thrown away; the previous hits stay only as far as they fit the new search.
  - Files or a sum arriving late do not move the choice away from a row chosen with the arrow keys.
  - Every key of the table; a click on a row does the same as Enter; the wheel moves the list and the chosen row is always in view.
  - The shell's own windows and unmapped ones are not listed. `window_command` refuses `0x1" })`.
  - A title of 500 characters stays on one line and does not cover the hint.
- [ ] **Step 2:** Run them (fail), implement, run them (pass).
- [ ] **Step 3:** Commit "feat(shell): launcher rows, keys and look".

### Task 6: The window, and starting things

**Files:** Create `shell/bar/panel.blood`, `rice/tests/test_blood_launcher.py`. Modify `shell/bar/main.blood`; move the set-up both test files need from `test_blood_bar.py` to `rice/tests/blood_shell.py`.

**Interfaces:**
- Consumes: all of the above.
- Produces: `linear struct Panel`; `fn Panel.new() -> Panel`; `fn Panel.toggle(mut p: Panel, files: bool, w: World)`; `fn Panel.is_open(p: Panel) -> bool`; `fn Panel.round(mut p: Panel, w: World) -> bool`; `fn Panel.close(move p: Panel)`

Window: namespace `rice-launcher`, layer `Overlay`, anchored to all edges, zone -1, keyboard `Exclusive`, on the monitor Hyprland has focused. While it is open, each bar waits 0 ms and the panel 10 ms; closed, everything is as before.

A new letter ends the running `fd` and `calc` and starts them again, `fd` 90 ms after the last letter. `calc` only runs if the search has a digit, `pi`, or one of the date words the old launcher looks for. Apps are read when the launcher opens and again at most every 5 seconds.

Things are started with `setsid -f`, so they outlive the shell: `start_words(app)`, `wl-copy -- TEXT`, `xdg-open PATH`. Started apps go to the front of `recent` in `~/.local/state/rice/launcher.json` (12 ids, written to a new file and renamed). Without that file the list is taken from the old `apps.json`, which is never changed.

- [ ] **Step 1: Failing whole-program tests** (one `wtype` process per test):
  - `rice-shell launcher` shows the panel, a second one closes it, five in a row leave one window or none and the bar alive.
  - Typing the name of a made-up app and Enter starts it, with the launcher gone; after ending `rice-shell` the app still runs. Next time it is first.
  - `2+3`, Enter: `wl-copy` (a stand-in) got `5`. `fd` as a stand-in that never answers: typing and the clock go on.
  - A file called `a b'c -x.txt` reaches `xdg-open` (a stand-in) as one argument.
  - Escape and a click outside close it. Afterwards no child process and no window is left.
  - An app icon that is not a picture: no crash, the row is there.
  - The bar's own tests still pass.
- [ ] **Step 2:** Run them (fail), implement, run them (pass).
- [ ] **Step 3:** Open and close it 50 times: open files and children as before, memory at most 10 MB more than after the fifth time.
- [ ] **Step 4:** Commit "feat(shell): launcher".

### Task 7: Keys, notes, review

**Files:** Modify `hypr/hyprland.lua`, `rice/blood/README.md`, `rice/packages.txt`; test: `rice/tests/test_blood_shell.py`.

- [ ] **Step 1: Failing test:** with a stand-in `rice-shell` that exits 1 the command bound to Super + Space calls `qs ipc call ui toggle launcher`, with one that exits 0 it does not. The same for Super + Shift + Space and `launcher files`.
- [ ] **Step 2:** Bind `~/.local/bin/rice-shell launcher || qs ipc call ui toggle launcher` and the files variant. Blur the layer `rice-launcher` like `rice-panel`, without Hyprland's own animation. `luac5.4 -p` on all `hypr/*.lua`.
- [ ] **Step 3:** README: what the launcher finds, its keys, what it no longer does.
- [ ] **Step 4:** Everything once more: `blood check`, `blood lint`, `blood test bar`, the three `test_blood_*.py`, `rice/test`. Screenshots of an empty search, a sum, and file mode.
- [ ] **Step 5:** Review of the whole change by a fresh reviewer, fix what matters, commit, push.

**To check on the real computer:** how fast it opens, blur, keys right after Super + Space, two monitors, real icons, starting a terminal app, copying a result.
