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

Tests, from the repository root. The second one opens the bar on a hidden Sway and needs `sway`, `grim` and `shell/build --no-install`:

```bash
(cd shell && blood test bar)
```

```bash
python3 -B rice/tests/test_blood_bar.py
```

Known gap: Blood's UI library cannot draw emoji, and draws Chinese, Japanese and Korean as empty boxes. Emoji are left out of titles and network names.

`shell/vendor/` holds a pinned copy of Blood's UI library, see the README there.

## Pilot: calc

A port of `hypr/scripts/calc` to Blood. It is a pilot: the launcher still runs the Python script.

```bash
cd rice/blood/calc && blood build calc.main -o /tmp/calc
```

Run the calculator's tests against the build, from the repository root:

```bash
RICE_CALC=/tmp/calc python3 -B rice/tests/test_launcher.py Calc
```

Needs Clang 16+ to build, and `curl` at run time for currency rates.

Known differences from the Python script:

- Dividing a whole number above 2^53 (also by `%`) rounds it to a float first.
- `TZ` must name a zone file (or be `UTC0`); other POSIX rules are read as UTC.
