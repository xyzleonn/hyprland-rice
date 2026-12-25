<div align="center">

<img src="assets/banner.png" alt="hyprland-rice: a complete desktop for CachyOS with Hyprland and a custom shell" width="1000">

[**Install ↓**](#install) · [**Shortcuts ↓**](#shortcuts)

<p>
  <img src="https://img.shields.io/badge/CachyOS-0e1521?style=flat-square&logo=archlinux&logoColor=white" alt="CachyOS">
  <img src="https://img.shields.io/badge/Hyprland-0e1521?style=flat-square&logo=hyprland&logoColor=white" alt="Hyprland">
  <img src="https://img.shields.io/badge/Quickshell-0e1521?style=flat-square&logo=qt&logoColor=white" alt="Quickshell">
  <img src="https://img.shields.io/badge/Lua-0e1521?style=flat-square&logo=lua&logoColor=white" alt="Lua">
  <img src="https://img.shields.io/badge/Wayland-0e1521?style=flat-square&logo=wayland&logoColor=white" alt="Wayland">
  <img src="https://img.shields.io/badge/License-MIT-0e1521?style=flat-square" alt="MIT">
</p>

</div>

A ready-to-use desktop for CachyOS that you can customize to your taste. Hyprland manages windows,
while the bar, launcher, menus, and settings are custom-built with
[Quickshell](https://quickshell.org). Colors are pulled from your wallpaper and applied everywhere,
from the terminal to Firefox, Discord, and the lockscreen.

<p align="center">
  <img src="assets/desktop.jpg" width="1000" alt="Desktop at dusk with the bar and widgets for clock, weather, system usage, and to-dos">
</p>

<p align="center">
  <img src="assets/laternenlicht.jpg" width="49%" alt="Laternenlicht theme: blue hall at night, large clock, lanterns as workspaces">
  <img src="assets/blumenwiese.jpg" width="49%" alt="Blumenwiese theme: pixel landscape with a hotbar, hearts for free memory, and clock">
</p>

<p align="center">
  <img src="assets/kawaii-xp.jpg" width="49%" alt="Kawaii XP theme with taskbar and start menu">
  <img src="assets/settings.png" width="49%" alt="Settings: theme, colors, accent color, and transparency">
</p>

<p align="center">
  <img src="assets/launcher.png" width="49%" alt="Launcher showing results from settings, commands, and files">
  <img src="assets/dashboard.png" width="24%" alt="Dashboard with quick toggles, media, system usage, and to-dos">
</p>

## Features

- **Launcher** for apps, open windows, files, notes, settings, and commands. Also converts units and
  currencies, sets timers, and finds emojis
- **Settings** with search, so you do not have to edit config files by hand: wallpaper, colors,
  monitors, bar, shortcuts, autostart, window rules, audio, Bluetooth, night light, and more.
  Sections are collapsible, and search finds individual settings even in German or with typos — in
  the launcher as well
- **Customizable bar:** individual pills, grouped, floating, or edge-to-edge, with options for
  background, corner radius, border, length, and auto-hide. Twelve presets are available under
  Settings > Bar
- **Optional dock** at the bottom, left, or right, with scaling icons and a right-click menu. Toggle
  it under Settings > Dock; each theme remembers its own preference, including the Blumenwiese
  hotbar and the Kawaii XP taskbar
- **Windows:** borders, shadows, animations, and dimming of inactive windows under
  Settings > Appearance
- **Themes:** colors derived from your wallpaper, or Retro, Kawaii XP, Laternenlicht, and
  Blumenwiese. [Custom themes](../rice/docs/themes.md) are a single file
- **Panels** for notifications, calendar and weather, audio with equalizer, media, and clipboard,
  plus a dashboard
- **Workspaces:** 1 to 10 per monitor, with overview, tabs, pop-up apps, and a scratchpad terminal
  that opens over everything
- **Tools:** screenshots with preview and OCR, screen recording, clips, notes, to-dos, and focus
  timer
- **Work modes and last session** restore your apps back to their workspaces
- **Login screen, lockscreen, and password prompt** in the same style, plus an optional boot screen
- **Optional extras:** Claude Code, Codex, and Antigravity limits in the bar, ask Claude in the
  launcher, GitHub heatmap, and frame generation with lsfg-vk

## Shortcuts

`Super` + `/` shows all shortcuts, and you can edit them under Settings > Shortcuts.

| Shortcut | Action |
|---|---|
| `Super` + `Space` | Launcher |
| `Super` + `Enter`, `B`, `E` | Terminal, browser, files |
| `Super` + `,` | Settings |
| `Super` + `D` | Dashboard |
| `Super` + `W` | Pick wallpaper (with `Ctrl`: theme or profile) |
| `Super` + `1` to `0` | Switch workspace (with `Shift`: move window there) |
| `Super` + `Tab` | All workspaces with their windows |
| `Alt` + `Tab` | Switch windows |
| `Super` + Arrows | Move focus (with `Shift`: move window) |
| `Super` + `Q`, `F`, `T` | Close, fullscreen, floating |
| `Super` + `S` | Scratchpad terminal |
| `Super` + `V` | Clipboard |
| `Super` + `P` | Copy area screenshot (with `Shift`: more options) |
| `Super` + `Esc` | Lock |

## Install

Built for a **fresh CachyOS install without a desktop**. Other Arch-based systems are untested, and
some packages come from CachyOS repositories.

The files live in `~/.config`, with the repo stored alongside it. **Checking out the repo overwrites
existing configs with the same names**, so the first line creates a backup.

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

Reboot afterwards. You can safely re-run [`rice/setup`](../rice/setup) at any time. It

- updates the system and installs [`rice/packages.txt`](../rice/packages.txt), and with `yay` also
  installs spicetify for Spotify
- sets up greetd as the login screen if none is configured yet
- carries over your keyboard layout and picks a wallpaper from `~/Pictures/Wallpapers` or a system
  default
- themes Firefox and adds a status line for Claude Code and Antigravity if they are installed and
  do not have one yet (that is where the usage limits come from)

After your first login, open Settings with `Super` + `,`, arrange your monitors, and pick your city
for the weather.

The boot screen is optional:

```bash
sudo ~/.config/rice/system/install        # install
sudo ~/.config/rice/system/install undo   # revert to previous state
```

<img src="assets/boot.gif" width="260" alt="Boot screen: a steaming bowl of rice">

The Kawaii XP title bars come from a Hyprland plugin that you build once manually:

```bash
~/.config/rice/hyprbars/build
```

## Updates and local changes

Under Settings > System you can see what is new. Updates do not overwrite files you have modified,
and can be rolled back.

Your settings are stored in `rice/settings.json` and stay out of Git, along with profiles,
wallpapers, notes, and calendars. “Save to GitHub” backs up changes to the configs; it requires your
own fork cloned locally.

## Project layout

```text
hypr/         Hyprland in Lua, lockscreen, scripts
quickshell/   bar, menus, settings
matugen/      templates that generate colors from your wallpaper
rice/setup    setup script with package list
rice/themes/  themes, one file per theme
rice/system/  boot and login screen with installer
rice/tests/   tests; rice/test runs all of them, also before each commit
```

## Limitations

- The UI is in English.
- Public holidays are only included for Germany and are disabled until you turn them on. For other
  countries, use an iCal link.
- Weather comes from Open-Meteo and exchange rates from the ECB. Lyrics from lrclib.net are disabled
  until you turn them on.
- Frame generation requires Lossless Scaling from Steam.
- Invisible mouse cursor on NVIDIA: in `hypr/hyprland.lua`, replace `2` with `1` for
  `no_hardware_cursors`.

## License

[MIT](../LICENSE). Fonts, the running cat, and the hyprbars patch come from third parties; see
[THIRD_PARTY.md](THIRD_PARTY.md).