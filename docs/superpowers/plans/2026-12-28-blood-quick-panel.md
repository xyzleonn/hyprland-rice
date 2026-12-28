# Blood Quick Panel Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Quick panel (sound, Wi-Fi, Bluetooth, night light, session), clipboard history and screenshots, all from `rice-shell`.

**Architecture:** Each panel is a window of the running shell, opened over the control socket like the launcher. State and rows live in files without windows or processes; one file runs the programs. Taking a screenshot is a process of its own (`rice-shell shot copy`), because it waits for the person.

**Tech Stack:** Blood 0.0.23; `pactl`, `wpctl`, `nmcli`, `bluetoothctl`, `hyprctl hyprsunset`, `cliphist`, `wl-clipboard`, `grim`, `slurp`, `satty`, `tesseract`, `notify-send`; Python `unittest` on headless Sway.

**Spec:** `docs/superpowers/specs/2026-12-28-blood-rice-design.md`. This plan is step 3 of its "Order".

## Global Constraints

- One look: colors only from `~/.local/state/rice/colors.json`, through `Look`.
- Terminal, lock and session keys never depend on the shell.
- Blood windows live on one thread; no call in the loop may wait for a program.
- Old parts are switched off, not deleted. Without the new shell, the keys open the old panels.
- `main` stays untouched. Work and pushes go to `claude/tender-cray-kn0ftz`.
- `blood check` passes, `blood lint` has no new kinds of warnings.
- Nothing copied, no network name and no password ever goes through a shell command line. A password is never an argument of a program, never written to a file or a log.

## Scope

**In:** what the design lists: volume and output, Wi-Fi, Bluetooth, night light, clipboard history, screenshots with text recognition.

**Calls made here** (say so if one is wrong):

| Call | Why |
|---|---|
| Lock, log off, restart and power off get a row in the quick panel | Super + Shift + Escape opens the old dashboard for this today, and the design gives it no new home |
| Super + A (next sound output) and Super + N (night light) move to the new shell too | They belong to the same parts |
| Night light is on or off; no schedule, no "by the sun" | `hyprsunset` can do times itself in `hyprsunset.conf` |
| Microphone and volume per app go | The design says "volume and output" |
| Pinned clipboard entries go | The design says "a list on top of `cliphist`" |
| The preview in the corner after a screenshot becomes a notification; the color picker goes | Not in the design |
| Pairing a new Bluetooth device opens `bluetoothctl` in a terminal | Pairing needs a dialog for codes; connecting known devices is the everyday case |
| Wi-Fi with a user name (802.1X) is only used if it is already set up, else the row points to `nmtui` | Rare at home |

## What tests showed

- A password field does not exist in `ui`. A row with `on_click`, `on_key` and `on_input` works as one: after `Cmds.focus` it gets `InputKind.Text`, also `ü` and spaces, and draws dots.
- A slider does not exist either. `v.on_drag() { d => … }` gives the pointer and the rectangle: `(d.x - d.rect.x) / d.rect.w`.
- One generic `Sheet<A, M>` with `A: ui.App<M>` can hold and run any panel.
- `pactl -f json` (16.1) prints `(null)` for the name of an output with `ö` in it. `LC_ALL=C.UTF-8 pactl list sinks` prints it correctly and in English. So the text form is read.
- `cliphist decode` and `delete` take `ID<Tab>` on standard input. Without the tab, 0.4 says "input not prefixed with id".
- `cliphist list` names a picture `[[ binary data 3 KiB png 300x200 ]]` or `binary data image/png`, depending on the version. Other binary data can be listed raw, as invalid UTF-8.
- Not tested: `nmcli --ask` with the password on standard input against a real network. Task 3 keeps this in one place, and it is first on the list for the real computer.

## Review Focus

1. A wrong Wi-Fi password: a clear message, the field open again, and the profile `nmcli` may have left is removed, but never one that existed before. (Task 2, 3)
2. A program that hangs or is missing (`bluetoothctl` without an adapter, no Wi-Fi, no `hyprsunset`): its part is missing or says so, the rest of the panel works, the bar goes on. (Task 1, 3)
3. Dragging the volume quickly: the last value wins, and no pile of `wpctl` processes builds up. (Task 3)
4. Clipboard entries that are broken: 5 MB of text on one line, invalid UTF-8, broken pictures, an entry deleted meanwhile. (Task 4)
5. Screenshots: Escape in `slurp` leaves the clipboard as it was, and no panel of ours is in the picture. (Task 5)

## Files

| File | Job |
|---|---|
| `shell/bar/sheet.blood` | One panel window: opening, focus, a round of the loop. For all panels, the launcher too |
| `shell/bar/panel.blood` | Which panel is open; only one at a time |
| `shell/bar/devices.blood` | Reads outputs, networks, Bluetooth devices; the commands that change them |
| `shell/bar/quick.blood`, `quick_view.blood` | Quick panel: state and keys; look |
| `shell/bar/quick_run.blood` | Its programs, night light |
| `shell/bar/clips.blood`, `clips_view.blood` | Clipboard: entries, search, keys; look and programs |
| `shell/bar/shot.blood` | `rice-shell shot MODE`, and the small panel to choose |
| `rice/tests/test_blood_quick.py`, `test_blood_clips.py`, `test_blood_shot.py` | Each as a whole, on `blood_shell.ShellTest` |

---

### Task 1: One window for all panels

**Files:** Create `shell/bar/sheet.blood`. Modify `panel.blood`, `control.blood`, `main.blood`, their tests, `rice/tests/test_blood_launcher.py`.

**Interfaces:**
- Produces:
  - `struct Sheet<A, M> { win: ui.Window, scene: ui.Scene<M>, app: A, fresh: bool }`; `fn open_sheet<A: ui.App<M>, M: std.Storable>(name: str, move app: A) -> Option<Sheet<A, M>>`; `fn Sheet.round<A, M>(mut s: Sheet<A, M>, wait_ms: u64) -> bool`
  - `enum Ask { Launcher { files: bool }, Quick, Clipboard, Shots, Night, Output }`, said as `launcher`, `launcher files`, `quick`, `clipboard`, `shots`, `night`, `output`
  - `fn Panel.order(mut p: Panel, ask: Ask, look: Look, status: Status) -> bool`, replacing `toggle`. False if the window could not be opened
  - `Control.take` returns callers that still wait: `linear struct Order { ask: Ask, … }`; `fn Order.answer(move o: Order, done: bool)` says `ok` or `no`. A late caller's order is still dropped before it is carried out

- [ ] **Step 1: Failing Blood tests:** `parse_ask` for all seven orders; an order answered with `done: false` makes `tell` return 1; an order of a caller who has gone away is not handed out.
- [ ] **Step 2: Failing whole-program tests:** `rice-shell quick` while the launcher is open closes the launcher and opens the panel (an empty one for now); the same order again closes it; two different orders at once leave one window.
- [ ] **Step 3:** Implement. The launcher runs on `Sheet`. This also closes a left-over of step 2: a launcher that cannot open now makes the old one open.
- [ ] **Step 4:** `blood test bar`, `test_blood_launcher.py`, `test_blood_bar.py` pass unchanged otherwise. Commit "refactor(shell): one window type for all panels".

### Task 2: Reading and changing devices

**Files:** Create `shell/bar/devices.blood`, `devices_tests.blood`.

**Interfaces:**
- Produces:
  - `struct Speaker { name: str, title: str, percent: u64, muted: bool, chosen: bool }`; `fn read_speakers(list: str, chosen: str) -> Vec<Speaker>` from `pactl list sinks` and `pactl get-default-sink`. Without a description the title is the name
  - `enum Lock { Open, Password, Login }`; `struct Network { name: str, strength: u64, lock: Lock, active: bool, saved: bool }`; `fn read_networks(scan: str, saved: str) -> Vec<Network>` from `nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list` and `nmcli -t -f TYPE,NAME connection show`
  - `struct Gadget { address: str, name: str, connected: bool }`; `fn read_gadgets(paired: str, connected: str) -> Vec<Gadget>` from `bluetoothctl devices Paired` and `devices Connected`
  - `enum Change { Volume { percent: u64 }, Mute, Speaker { name: str }, WifiPower { on: bool }, Join { name: str }, JoinNew { name: str }, Forget { name: str }, BluetoothPower { on: bool }, Connect { address: str }, Disconnect { address: str } }`; `fn change_words(c: Change) -> Vec<str>`

| Change | Command |
|---|---|
| `Volume` | `wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 45%` |
| `Mute` | `wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle` |
| `Speaker` | `pactl set-default-sink NAME` |
| `WifiPower` | `nmcli radio wifi on` / `off` |
| `Join` | `nmcli --wait 30 connection up id NAME` |
| `JoinNew` | `nmcli --ask --wait 30 device wifi connect NAME`, the password and a line break on standard input |
| `Forget` | `nmcli connection delete id NAME` |
| `BluetoothPower` | `bluetoothctl power on` / `off` |
| `Connect`, `Disconnect` | `bluetoothctl connect ADDRESS` / `disconnect ADDRESS` |

- [ ] **Step 1: Failing tests** with recorded output: two outputs, one named `Kopfhörer`, one without a description; a network seen by three access points is listed once with the best strength, the active one first, then by strength; hidden networks (empty name) are left out; names with `:`, `\`, a leading `-` and spaces come out whole; `WPA2 802.1X` is `Login`; `WPA2 WPA3` is `Password`; an empty field is `Open`; saved networks are marked; a Bluetooth device without a name shows its address; an address that is not six hex pairs is dropped; every parser returns an empty list for empty and nonsense text.
- [ ] **Step 2:** Test `change_words` for each row of the table, and that no `Change` can carry a password.
- [ ] **Step 3:** Implement; `nmcli` fields through the existing `fields`. Commit "feat(shell): read outputs, networks and Bluetooth devices".

### Task 3: Quick panel

**Files:** Create `shell/bar/quick.blood`, `quick_view.blood`, `quick_run.blood`, `quick_tests.blood`, `rice/tests/test_blood_quick.py`. Modify `panel.blood`, `main.blood`, `view.blood`.

**Interfaces:**
- Consumes: Task 1 and 2.
- Produces:
  - `struct Quick { look, speakers, networks, gadgets, wifi_on: Option<bool>, bluetooth_on: Option<bool>, night: bool, shown: Shown, secret: str, asking: Option<str>, busy: Option<str>, error: str, todo: Vec<Deed>, closing: bool, … }`; `fn Quick.press(mut q: Quick, t: Tap)`
  - `enum Shown { Main, Outputs, Wifi, Bluetooth }`: the lists open in place, one at a time
  - `enum Deed { Change(Change), Password { name: str, secret: str }, Night, Session { what: Leave }, Pair }`; `enum Leave { Lock, LogOff, Restart, PowerOff }`
  - `linear struct QuickRun`; `fn QuickRun.round(mut r: QuickRun, mut q: Quick) -> bool`
  - `fn Night.load() -> bool`, `Night.set(on: bool)`: kept in `~/.local/state/rice/night`

Look, 380 wide, top right under the bar, at most as high as the screen (lists scroll):

```
 󰕾  ━━━━━━━━━●─────────  45 %
     Headset                 ›
 ┌ Wi-Fi ──────┐ ┌ Bluetooth ──┐
 │ Home      › │ │ 1 device  › │
 └─────────────┘ └─────────────┘
 ┌ Night light ┐
 │ Off         │
 └─────────────┘
  Lock   Log off   Restart   Power off
```

A click on a tile switches it, on its arrow opens the list. Up, Down, Tab choose, Enter acts, Left and Right move the volume by 5, Escape closes the list, then the panel. Log off, restart and power off ask for a second press ("Really restart?") that lasts 4 seconds. A click on network or Bluetooth in the bar opens the panel with that list.

Session commands: `loginctl lock-session`; `hyprshutdown -t 'Good night' --post-cmd 'systemctl poweroff'` and the two others exactly as in `quickshell/UI.qml`, started with `setsid -f`.

Night light on: `hyprctl hyprsunset temperature N`, off: `hyprctl hyprsunset identity`. N is `nightTemp` in `~/.config/rice/settings.json`, else 4000. At the start of the shell the kept state is applied, tried again every 2 seconds, five times, until `hyprctl` succeeds.

- [ ] **Step 1: Failing Blood tests:** dragging to the middle gives `Volume { 50 }`, outside the ends 0 and 100; ten drags before the first program ends give two runs, the second with the last value; choosing a saved network gives `Join`, a new one with a password asks first and gives `Password`, an open one `JoinNew`, a `Login` one that is not saved only the hint; the secret is empty after sending, after Escape and after closing; a second press within 4 seconds restarts, one after 5 seconds does not; a missing part has no tile; all controls are inside the panel at 1920x1080 and 853x480; the password is drawn as dots only.
- [ ] **Step 2: Failing whole-program tests** with stand-ins that log their arguments and standard input: opening shows the panel within 1 second though `bluetoothctl` hangs; typing a password sends it on standard input, and it is in no `/proc/*/cmdline` meanwhile; after a failure (`exit 4`) the error shows and `connection delete` runs only for a network that was not saved before; the volume in the bar follows; Super + N twice leaves `identity`; the state of the night light survives a restart; the panel closed while `nmcli` works does not stop it; no child is left after closing.
- [ ] **Step 3:** Implement. Lists are read again when the panel opens, after each change, and when `pactl subscribe` or `nmcli monitor` speaks. Wi-Fi is scanned while its list is open, every 10 seconds.
- [ ] **Step 4:** `rice-shell output` chooses the next output and says its name with `notify-send`. Test with two, one and no output.
- [ ] **Step 5:** Commit "feat(shell): quick panel".

### Task 4: Clipboard

**Files:** Create `shell/bar/clips.blood`, `clips_view.blood`, `clips_tests.blood`, `rice/tests/test_blood_clips.py`. Modify `icons.blood`, `panel.blood`, `main.blood`.

**Interfaces:**
- Produces:
  - `struct Clip { id: str, text: str, picture: bool, hint: str }`; `fn read_clips(raw: [u8]) -> Vec<Clip>`: at most 300, text cut to 200 characters, invalid UTF-8 without a picture is "Binary data"
  - `struct Clips`; `fn Clips.press(mut c: Clips, k: ClipKey)`; `enum ClipDeed { Copy { id }, Delete { id }, Wipe }`
  - `rice-shell clip ID`: the pixels of a picture entry, as `rice-shell icon` does for a file. `Icons` gets a second instance whose names are entry ids: `Icons.of_clips(program)`

Same panel and rows as the launcher, with the field on top. Search is "every word is in the text". Enter copies and closes, Shift + Delete removes, "Clear history" at the bottom asks for a second press.

An id is digits only; it goes as `ID<Tab>` on standard input. Copying is `rice-shell clip-copy ID`, started with `setsid -f`: it reads the entry from `cliphist` and hands the bytes to `wl-copy`. An entry that is gone by then changes nothing.

- [ ] **Step 1: Failing Blood tests:** both ways `cliphist` names pictures; a 5 MB line; invalid UTF-8; a text with a tab in it; an id that is not a number is dropped; deleting keeps the row chosen that moved up; searching for two words.
- [ ] **Step 2: Failing whole-program tests** against the real `cliphist` with its own `XDG_CACHE_HOME`: store three texts and a PNG, open, search, Enter: `wl-paste` prints the entry byte for byte, also one with line breaks at the end; the PNG arrives as `image/png`; Shift + Delete removes one from `cliphist list`; wipe needs two presses; an empty history says "Nothing copied yet."; a broken picture shows a sign, no crash.
- [ ] **Step 3:** Implement. Commit "feat(shell): clipboard history".

### Task 5: Screenshots

**Files:** Create `shell/bar/shot.blood`, `shot_tests.blood`, `rice/tests/test_blood_shot.py`. Modify `panel.blood`, `main.blood`.

**Interfaces:**
- Produces: `rice-shell shot copy|edit|text|save|screen` (exit 0 also after Escape in `slurp`, 1 with a notification if something failed, 2 with the usage); the panel `shots` with five buttons, keys 1 to 5 and Enter

| Mode | What happens |
|---|---|
| `copy` | area to the clipboard as PNG |
| `edit` | area into `satty`, which saves to `~/Pictures/Screenshots` |
| `text` | area through `tesseract` with every installed language, text to the clipboard |
| `save` | area to `~/Pictures/Screenshots/2026-12-28_14-05-09.png` |
| `screen` | the focused monitor to the same folder |

After choosing in the panel, its window is closed first and the shot starts 200 ms later, so it is not in the picture. Every program is started with a list of arguments, no shell. Temporary pictures are mode 0600 in `$XDG_RUNTIME_DIR/rice-shot` and removed at the end.

- [ ] **Step 1: Failing Blood tests:** the languages out of `tesseract --list-langs` (without `osd`, joined by `+`, none gives `eng`); text without empty lines at the end; the file name for a given time, with `-2` if it exists.
- [ ] **Step 2: Failing whole-program tests** on Sway with real `grim` and a stand-in `slurp`: `copy` puts a PNG with the background's color and the chosen size into the clipboard; `slurp` ending with 1 leaves clipboard and folder alone; `save` and `screen` write files with the right size; `text` reads "Hello 42" from a picture shown on the screen; `grim` failing gives a notification and exit 1; choosing 5 in the panel gives a picture without the panel in it.
- [ ] **Step 3:** Implement. Commit "feat(shell): screenshots".

### Task 6: Keys, notes, review

**Files:** Modify `hypr/hyprland.lua`, `quickshell/Night.qml`, `rice/packages.txt`, `rice/blood/README.md`; test: `rice/tests/test_blood_shell.py`.

| Keys | New | Without the new shell |
|---|---|---|
| Super + D | `rice-shell quick` | old dashboard |
| Super + Shift + Escape | `rice-shell quick` | old dashboard |
| Super + V | `rice-shell clipboard` | old clipboard |
| Super + N | `rice-shell night` | old night light |
| Super + A | `rice-shell output` | old switch |
| Super + Shift + P | `rice-shell shots` | old panel |
| Super + P, Super + Shift + T | `rice-shell shot copy`, `shot text` | `scripts/screenshot copy`, `text` |

- [ ] **Step 1: Failing test:** extend `test_launcher_keys` to every row: the old command runs if `rice-shell` is missing or exits 1, not if it exits 0. For the last row the old script runs only if the program is missing, so that a failed screenshot is not taken twice.
- [ ] **Step 2:** Bind them. Blur and no animation for the layers `rice-quick`, `rice-clipboard`, `rice-shots`.
- [ ] **Step 3:** With `RICE_BLOOD_BAR=1`, `Night.qml` leaves `hyprsunset` alone, else both shells would switch it.
- [ ] **Step 4:** README: panels, keys, what they no longer do. `libpulse` (`pactl`) and `networkmanager` (`nmcli`) into `rice/packages.txt`.
- [ ] **Step 5:** Everything once more: `blood check`, `blood lint`, `blood test bar`, all `test_blood_*.py`, the other tests as before the change. Pictures of each panel.
- [ ] **Step 6:** Review of the whole change by a fresh reviewer, fix what matters, commit, push.

**To check on the real computer:** joining a new Wi-Fi with a right and a wrong password; switching the output with real devices; connecting headphones; night light and its state after logging in again; `satty`; text recognition; each session button.
