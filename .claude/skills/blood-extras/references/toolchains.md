# Compilers, stores and upgrades

## Select the compiler

Start with the project instructions and its manifest. A workspace pin applies to its members. In a standalone package, `toolchain: "0.0.23"` selects the compiler and `version: "0.1.0"` describes the package itself. Inspect both the pin and the actual binary before attributing a failure to source changes.

On Windows use a fresh PowerShell process for a comparison. Configure the compiler and linker for that process and its children using the trusted setup instructions for your installation.

```powershell
Get-Command blood.exe, lld-link.exe -CommandType Application
if ($env:BLOOD_CC) { & $env:BLOOD_CC --version } else { clang.exe --version }
blood --version
```

- An empty `blood toolchain list` is possible with a working Windows installation. In the project, run a normal `blood check` or the intended test and read any pin refusal. For example, the Windows 0.0.25 binary can print its banner in a 0.0.23 project and then refuse the pin.
- Inspect `BLOOD_TOOLCHAIN` and `BLOOD_STD_STORE` if versions disagree. The former can override the manifest (`local` bypasses it). The latter can pair the wrong standard library with an otherwise correct compiler. Prefer the matching binary by absolute path, with its own packaged store. Preserve the user's global environment.
- Windows 0.0.23 and 0.0.25 lack automatic toolchain downloads and managed `install` and `default`. The [Windows guide](https://github.com/anomalyco/blood/blob/v0.0.23/docs/windows-bootstrap.md) covers native x64, Clang 16+, lld-link, MSVC C++ Build Tools and the Windows SDK. Check the selected Clang via `BLOOD_CC` even if `clang.exe` is absent from PATH.
- For a failed native link, check the output path, a running copy, the first linker diagnostic and the target SDK. Choose a fresh output filename if the program is in use. Keep source, manifests, headers and existing binaries out of the output path. Test with the same target and optimization mode that failed.

## Distinguish dependency locks from the workspace store

Normal commands pick up disk edits. Starting at 0.0.23 the default workspace store lives under the user cache, usually `%LOCALAPPDATA%\blood\cache` on Windows or `~/.cache/blood` on POSIX. Inspect `--db`, `BLOOD_DB`, `--slot` and `BLOOD_CACHE_DIR` if results disagree across shells. A custom cache directory must be absolute and outside the entire checkout, including an enclosing Git root. Deleting a project's `.blood` directory will not reset this cache.

| Tested Windows version | Fresh project or changed source |
|---|---|
| [0.0.23](https://github.com/anomalyco/blood/blob/v0.0.23/docs/compiler-workflow.md) | `blood --frozen check` needs an accepted store head and refuses edits. |
| [0.0.25](https://github.com/anomalyco/blood/blob/v0.0.25/docs/compiler-workflow.md) | `--frozen` enforces offline, locked dependency resolution but permits store updates. Use `--read-only-store` to require the accepted head. |

Use `blood check -h` for other pins. If a read-only check fails, confirm the workspace and store first. Initialize or refresh with ordinary `blood check` only where writes are intended. Preserve read-only or offline requirements in CI. For a compiler checkout, `blood load --stage-only .` stages sources while `blood load .` also checks the workspace.

## Install or upgrade when requested

Use the [official releases](https://github.com/anomalyco/blood/releases) for the target OS, CPU and pin. Verify the archive against its release digest or `SHA256SUMS.txt` before extraction. Keep the entire distribution together. For a side-by-side test, use a separate folder and the extracted executable explicitly. The Windows archive puts it under `bin`.

For manual macOS or Linux installation the [upstream archive procedure](https://github.com/anomalyco/blood/blob/v0.0.23/skills/blood/SKILL.md#install) includes host selection, digest verification and staging. Set the version to the intended pin and check that the release contains that archive.

- For Windows installation, review the matching tag's `tools/install/install.ps1` and pass `-Version X.Y.Z`. For macOS or Linux, check archive availability and review `tools/install/install.sh` from the chosen release. See the [platform table](https://github.com/anomalyco/blood/blob/v0.0.25/README.md#get-started). On managed POSIX installations `blood update` changes the default. With 0.0.25, `blood update --check` returns 1 for an available update and 2 for an error.
- Read the target's [upgrade guide](https://github.com/anomalyco/blood/blob/v0.0.25/docs/guide/upgrading.md), `UPGRADE.md` and `api-diff.txt`. Windows packages put migrations under `share\blood\migrations`. Compare the bundled skill under `share\blood\skill` with this customized copy. Keep the snapshot label, indexes and generated reference material aligned when refreshing.
- **0.0.23 to 0.0.25** crosses [0.0.24's breaking changes](https://github.com/anomalyco/blood/releases/tag/v0.0.24). Follow the [0.0.25 migration sequence](https://github.com/anomalyco/blood/releases/tag/v0.0.25) on a clean working copy. Use the target compiler, update first-party dependencies, then preview `blood rewrite --to 0.0.24 --from 0.0.23` on Linux or macOS. Windows refuses even the preview on 0.0.25. Use a supported environment or port the applicable rules manually. Review exhaustive matches such as `std.sys.IoKind` gaining `.NotPermitted`.
- Review the diff before applying a rewrite. A migration can change the pin. Confirm the intended final pin and lockfile, remove any temporary process overrides, then run the project's checks and binary smoke test again.
