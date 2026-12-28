# Testing and debugging

## Choose evidence for the change

| Change | Exercise |
|---|---|
| Logic or parser | Keep a pure function. Assert the result on a normal case, a boundary and malformed input. Check typed failures separately from traps. |
| File or CLI | Declare `needs` at the boundary. Use fresh `provide` blocks with `std.sys.MemFs`, `std.sys.Env.Test` and `std.sys.Stdio.Capture`. Assert output, errors and the return code. Use a real temporary directory when testing locks, permissions or OS paths. |
| Time or concurrency | Use `std.sys.Clock.Test` or `std.tasks.Tasks.Deterministic` for repeatable order and time. Exercise the native path when scheduling, cancellation or shutdown matters. |
| Generated code | Inspect `blood show --expanded TYPE`. Test the generated behavior, including an invalid input. |
| Performance | Reproduce under the same compiler, target, inputs and optimization flags. Compare `blood bench` or `blood profile ENTRY` before and after. A cached test duration cannot measure runtime. |

## Select and reproduce

1. Use `blood test --list -k TEXT` to find the fully qualified name. Listing executes nothing. For a single test pass `-k 'full name' --exact`. A source-file target can select only siblings and nearby callers. Inspect the selection before widening with `--all-reaching`.
2. For fresh evidence after a change outside the tracked source graph, set `$env:BLOOD_NO_VERDICT_CACHE = '1'` in a disposable PowerShell process. Check `executed` and `cached`. Preserve the cache itself. Use `blood test --last` to inspect a report or `--failed` to rerun failures.
3. A test taking `(seed: u64, mut tape: std.Tape)` runs on the VM. Use `--seeds 0:64` to sample 64 cases or `--seed 5` for one. Record the failing engine, exact name and printed rerun command. Quote the entire `bt1_` token, which can contain spaces. Replay the reduced example with the same engine. For a VM trace use `blood test --trace --seed 5 'full name'` or `blood test --trace --replay 'token'`.
4. Keep a focused regression test. Verify the fix against the original failing case, then broaden the run. Reproduce a native-only failure natively. A passing VM trace cannot settle a linker or code generation issue.

## Read the result

- Read the process exit code immediately. A test refusal or no matches (exit 2) differs from a failed assertion (exit 1). Inspect skipped, refused and omitted counts. A seeded test counts as one test even when it exercises many cases.
- `blood --json test` gives aggregate counts and individual `choices` with observations. In `blood --json check`, read the first actionable diagnostic string or the top-level `error` and `message`. An earlier failure can trigger a cascade of `callee_facts`.
- `blood --json lint` has a separate shape. Inspect `count`, `warnings`, `advice` and `findings` even on exit 0. Compare existing findings before editing unrelated code. `blood lint --fix --dry-run` previews changes. `lint --fix` and `test --update` can write source files.

## Try the bundled example

Copy [the summary package](../examples/summary/package.blood) with both sibling source files into a scratch directory. Start there with the matching compiler. The package accepts one JSON array up to 1 MiB. It writes a report even when a check failed, exits 2 for invalid input and exits 1 on I/O failure. Run each command separately and check its status.

```powershell
blood --version
blood test
blood test -k appending --seeds 0:64
blood check
blood lint
blood build -o summary.exe
'[{"ok":true},{"ok":false}]' | .\summary.exe
$LASTEXITCODE
'[{"ok":"x"}]' | .\summary.exe
$LASTEXITCODE
```

Expect six passing tests, zero lint findings and a first run printing `{"total":2,"failed":1}` with status 0. The second run should produce only a diagnostic on stderr and exit 2.

See the [testing guide](https://github.com/anomalyco/blood/blob/v0.0.23/docs/guide/testing.md) and `blood test -h` for the active version.
