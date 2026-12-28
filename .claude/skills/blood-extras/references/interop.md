# Porting, native libraries and WebAssembly

## Preserve behavior first

For an explicit port, identify the smallest interface the old host can continue to call. Capture representative inputs and expected results from the original implementation before editing it. Include empty input, limits, ties, ordering, encodings, error status and observable side effects. Record any intentional differences. Keep the old path available until the replacement passes the same checks.

| Boundary | Use it when | Check |
|---|---|---|
| CLI or sidecar | The host already launches a process or needs isolation | Use argument arrays, define framing, bound input and output, separate logs from data and propagate cancellation. Test process startup, timeout and a nonzero exit. |
| C ABI | Native code needs in-process calls | Match architecture, generated types, ownership, buffer lengths, calling convention and trap handling. |
| Wasm | A JS host needs a portable pure function | Check imports, memory growth, encodings and integer widths. Keep permissions in the host. |

The [records package](../examples/records/package.blood) has a [pure counter and narrow export](../examples/records/lib.blood). Empty input gives zero. CRLF is one separator. Lone CR and LF each count. A final nonempty tail counts even without a separator. All other bytes, including NUL, are data. Its [Blood tests](../examples/records/lib_tests.blood) fix that contract.

## Build and call both targets

Work in a disposable copy of the package. On Windows start in an x64 Visual Studio Developer PowerShell with the Blood toolchain configured for the C client. Use fresh output names when repeating the builds.

```powershell
blood test
blood check
blood lint
blood build records --emit cdylib --emit-header records.h -o records.dll
cl.exe /nologo /W4 /WX /std:c11 /Fe:client.exe client.c records.lib
.\client.exe
wasm-ld.exe --version
blood build records --emit cdylib --target wasm32-unknown-unknown -o records.wasm
node.exe compare.mjs records.wasm
```

- **Native.** Keep the generated header and import library together with their DLL. The [C client](../examples/records/client.c) reads the trap code immediately on the calling thread, including on a valid zero result. A slice crosses as pointer plus `size_t`. Keep the caller's buffer live for the call. A successful Blood build can coexist with missing C headers in a plain shell. Use the developer shell's SDK paths for the C host.
- **Wasm.** Select WebAssembly with `--target`. This freestanding example expects zero imports. A WASI program has a different host contract. The [Node client](../examples/records/compare.mjs) checks imports, invokes optional constructors once, passes lengths in bytes and compares the returned `u64` as `BigInt`. It creates a fresh view after allocation and frees in `finally`. Never retain a view across memory growth.
- **Parity.** The JS reference splits input independently of the Blood loop. The suite covers all 1,365 sequences of length 0–5 over four bytes and four extra cases for Unicode, binary data, a large allocation and a subsequent call. Keep the smallest divergent input as a regression. These cases cover a bounded domain.

## Measure a hot path

Use [bench.blood](../examples/records/bench.blood) to isolate counting from allocation of the input and host startup. Run `blood bench -k bench_records --samples 5 --warmup-ms 50 --min-ms 50` as a smoke check. For a performance claim, increase the sampling window and interleave equivalent workloads with the prior implementation. Record compiler, flags, CPU, workload, median and spread. Measure the real host separately if marshaling, file access or process launch dominates. Keep correctness checks enabled and compare output before reporting a speedup.

For reproducibility work, build into separate clean directories with the same pinned toolchain, dependency lock, target and flags. Record actual artifact hashes with `Get-FileHash -Algorithm SHA256`. If the bytes differ, investigate paths, timestamps, link settings and input versions before claiming reproducibility.

## Evidence

The [0.0.23 FFI guide](https://github.com/anomalyco/blood/blob/v0.0.23/docs/guide/ffi.md) and [target matrix](https://github.com/anomalyco/blood/blob/v0.0.23/docs/targets.md) take precedence over community examples. Compare [Bloodbath target recipes](https://github.com/lassejlv/skills/blob/2447047ce1c673007c6e4b20fdc06cc06bca858b/skills/bloodbath/references/targets.md), [Blood Port](https://github.com/0xCydral/blood-anything/blob/1d273e1a86c9efce6262492b0d7cbd6e50791410/skills/blood-port/SKILL.md) and [Build on Blood's benchmark protocol](https://github.com/build-on-blood/blood-skills/blob/c6d7f0b026e995a45558c4089632788e79f1a39b/skills/blood-bench-repro/SKILL.md). Their toolchains differ. The bundled example needs no third-party porting framework.
