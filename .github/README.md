# hyprland-rice

A complete desktop for CachyOS: Hyprland for the windows, and bar, launcher, panels and settings built with
[Quickshell](https://quickshell.org). The colors come from your wallpaper, from the terminal to Firefox, Discord and the lock screen.
Nearly everything can be changed in a settings window.

<p align="center">
  <img src="assets/desktop.jpg" width="1000" alt="Desktop at dusk with a slim bar and widgets for clock, weather, system and to-dos">
</p>
<p align="center">
  <img src="assets/laternenlicht.jpg" width="49%" alt="Theme Laternenlicht: a blue hall at night, a big clock, lanterns as workspaces">
  <img src="assets/blumenwiese.jpg" width="49%" alt="Theme Blumenwiese: pixel landscape with a hotbar, hearts for free memory and a clock">
</p>
<p align="center">
  <img src="assets/kawaii-xp.jpg" width="49%" alt="Theme Kawaii XP with taskbar and start menu">
  <img src="assets/settings.png" width="49%" alt="Settings window, page Appearance">
</p>
<p align="center">
  <img src="assets/launcher.png" width="49%" alt="Launcher with results from settings, commands and files">
  <img src="assets/dashboard.png" width="24%" alt="Dashboard with quick switches, media, system load and to-dos">
</p>

## What you get

- **Launcher** for apps, open windows, files, notes, settings and commands. It also calculates, converts units and currencies, sets timers and finds emoji
- **Settings** with search: wallpaper, colors, displays, bar, shortcuts, autostart, window rules, sound, Bluetooth, night light and more
- **Themes**: your wallpaper's colors, or Retro, Kawaii XP, Laternenlicht and Blumenwiese. [Make your own](../rice/docs/themes.md)
- **Panels** for notifications, calendar and weather, sound with a 10 band equalizer, media, clipboard and a dashboard
- **Workspaces** 1 to 10 on each monitor, with an overview, tabs, drop-down apps and a scratchpad terminal
- **Tools**: screenshots with preview and text recognition, screen recording, replay clips, notes, to-dos, focus timer
- **Work modes** and session restore, which put your apps back on their workspaces
- **Lock screen, login screen and password prompt** in the same style, and an optional boot screen
- **Optional**: usage limits of Claude Code, Codex and Antigravity in the bar, asking Claude from the launcher, a GitHub heatmap, frame generation with lsfg-vk

## Install

Made for a **fresh CachyOS without a desktop**. Other Arch systems are untested, some packages come from the CachyOS repositories.

The files live in `~/.config`, tracked by a Git repository outside of it. **The checkout replaces configs of the same name**, so the
first line makes a copy.

```bash
[ ! -d ~/.config ] || cp -a ~/.config ~/.config.before-rice

sudo pacman -S --needed git
git clone --bare https://github.com/xyzleonn/hyprland-rice.git ~/.local/share/rice.git

mkdir -p ~/.local/bin ~/.config
cat > ~/.local/bin/rice-git <<'EOF'
#!/bin/sh
exec git --git-dir="$HOME/.local/share/rice.git" --work-tree="$HOME/.config" "$@"
EOF
chmod +x ~/.local/bin/rice-git

~/.local/bin/rice-git config status.showUntrackedFiles no
~/.local/bin/rice-git checkout -f main
~/.config/rice/setup
```

Then restart. [`rice/setup`](../rice/setup) is safe to run again. It

- updates the system and installs [`rice/packages.txt`](../rice/packages.txt), plus spicetify if you have `yay`,
- sets up greetd as login screen, unless another one is already there,
- takes over your keyboard layout and picks a wallpaper from `~/Pictures/Wallpapers`, or one that comes with the system,
- colors Firefox, and adds a status line to Claude Code and Antigravity if they are installed and have none. The usage limits come from there.

After the first login, open the settings with `Super` + `,` to arrange your monitors and to set the city for the weather.

**Boot screen**, if you like it. `undo` takes it back:

```bash
sudo ~/.config/rice/system/install
```

<img src="assets/boot.gif" width="260" alt="Boot screen: a steaming bowl of rice">

**Title bars** for Kawaii XP come from a Hyprland plugin that is built once by hand:

```bash
~/.config/rice/hyprbars/build
```

## Keys

`Super` + `/` shows all of them, and Settings > Shortcuts changes them.

| Keys | |
|---|---|
| `Super` + `Space` | Launcher |
| `Super` + `Enter` / `B` / `E` | Terminal, browser, files |
| `Super` + `,` | Settings |
| `Super` + `D` | Dashboard |
| `Super` + `W` | Pick a wallpaper, with `Ctrl` a theme or profile |
| `Super` + `1` to `0` | Workspace, with `Shift` send the window there |
| `Super` + `Tab` | All workspaces |
| `Alt` + `Tab` | Switch windows |
| `Super` + arrows | Move the focus, with `Shift` the window |
| `Super` + `Q` / `F` / `T` | Close, fullscreen, float |
| `Super` + `S` | Drop-down terminal |
| `Super` + `V` | Clipboard history |
| `Super` + `P` | Copy a part of the screen, with `Shift` more choices |
| `Super` + `Esc` | Lock |

## Updates and your own changes

Settings > System looks for new versions, shows what is new and never overwrites files you changed. It can also go back.

What you set in the settings window is in `rice/settings.json` and stays out of Git, as do profiles, wallpapers, notes and calendars.
"Save to GitHub" pushes changes to the config files. For that, fork this repository and clone your fork instead.

## Good to know

- NVIDIA and an invisible cursor: change `no_hardware_cursors` from 2 to 1 in `hypr/hyprland.lua`.
- Weather comes from Open-Meteo, exchange rates from the ECB. Lyrics from lrclib.net are off until you switch them on.
- Public holidays are built in for Germany only and off by default. For other countries add an iCal link.
- Clips need `gpu-screen-recorder`, frame generation needs Lossless Scaling from Steam.
- The interface is in English.

## Where things are

```text
hypr/         Hyprland in Lua, lock screen, scripts
quickshell/   bar, panels, settings
matugen/      templates that turn the wallpaper into colors
rice/         setup, themes, fonts, login and boot screen, tests
```

`~/.config/rice/test` runs the tests, also before every commit.

## License

[MIT](../LICENSE). Fonts, the running cat and a patch for hyprbars come from others, see [THIRD_PARTY.md](THIRD_PARTY.md).
