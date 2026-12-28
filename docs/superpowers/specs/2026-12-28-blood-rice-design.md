# A new, lean rice drawn in Blood

Status: approved 2026-12-28. Items marked *(call)* were filled in, not asked for.

## Why

The rice grew by adding things over time. The new one keeps what gets used, has a single look, and has its own shell written in Blood instead of Quickshell (QML).

## Goals

- One look. Its colors come from the wallpaper through matugen, as today. No theme files, no theme picker.
- Bar, launcher, panels and settings are drawn by one Blood program.
- Helper scripts that stay are part of that program, or small Blood tools.
- Much less to maintain: today it is about 14,400 lines of QML, 40 scripts and 10 Lua files.

## Not goals

- Feature parity with the current rice.
- Replacing Hyprland, its Lua config, matugen, foot, or other finished programs.
- Running on anything but Arch-based systems with Hyprland.

It would be a failure if the desktop could not be locked, or if a crash of the shell left no way to open a terminal. Lock, terminal and session keys are therefore bound in Hyprland and never depend on the shell.

## What stays

| Part | How |
|---|---|
| Bar | Blood: workspaces, window title, clock, sound, network, Bluetooth, battery |
| Launcher | Blood: apps, windows, files (`fd`), calculator (the finished `calc` port, built in) |
| Quick panel | Blood: volume and output (`wpctl`), Wi-Fi (`nmcli`), Bluetooth (`bluetoothctl`), night light (`hyprsunset`) |
| Clipboard history | Blood list on top of `cliphist` |
| Screenshots | `grim`, `slurp`, `satty`, text recognition with `tesseract` |
| Settings | Blood: monitors, wallpaper, list of shortcuts |
| Colors | matugen templates for the shell, foot, GTK and Firefox *(call: Discord and Spotify templates go)* |

## What other programs take over

Blood 0.0.23 has no D-Bus library and no session-lock windows, so the shell cannot do these safely.

| Part | Program |
|---|---|
| Notifications | `mako`, colored by matugen |
| Lock screen | `hyprlock` (today it is the fallback), started by `hypridle` |
| Login screen | `greetd` with `tuigreet` *(call)* |
| Wallpaper | `swaybg` *(call)* |

**The tray icons go** in the first version: they need D-Bus.

## What goes

- The themes Retro, Kawaii XP, Laternenlicht and Blumenwiese, the XP title bars, and code that only serves them
- Bar presets, dock, taskbar, start menu, desktop widgets, pets
- Lyrics, equalizer, media player panel, recording, clips and instant replay
- AI usage, Ask, GitHub heatmap, frame generation
- To-dos, notes, calendar, weather, focus timer, work modes, profiles
- Boot screen, built-in updater, backup, cleanup, folder icons, fastfetch settings

`main` keeps the full old rice, so anything can come back from there.

## Approaches

1. **Quickshell shell, Blood helper tools.** Least risk; tray, notifications and lock keep working. Still two languages, and the shell is not in Blood.
2. **Blood shell, finished programs for D-Bus and lock.** One program to maintain, most of it in Blood. More work, a pre-alpha toolkit, no tray at first.
3. **Everything in Blood,** including D-Bus, notifications and lock. Would mean writing a D-Bus library and session lock first. A mistake in a lock screen is a security hole.

Picked: the shell in Blood. Of the two ways to do that, this design takes 2 *(call)*.

## What the test showed

A throwaway bar (workspaces and a label) was built with Blood 0.0.23 and shown on a headless Sway:

- It opened as a real layer-shell bar, with a see-through background and sharp text.
- It used about 156 MB of memory with a software graphics driver. A real graphics card was not tested, and neither was Hyprland.
- **The UI library does not build as a normal dependency on Linux:** Blood blocks inline assembly in downloaded packages, and the library uses it. It builds when its source is part of the workspace. So the rice carries a pinned copy of `ui`, `ui.*` and `abi` (MIT, license included) until that is fixed upstream.
- It needs Clang 19+, wgpu-native v29 in `/usr/local`, and a Vulkan driver.
- The library has no input methods on Wayland, so text in the launcher is plain keyboard input.

## Shape

- Work continues on `claude/tender-cray-kn0ftz`. `main` stays untouched.
- `shell/` holds the Blood workspace: the shell, the calculator, and `vendor/` with the pinned library.
- One process draws the bar on every monitor and opens the panels. Each window still has its own graphics memory: a second monitor added about 38 MB in the test.
- Blood allows its windows on one thread only, and each window waits for its own input. The shell therefore visits its windows in turn, waiting at most 25 ms at each. With two monitors the test used about 0.25% of one CPU core while idle.
- `rice-shell launcher`, `rice-shell clipboard` and so on tell the running shell to open a panel, over a socket in `$XDG_RUNTIME_DIR`. Hyprland binds the keys to these.
- Workspaces and window titles come from Hyprland's event socket, not from polling.
- Hyprland starts the shell in a loop that restarts it after a crash, and stops after several crashes in a row.
- `rice/setup` downloads Blood 0.0.23 and wgpu-native v29, checks their checksums, builds the shell and installs it to `~/.local/bin`. If the build fails, setup stops before it changes the running desktop.

## Order

1. Bar with workspaces, title and clock, together with a trimmed Hyprland config and colors
2. Launcher with the calculator
3. Quick panel, clipboard, screenshots
4. Settings
5. Setup, mako, hyprlock, login screen, removal of the old parts, README

The desktop stays usable after each step. Old parts are only removed in step 5, once their replacements work.

## Testing

- Logic (calculator, Hyprland events, parsing of `nmcli` and the others) gets Blood tests with recorded output.
- Bar and panels are started on a headless Sway and checked by screenshot.
- Hyprland, a real graphics card, sound, Wi-Fi and Bluetooth need a check on the real computer after steps 1 and 3.
