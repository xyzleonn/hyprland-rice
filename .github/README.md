<div align="center">

<img src="assets/banner.png" alt="hyprland-rice: ein fertiger Desktop für CachyOS mit Hyprland und eigener Oberfläche" width="1000">

[**Einrichten ↓**](#einrichten) · [**Tasten ↓**](#tasten)

<p>
  <img src="https://img.shields.io/badge/CachyOS-0e1521?style=flat-square&logo=archlinux&logoColor=white" alt="CachyOS">
  <img src="https://img.shields.io/badge/Hyprland-0e1521?style=flat-square&logo=hyprland&logoColor=white" alt="Hyprland">
  <img src="https://img.shields.io/badge/Quickshell-0e1521?style=flat-square&logo=qt&logoColor=white" alt="Quickshell">
  <img src="https://img.shields.io/badge/Lua-0e1521?style=flat-square&logo=lua&logoColor=white" alt="Lua">
  <img src="https://img.shields.io/badge/Wayland-0e1521?style=flat-square&logo=wayland&logoColor=white" alt="Wayland">
  <img src="https://img.shields.io/badge/License-MIT-0e1521?style=flat-square" alt="MIT">
</p>

</div>

Ein fertiger Desktop für CachyOS, den du nach deinem Geschmack einstellst. Hyprland verwaltet die Fenster, Leiste, Launcher,
Menüs und Einstellungen sind selbst gebaut mit [Quickshell](https://quickshell.org). Die Farben kommen aus deinem Wallpaper,
vom Terminal über Firefox und Discord bis zum Lockscreen.

<p align="center">
  <img src="assets/desktop.jpg" width="1000" alt="Desktop in der Dämmerung mit Leiste und Widgets für Uhr, Wetter, Auslastung und To-dos">
</p>

<p align="center">
  <img src="assets/laternenlicht.jpg" width="49%" alt="Theme Laternenlicht: blaue Halle bei Nacht, große Uhr, Laternen als Workspaces">
  <img src="assets/blumenwiese.jpg" width="49%" alt="Theme Blumenwiese: Pixel-Landschaft mit Hotbar, Herzen für freien Speicher und Uhr">
</p>

<p align="center">
  <img src="assets/kawaii-xp.jpg" width="49%" alt="Theme Kawaii XP mit Taskleiste und Startmenü">
  <img src="assets/settings.png" width="49%" alt="Einstellungen: Theme, Farben, Akzentfarbe und Transparenz">
</p>

<p align="center">
  <img src="assets/launcher.png" width="49%" alt="Launcher mit Treffern aus Einstellungen, Befehlen und Dateien">
  <img src="assets/dashboard.png" width="24%" alt="Dashboard mit Schnellschaltern, Medien, Auslastung und To-dos">
</p>

## Was es kann

- **Launcher** für Apps, offene Fenster, Dateien, Notizen, Einstellungen und Befehle. Rechnet auch mit Einheiten und Währungen,
  stellt Timer und findet Emojis
- **Einstellungen** mit Suche, statt Configs von Hand zu ändern: Wallpaper, Farben, Monitore, Leiste, Tasten, Autostart,
  Fensterregeln, Ton, Bluetooth, Nachtlicht und mehr. Abschnitte lassen sich einklappen, und die Suche findet
  einzelne Einstellungen auch auf Deutsch und mit Tippfehlern, im Launcher genauso
- **Leiste nach Geschmack:** einzelne Pills, Gruppen, schwebend oder durchgängig von Rand zu Rand, dazu Hintergrund, Rundung,
  Rand, Länge und automatisches Ausblenden. Zwölf fertige Looks liegen unter Settings > Bar
- **Dock** auf Wunsch, unten, links oder rechts, mit wachsenden Icons und Rechtsklick-Menü. Du schaltest es unter Settings > Dock
  an und aus, und jedes Theme merkt sich seine Wahl, auch die Hotbar von Blumenwiese und die Taskleiste von Kawaii XP
- **Fenster:** Rahmen, Schatten, Animationen und Abdunkeln der übrigen Fenster unter Settings > Appearance
- **Themes:** die Farben deines Wallpapers oder Retro, Kawaii XP, Laternenlicht und Blumenwiese.
  [Eigene](../rice/docs/themes.md) sind eine Datei
- **Panels** für Benachrichtigungen, Kalender und Wetter, Ton mit Equalizer, Medien und Zwischenablage, dazu ein Dashboard
- **Workspaces:** 1 bis 10 je Monitor, mit Übersicht, Tabs, Aufklapp-Apps und einem Terminal, das über allem aufgeht
- **Werkzeuge:** Screenshots mit Vorschau und Texterkennung, Bildschirmaufnahme, Clips, Notizen, To-dos und Fokus-Timer
- **Arbeitsmodi und letzte Sitzung** bringen deine Apps zurück auf ihre Workspaces
- **Login-, Lockscreen und Passwortfenster** im selben Stil, auf Wunsch auch der Bootscreen
- **Auf Wunsch:** Limits von Claude Code, Codex und Antigravity in der Leiste, Claude im Launcher fragen, GitHub-Heatmap,
  Frame Generation mit lsfg-vk

## Tasten

`Super` + `/` zeigt alle, ändern kannst du sie unter Settings > Shortcuts.

| Taste | Aktion |
|---|---|
| `Super` + `Leertaste` | Launcher |
| `Super` + `Enter`, `B`, `E` | Terminal, Browser, Dateien |
| `Super` + `,` | Einstellungen |
| `Super` + `D` | Dashboard |
| `Super` + `W` | Wallpaper wählen, mit `Strg` Theme oder Profil |
| `Super` + `1` bis `0` | Workspace, mit `Shift` das Fenster dorthin |
| `Super` + `Tab` | Alle Workspaces mit ihren Fenstern |
| `Alt` + `Tab` | Fenster wechseln |
| `Super` + Pfeile | Fokus bewegen, mit `Shift` das Fenster |
| `Super` + `Q`, `F`, `T` | Schließen, Vollbild, schwebend |
| `Super` + `S` | Terminal, das über allem aufklappt |
| `Super` + `V` | Zwischenablage |
| `Super` + `P` | Bereich als Screenshot kopieren, mit `Shift` mehr Auswahl |
| `Super` + `Esc` | Sperren |

## Einrichten

Gedacht für ein **frisches CachyOS ohne Desktop**. Andere Arch-Systeme sind ungetestet, einige Pakete kommen aus den Quellen
von CachyOS.

Die Dateien liegen in `~/.config`, das Repo selbst daneben. **Der Checkout überschreibt gleichnamige Configs**, deshalb legt die
erste Zeile eine Kopie an.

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

Danach den PC neu starten. [`rice/setup`](../rice/setup) kannst du gefahrlos noch einmal starten. Es

- aktualisiert das System und installiert [`rice/packages.txt`](../rice/packages.txt), mit `yay` auch spicetify für Spotify
- richtet greetd als Login-Screen ein, falls noch keiner da ist
- übernimmt dein Tastaturlayout und nimmt ein Bild aus `~/Pictures/Wallpapers` oder eins vom System
- färbt Firefox und trägt bei Claude Code und Antigravity eine Statuszeile ein, falls sie installiert sind und keine haben.
  Daher kommen die Limits

Nach dem ersten Login öffnest du mit `Super` + `,` die Einstellungen, ordnest deine Monitore und wählst die Stadt fürs Wetter.

Der Bootscreen kommt extra dazu:

```bash
sudo ~/.config/rice/system/install        # einrichten
sudo ~/.config/rice/system/install undo   # zurück zum alten Stand
```

<img src="assets/boot.gif" width="260" alt="Bootscreen: eine dampfende Schüssel Reis">

Die Titelleisten von Kawaii XP kommen von einem Hyprland-Plugin, das du einmal von Hand baust:

```bash
~/.config/rice/hyprbars/build
```

## Updates und eigene Änderungen

Unter Settings > System siehst du, was neu ist. Das Update überschreibt keine Dateien, die du geändert hast, und lässt sich
rückgängig machen.

Deine Einstellungen stehen in `rice/settings.json` und bleiben aus Git draußen, genau wie Profile, Wallpaper, Notizen und
Kalender. „Save to GitHub“ sichert Änderungen an den Configs. Dafür brauchst du einen eigenen Fork und klonst den.

## Wie es gebaut ist

```text
hypr/         Hyprland in Lua, Lockscreen, Skripte
quickshell/   Leiste, Menüs, Einstellungen
matugen/      Vorlagen, die aus dem Wallpaper Farben machen
rice/setup    Einrichtung mit Paketliste
rice/themes/  Themes, eine Datei pro Theme
rice/system/  Boot- und Login-Screen mit Installer
rice/tests/   Tests, rice/test startet alle, auch vor jedem Commit
```

## Grenzen

- Die Oberfläche ist auf Englisch.
- Feiertage gibt es nur für Deutschland, und sie sind aus, bis du sie einschaltest. Für andere Länder nimmst du einen iCal-Link.
- Das Wetter kommt von Open-Meteo, Wechselkurse von der EZB. Songtexte von lrclib.net sind aus, bis du sie einschaltest.
- Frame Generation braucht Lossless Scaling aus Steam.
- Unsichtbarer Mauszeiger mit NVIDIA: in `hypr/hyprland.lua` bei `no_hardware_cursors` die 2 durch eine 1 ersetzen.

## Lizenz

[MIT](../LICENSE). Schriften, die laufende Katze und der Patch für hyprbars stammen von anderen, siehe
[THIRD_PARTY.md](THIRD_PARTY.md).
