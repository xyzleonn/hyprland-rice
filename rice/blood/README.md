# Blood

Parts of the desktop written in [Blood](https://github.com/anomalyco/blood) 0.0.23.

## The bar

The code is in `shell/`. Build and install it, from `~/.config`:

```bash
shell/build
```

This gets Blood into `~/.local/blood` and wgpu-native into `/usr/local` (asks for the `sudo` password) and puts the program at `~/.local/bin/rice-shell`. Super + Shift + R starts it. Build again after an update that changes `shell/`.

Back to the old bar: delete the program, then press Super + Shift + R.

```bash
rm ~/.local/bin/rice-shell
```

`hypr/scripts/blood-shell` runs the program and starts it again after a crash. To see its messages, stop it and start it in a terminal:

```bash
pkill -x rice-shell; ~/.local/bin/rice-shell
```

Tests, from the repository root. The last two open the bar and the launcher on a hidden Sway and need `sway`, `grim`, `wtype`, `fd` and `shell/build --no-install`:

```bash
(cd shell && blood test bar)
```

```bash
python3 -B rice/tests/test_blood_bar.py
```

```bash
python3 -B rice/tests/test_blood_launcher.py
```

Known gap: Blood's UI library cannot draw emoji, and draws Chinese, Japanese and Korean as empty boxes. Emoji are left out of titles and network names.

`shell/vendor/` holds a pinned copy of Blood's UI library, see the README there.

## The launcher

Super + Space opens it, Super + Shift + Space opens it for files only. If the new shell does not run, the old launcher opens instead.

It finds apps, open windows, files and folders in your home, and does sums, units, currencies, dates and times. Apps you started last are on top.

| Key | |
|---|---|
| Up, Down, Tab, Shift + Tab, Page Up, Page Down, wheel | choose |
| Enter | open the app or file, go to the window, copy the result |
| Ctrl + Enter | open the folder a file is in |
| Escape, click outside | close |

What the old one did and this one does not: settings, commands, notes, to-dos, timers, calendar, web search, quitting programs, and showing files changed lately before you type.

## Calculator

`shell/calc/` is `hypr/scripts/calc` in Blood, built into the shell. The old launcher still runs the Python script. It needs `curl` for currency rates.

```bash
rice-shell calc '3 usd in eur'
```

Run the calculator's tests against the build, from the repository root:

```bash
printf '#!/bin/sh\nexec "%s/shell/out/rice-shell" calc "$@"\n' "$PWD" > /tmp/calc-test && chmod +x /tmp/calc-test
```

```bash
RICE_CALC=/tmp/calc-test python3 -B rice/tests/test_launcher.py Calc
```

Known differences from the Python script:

- Dividing a whole number above 2^53 (also by `%`) rounds it to a float first.
- `TZ` must name a zone file (or be `UTC0`); other POSIX rules are read as UTC.
