# Ein eigenes Theme

Ein Theme ist eine Datei, `rice/themes/ID.json`, und steht danach unter Settings > Appearance. Seine Werte liegen über deinen
Einstellungen und ändern sie nie. Schaltest du es aus, ist der alte Look genau wieder da. Eine fehlende oder kaputte Datei
zählt als kein Theme.

| Schlüssel | Wirkung |
|---|---|
| `name`, `hint` | Name und Beschreibung in den Einstellungen |
| `settings` | `rounding`, `gaps`, `border`, `opacity`, `blur`, `font`, `accent`, `colorStyle`, `barBottom`, `dark`, `workspaceStyle`. Alles andere wird ignoriert |
| `gloss` | glänzende Bedienelemente |
| `shadow` | 0 bis 1, hinter Panels |
| `maxRound` | größte Rundung kleiner Teile wie Regler, in px |
| `xp` | Taskleiste, Startmenü und Titelleisten |
| `style` | `lantern` oder `pixel`, für die Formen von Laternenlicht und Blumenwiese |
| `wallpaper`, `wallpaperTall` | Bilder in `rice/wallpapers/`, das zweite für Monitore im Hochformat |
| `colors` | `surface`, `raised`, `high`, `text`, `muted`, `outline`, `primary`, `ink`, `secondary`, `tertiary`, `error`, als `#rrggbb` |
| `terminal` | Farben mit ihren Namen aus `foot/colors.ini` |
| `textScale` | für Schriften, die klein ausfallen |

Ohne `colors` folgt alles dem Wallpaper. Mit `colors` macht matugen aus `primary` einen vollen Satz, und die genannten Farben
ersetzen seine. So passen auch GTK und Firefox. Die Tests prüfen, dass Text lesbar bleibt (Kontrast 4,5).

Gelesen werden Themes in `quickshell/Theme.qml`, `hypr/settings.lua` und `hypr/scripts/look`.
