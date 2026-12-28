# Dependencies and capabilities

## Choose a package

1. Inspect the project's dependencies and APIs first. In a workspace run `blood pkg why NAME` for the chain and `blood pkg info NAME` for source and capabilities. Use `blood guide packages` for the first-party catalog. The 0.0.23 and 0.0.25 CLIs have no `pkg search` command.
2. Check the package's README and manifest at the compiler tag for platform support, C libraries and maturity. A folder, a package name and a namespace can differ. For example, `pkg/core` is `blood_core`. Distinguish `bsqlite` for SQLite files from the `sql` interface and `sql.sqlite` driver.
3. Preview from the consuming member, e.g. `blood pkg add csv --dry-run`, `blood pkg add verify --test --dry-run` or `blood pkg add ../util --dry-run` for a workspace sibling. Dry runs can need network access. With `--offline`, a missing Git mirror means the dependency is unavailable locally.
4. Add only the dependency needed. Review the manifest and root `package.lock` diff. Use `blood pkg lock` after manual dependency edits, `blood pkg fetch` to retrieve a locked graph, and `blood pkg update NAME --dry-run` to preview an intentional update. Confirm the actual API with e.g. `blood map --sig 'csv.*'` inside the project.

`.Blood` follows the compiler release tag. Pin a Git dependency to a reviewed revision or release and preserve the resolved lock. A workspace `.Path` is relative to the consuming package. See the [package guide](https://github.com/anomalyco/blood/blob/v0.0.23/docs/guide/packages.md).

## Resolve missing capabilities narrowly

| Where access originates | What to inspect |
|---|---|
| Local function | The service in `needs`, the layer supplying it, and the entry's package `caps`. Let helpers declare requirements so tests can substitute layers. |
| Package in this workspace | Its own `caps` and the caller's `Dep.caps`. Omitting package `caps` can permit all host services. `caps: []` still permits callers to pass services. |
| Direct dependency | Its `Dep.caps`. Compare the compiler's requested access with the feature's actual needs. |
| Indirect dependency | A root `Grant` with the specific `via` chain starting at the direct dependency. Place grants in `workspace.blood` or the standalone `package.blood`. |
| Test helper or derive | `test_deps`, `test_caps` and the test batch. [0.0.25](https://github.com/anomalyco/blood/releases/tag/v0.0.25) fixes a test-derive capability bug. Check the pin before widening production access. |

Treat native dependencies as trusted code. `ffi`, `allow_ffi` and callback permissions require review because native code runs with the process's privileges. Read `blood guide ffi` and the [security model](https://github.com/anomalyco/blood/blob/v0.0.25/.github/SECURITY.md) before changing that boundary.
