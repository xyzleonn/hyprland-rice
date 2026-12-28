# Review and diagnose Blood code

## Triage the first independent failure

Reproduce in the owning package or workspace. Capture the command, working directory, pin, compiler banner and exit status. For check failures, inspect `blood --json check`. Read `error` and `message` on a host refusal or the rendered strings in `diagnostics` on a compiler rejection. Reduce to a single failing input before widening the edit.

| Symptom | First check | Evidence of repair |
|---|---|---|
| No project, pin mismatch or cache refusal | Check manifest ownership, executable, overrides and cache location with [toolchains](toolchains.md). | Repeat a project command with the intended compiler. |
| `type_mismatch` or a cascade of `callee_facts` | Inspect the earliest failing callee's declaration, generic arguments and literal types. | Inspect the callers again after that callee checks. |
| `view_escapes` | Trace the owner and last use. Return a view only if the lender lives long enough. Otherwise copy at the boundary. | Test use after the original input scope ends for an owned result. |
| `unhandled_failure` | Follow `fails` and `?` back to the boundary. Decide where to handle each expected failure. | Assert the exact error and absence of unintended writes. |
| `service_wiring` | Trace each `needs` to its provider and the package's allowed capabilities. Check dependency grants separately. | Exercise both the permitted and denied cases below. |
| Native build or host-only failure | Inspect the first linker error, architecture, generated header and which DLL actually loaded. | Run the [real client](interop.md) with a boundary case on the failing target. |

## Review behavior and permissions

1. Compare the diff against the existing observable contract. Trace one success and one failure through callers. Look for new effects, unchecked size arithmetic, lost errors, stale replies, missing cleanup and retries of non-idempotent work. Prefer a type that excludes an invalid state when that fits the existing API.
2. For a changed permission, try a negative control in an isolated copy. For example, give the [summary package](../examples/summary/main.blood) `caps: []`, expect a `service_wiring` rejection naming `std.sys.Stdio`, then restore the grant and require a clean check. A different error fails the control. This tests one compiler rule. Review FFI and host privileges independently.
3. Report concrete findings in severity order with a file, line, triggering input, observed impact and smallest fix. Identify any untested host behavior. If there is no finding, report the coverage and remaining uncertainty.

The [Blood router](https://github.com/esshka/blood-skills/blob/main/skills/blood-router/SKILL.md), [idiom review](https://github.com/mholtzscher/skills/blob/main/blood-idioms/SKILL.md) and [capability gate](https://github.com/build-on-blood/blood-skills/blob/main/skills/blood-capability-gate/SKILL.md) informed these checks. Confirm diagnostics against the target compiler before changing source or granting access.
