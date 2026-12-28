---
name: blood-extras
description: Extra guides and runnable examples for Blood projects, on top of the Blood skill. Use for reviewing Blood code, saving files safely, services, interfaces with testable state, C or Wasm interop, dependencies and compiler pins.
---

# Blood

Use [anomalyco/blood](https://github.com/anomalyco/blood). Follow the user's language preferences for new tools. Keep existing components in their language and honor project constraints.

## Choose the closest workflow

Open the relevant row only. The runnable packages are pinned to 0.0.23. Reuse the pattern under the target project's pin, namespace, entry and capability limits. Keep a library's host effects behind its caller.

| Task | Use |
|---|---|
| CLI, stdin, flags or batch automation | [Typed JSON filter](examples/summary/main.blood), [failure tests](examples/summary/main_tests.blood), [argument parsing](examples/cli/main.blood) |
| Resume a job or persist local settings | [Checkpoint example](examples/checkpoint/lib.blood) and [replacement, recovery and durability](references/files.md) |
| HTTP handlers, validation, retries or SQL | [Service adapters](references/services.md) and [catalog with a replaceable store](examples/catalog/lib.blood) |
| Desktop, terminal, mobile or web app state | [Host integration](references/interfaces.md) and [confirmation, focus and stale replies](examples/review_model/lib.blood) |
| Port a function, embed a DLL, target Wasm, or measure a hot path | [Porting and interop](references/interop.md) and [byte-oriented library](examples/records/lib.blood) |
| Review an existing change or diagnose refusals | [Review and diagnostic guide](references/review.md), [checker codes](references/errors.md), [traps](references/traps.md) |

## Start with the project

1. Locate the owning `package.blood` and any enclosing `workspace.blood`. Read the entry, members, batches, dependencies, capabilities and `package.lock` before editing. Preserve the workspace pin, or the package pin for a standalone project.
2. Check the compiler from the project directory. Initialize the compiler and linker according to the host's setup in each fresh shell. On Windows, use the following checks. On macOS or Linux, use `command -v blood` and `blood --version`.

   ```powershell
   Get-Command blood.exe -CommandType Application
   blood --version
   ```

3. Compare the banner with `toolchain:` and check for a `BLOOD_TOOLCHAIN` override. A successful banner alone can hide a pin mismatch. Confirm with a project command. Use the matching compiler with its own standard library. For mismatches, store errors, native linking or upgrades, see [Toolchains](references/toolchains.md).
4. **New project only** — `blood new app`, enter the new directory, then `blood toolchain use X.Y.Z` with the verified version, without a `v`. Check the manifest diff. `blood new` leaves the project unpinned here. Use `--lib` for a library. A new `--workspace` starts empty, so add each member to `members` and pin at the root.

**Pre-alpha.** Compatibility can change between patch releases. Keep Blood's unaudited cryptography and TLS out of production, including BLAKE3, JWT and HTTP over its TLS stack. Use audited providers for those boundaries. The ownership checker has [known gaps](https://github.com/anomalyco/blood/blob/v0.0.25/.github/SECURITY.md).

## Verify the change

- During edits, use `blood test --list -k TEXT` to inspect selection, then `blood test -k TEXT`. A focused pass can miss a broken `main` or an unrelated type error. Put regression tests next to the source in `foo_tests.blood` and check explicit batches include them.
- Finish code changes with **`blood test`, `blood check`, `blood lint`** in the intended scope. For a binary also run **`blood build`**. At a workspace root specify the entry, e.g. `blood build app.main -o app-smoke.exe` with an unused output path. When safe, exercise the built artifact. For a CLI verify stdout, stderr and status on valid and invalid input.
- Report the compiler, scope, executed vs cached tests, skips/refusals, lint findings and actual build/run results. Zero matches exits 2. Lint can return 0 with findings. Check each native exit code before continuing. See [Testing and debugging](references/testing.md) for reproducible failures and JSON reports.

For compiler or standard-library work, follow that checkout's `AGENTS.md`, `docs/compiler-workflow.md`, `docs/style.md` and `docs/invariants.md`.

## Blood idioms

| Prefer | Avoid |
|---|---|
| `pub` for exports, `priv` for internal items | relying on default visibility |
| `@derive(Copy)` / `linear struct` | `copy struct` |
| `let i: u64 = 0` then `i += 1` | `let mut` |
| `loop (i: u64 = 0) { ... continue(i + 1) }` | `recur(..)` |
| `provide { std.mem.Arena } { .. }` | `region { .. }` |
| `s.len()`, `v.len()`, `m.len()` | `s.len` |
| `v.get_view(i)` borrows, `get_cloned` owns, `get(i)?` propagates `NotFound` | indexing untrusted offsets |
| `dbg(expr)` during development or `std.Log` in dependencies | diagnostics on stdout |
| `std.sys.Stdio.write_out(s)?` with `needs { std.sys.Stdio }` | `std.os.print` (needs FFI) |
| `pub fn main() -> u8` for exit status | `std.os.exit(1)` (needs FFI) |
| `std.sys.Env.arg(0)` for the optional first operand | indexing `std.os.args()` without checking length |
| `.Some(x)`, `.None`, `.Ok(x)`, `.Err(e)` | `Option.Some { value: x }` |
| `f() catch { E { .. } => v }`, `f() ?? v` | `catch { _ => () }` |
| `f(mut x)`, `f(move x)` (dot `mut` is automatic) | `f(x)` for `mut`/`move` |
| `fn f(x: T) -> U needs { S } fails { E }` | `needs`/`fails` before `-> U` |
| `if x is .Some(v)`, `let .Some(v) = x else { return }` | 2-arm `match` -> `bool` |
| `std.u64.MAX`, `fail .BadInput` | `u64::MAX`, `fail MyError.BadInput` |
| `let xs: Vec<u8> = []` or infer types from context | literals with no type context |
| `x.to_u64()`, `"hi $name (${u.age + 1})"`, `s.push(t)` | `as`, `"$u.age"`, `+` on `str` |
| `for i in 0..n`, `1..=n`, `match` guards `x if ...` | typed binder / range patterns |
| `xs.filter { x => x.ok }`, `A -> B`, `ensures { r => r > 0 }` | `\|x\|`, `\|A\| -> B` |

Use a dotted `namespace` and qualified names. Prelude names such as `Vec`, `Option`, `Map` and `NotFound` resolve bare. Write zero-argument callbacks as `retry() { ... }`. Parenthesize a call with a trailing closure in a control-flow header. See [closures](references/language.md#closures).

## Find APIs before writing code

- Use the project's compiler first. `blood guide list` and `blood guide std` work offline. Inside the project, narrow with `blood map --sig 'std.json.deco*'`, then batch lookups with `blood show --docs std.json.decode std.sys.Stdio.read_all_bytes`. Use plain `show` for the body, `--callers` for impact and `--expanded` for derives.
- A glob can miss service operations. Try `blood show --docs std.sys.Env.arg std.sys.Fs.read_text` directly. Look up string methods under `std.text`. For example, `std.text.trim` trims ASCII whitespace. Check Unicode whitespace with `std.text.is_whitespace(std.text.Char(c))` inside `for c in text.chars()`.
- The [signature card](references/std.md) and the language references are **0.0.23** snapshots. Confirm signatures against the pin.
- Check `blood guide packages` before implementing a parser, database client, retry loop or cache. `cli`, `std.json` and `std.compress` ship with the standard library. `csv`, `config`, `bsqlite`, `schedule` and `cache` are separate packages. See [Dependencies and capabilities](references/packages.md) before adding one.

## Ownership

- A bare parameter borrows, `mut` permits exclusive access and `move` transfers ownership. Building `[item]` can consume a non-`Copy` item even when the callee borrows the resulting slice.
- Keep a view within its lender's lifetime. End the borrow before mutating or moving the owner. Use `.to_owned()` for an escaping view, `.to_vec()` for a slice, or `std.mem.take` / `replace` to transfer an owned field. Avoid cloning to silence an unexplained ownership error.
- Consume linear resources exactly once on every structured exit. `defer` runs on success and failure. `errdefer` runs only on failure. Traps skip cleanup. For `Shared<T>` and tasks, check `blood guide ownership` and `blood guide concurrency`.

## Naming

Prefer `csv.parse` over repeated namespace names. Match the project's `as_`, `to_`, `into_` and `from_` conventions. Check `blood guide naming` if `blood-lint.json` enables the lexicon.

## Pitfalls

- Use `std.SecureMap` for untrusted keys. `Map`, `Set` and `OrderedMap` have predictable hashes.
- Bound input before decoding. String indexes are byte offsets. Slice at UTF-8 boundaries or iterate with `.chars()`. Checked arithmetic can trap even in release builds.
- Use `//` or `///`, one statement per line and no trailing semicolons. A stored `fn(..)` cannot capture. In `for x in mut xs`, modify `x` without aliasing `xs`.

## Where to read next

| Task | Start here |
|---|---|
| Files, environment, clocks, stream capture | [Test layers](examples/memfs.blood), [file-based CLI](examples/top3.blood) |
| Borrowed bytes, cleanup, concurrent work | [Bytes](examples/bytes.blood), [defer](examples/defer.blood), [tasks](examples/concurrency.blood) |
| Language syntax and idioms | [Language](references/language.md), [examples](examples/idioms.blood) |
| Services, C interop, UI, performance | `blood guide effects`, `blood guide ffi`, `blood guide ui`, `blood guide perf` |
| Command syntax for this version | `blood --help-all`, `blood VERB -h` |
