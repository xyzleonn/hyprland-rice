# Making a theme

A theme is one file, `rice/themes/ID.json`. It shows up under Settings > Appearance. Its settings lie on top of yours and
never change them, so switching the theme off brings back the old look exactly. A missing or broken file counts as no theme.

| Key | What it does |
|---|---|
| `name`, `hint` | Name and description in the settings |
| `settings` | `rounding`, `gaps`, `border`, `opacity`, `blur`, `font`, `accent`, `colorStyle`, `barBottom`, `dark`, `workspaceStyle`. Anything else is ignored |
| `gloss` | Shiny controls |
| `shadow` | 0 to 1, behind panels |
| `maxRound` | Most rounding of small parts such as knobs, in px |
| `xp` | Taskbar, start menu and title bars |
| `style` | `lantern` or `pixel`, for the shapes of Laternenlicht and Blumenwiese |
| `wallpaper`, `wallpaperTall` | Pictures in `rice/wallpapers/`, the second one for monitors in portrait |
| `colors` | `surface`, `raised`, `high`, `text`, `muted`, `outline`, `primary`, `ink`, `secondary`, `tertiary`, `error`, as `#rrggbb` |
| `terminal` | Colors by their names in `foot/colors.ini` |
| `textScale` | For fonts that run small |

Without `colors` everything follows the wallpaper. With them, matugen makes a full set from `primary` and the named ones replace
theirs, so GTK, Firefox and the rest match too. The tests check that text stays readable (contrast 4.5).

Themes are read in three places: `quickshell/Theme.qml`, `hypr/settings.lua` and `hypr/scripts/look`.
