<div align="center">

<img src="assets/banner.png" alt="hyprland-rice: a complete desktop for CachyOS with Hyprland and a custom shell" width="1000">

<br>

**A ready-to-use CachyOS desktop — Hyprland + custom Quickshell shell, auto-themed from your wallpaper.**

<p>
  <img src="https://img.shields.io/badge/CachyOS-0e1521?style=flat-square&logo=archlinux&logoColor=white" alt="CachyOS">
  <img src="https://img.shields.io/badge/Hyprland-0e1521?style=flat-square&logo=hyprland&logoColor=white" alt="Hyprland">
  <img src="https://img.shields.io/badge/Quickshell-0e1521?style=flat-square&logo=qt&logoColor=white" alt="Quickshell">
  <img src="https://img.shields.io/badge/Lua-0e1521?style=flat-square&logo=lua&logoColor=white" alt="Lua">
  <img src="https://img.shields.io/badge/Wayland-0e1521?style=flat-square&logo=wayland&logoColor=white" alt="Wayland">
  <img src="https://img.shields.io/badge/License-MIT-0e1521?style=flat-square" alt="MIT">
</p>

[**Install**](#install) · [**Gallery**](#gallery) · [**Features**](#features) · [**Shortcuts**](#shortcuts) · [**Layout**](#project-layout) · [**Notes**](#notes)

</div>

---

<p align="center">
  <img src="assets/desktop.jpg" width="1000" alt="Desktop at dusk with the bar and widgets for clock, weather, system usage, and to-dos">
</p>

Wallpaper colors automatically flow into the shell, terminal, Firefox, Discord, login screen, and lockscreen.

## Gallery

| Laternenlicht | Blumenwiese |
| :---: | :---: |
| <img src="assets/laternenlicht.jpg" alt="Laternenlicht theme: blue hall at night, large clock, lanterns as workspaces"> | <img src="assets/blumenwiese.jpg" alt="Blumenwiese theme: pixel landscape with a hotbar, hearts for free memory, and clock"> |

| Kawaii XP | Settings |
| :---: | :---: |
| <img src="assets/kawaii-xp.jpg" alt="Kawaii XP theme with taskbar and start menu"> | <img src="assets/settings.png" alt="Settings: theme, colors, accent color, and transparency"> |

<details>
<summary><strong>More screenshots</strong> — Launcher, Dashboard & Boot Screen</summary>
<br>

| Launcher | Dashboard | Boot Screen |
| :---: | :---: | :---: |
| <img src="assets/launcher.png" alt="Launcher showing results from settings, commands, and files"> | <img src="assets/dashboard.png" alt="Dashboard with quick toggles, media, system usage, and to-dos"> | <img src="assets/boot.gif" width="220" alt="Boot screen: a steaming bowl of rice"> |

</details>

## Features

| Area | What's included |
| --- | --- |
| **Shell & Bar** | 12 presets (pills, grouped, floating, edge-to-edge), auto-hide, corners, borders, plus optional dock (bottom/left/right) |
| **Launcher** | Apps, windows, files, notes, settings, commands, unit/currency conversion, timers, and emojis |
| **Settings** | Searchable UI for wallpaper, colors, monitors, bar, shortcuts, autostart, window rules, audio, Bluetooth, and night light |
| **Themes** | Dynamic wallpaper colors, plus Retro, Kawaii XP, Laternenlicht, and Blumenwiese ([custom themes](../rice/docs/themes.md) are one file) |
| **Panels & Tools** | Notifications, calendar, weather, audio EQ, media, clipboard, dashboard, screenshots + OCR, recording, clips, notes, to-dos, focus timer |
| **Workspaces** | 1–10 per monitor, overview, tabs, scratchpad terminal, work modes, and session restore |
| **System UI** | Matching login screen, lockscreen, password prompt, and optional boot screen |
| **Optional Extras** | Claude Code / Codex / Antigravity bar limits, ask Claude in launcher, GitHub heatmap, and `lsfg-vk` frame gen |

## Shortcuts

Press `Super` + `/` to view all shortcuts, or edit them under **Settings → Shortcuts**.

| Shortcut | Action |
| --- | --- |
| `Super` + `Space` | Launcher |
| `Super` + `Enter` / `B` / `E` | Terminal / browser / files |
| `Super` + `,` / `D` | Settings / dashboard |
| `Super` + `W` | Wallpaper picker (`+ Ctrl` for theme/profile) |
| `Super` + `1`–`0` | Switch workspace (`+ Shift` moves window) |
| `Super` + `Tab` / `Alt` + `Tab` | Workspace overview / switch windows |
| `Super` + `Arrows` | Move focus (`+ Shift` moves window) |
| `Super` + `Q` / `F` / `T` | Close / fullscreen / floating |
| `Super` + `S` / `V` / `P` | Scratchpad / clipboard / screenshot (`+ Shift` for options) |
| `Super` + `Esc` | Lock screen |

## Install

Built for a **fresh CachyOS install without a desktop** (other Arch-based distros are untested). Files live in `~/.config`, so back it up first — checkout overwrites matching files.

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

Reboot afterwards. [`rice/setup`](../rice/setup) is safe to re-run and handles system updates, [`rice/packages.txt`](../rice/packages.txt), `greetd`, keyboard layout, initial wallpaper, Firefox theming, and optional CLI usage-limit status lines.

After first login, press `Super` + `,` to arrange your monitors and set your weather city.

<details>
<summary><strong>Optional add-ons</strong> — Boot screen & Kawaii XP title bars</summary>
<br>

**Boot screen:**
```bash
sudo ~/.config/rice/system/install        # install
sudo ~/.config/rice/system/install undo   # revert
```

**Kawaii XP title bars** (builds a Hyprland plugin once):
```bash
~/.config/rice/hyprbars/build
```

</details>

## Updates & Local Changes

- **Settings → System** shows updates and supports rollback without overwriting modified files.
- Personal data (`rice/settings.json`, profiles, wallpapers, notes, calendars) stays untracked.
- **Save to GitHub** pushes config backups to your own fork.

## Project Layout

```text
hypr/         Hyprland (Lua), lockscreen, scripts
quickshell/   bar, launcher, panels, settings
matugen/      wallpaper color templates
rice/setup    setup script + package list
rice/themes/  single-file themes
rice/system/  boot & login screen installer
rice/tests/   test suite (run via rice/test)
```

## Notes

- **UI language:** English (search also understands German and typos).
- **External data:** Open-Meteo (weather), ECB (currency), lrclib.net (lyrics, opt-in). German public holidays are bundled and off by default; add an iCal link for other regions.
- **Frame generation:** requires *Lossless Scaling* from Steam.
- **NVIDIA invisible cursor:** change `no_hardware_cursors` from `2` to `1` in `hypr/hyprland.lua`.

## License

[MIT](../LICENSE) — third-party credits (fonts, running cat, hyprbars patch) are listed in [THIRD_PARTY.md](THIRD_PARTY.md).
