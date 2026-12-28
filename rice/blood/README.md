# Blood pilot: calc

A port of `hypr/scripts/calc` to [Blood](https://github.com/anomalyco/blood) 0.0.23. It is a pilot: the launcher still runs the Python script.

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
