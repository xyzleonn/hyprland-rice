# Pinned copy of Blood's UI library

From Blood 0.0.23, https://github.com/anomalyco/blood, MIT license (`LICENSE`, `THIRD-PARTY-NOTICES.md`, `UNICODE-LICENSE.txt`).

**Why it is here:** Blood compiles C code of downloaded packages without inline assembly, and this library uses it on Linux.
As a part of the workspace it builds. Once a Blood release fixes that, delete this folder and depend on `ui` directly.

**What was changed:** tests, and the parts for macOS, Windows and iOS, are left out. In the `package.blood` files the paths start with `vendor/`.

| Package | BLAKE3 of the original |
|---|---|
| `ui.doc` | `187b736f6b32b12071c0f5373afdd78f5b774c75e3a2ff429779bffe9fe9ab9a` |
| `ui` | `2d8c5fc9a8c72a319e504cd822a4dd6c45770d2f3694f727d7c91d4114fbfb63` |
| `ui.render_plan` | `3e1f4cd4ddf16c6c14880968f32f58c99181f683270e21d395464a37cce6a38e` |
| `ui.authority` | `613d3f8d55b589eae9b87fd98fce8b25b562a39602a05a841ed8c19d49ddc0eb` |
| `ui.handoff` | `c3098304e9dc99dd2c52e1e2fc5e83862a224d84109d8b65fb6fee332f3f81b6` |
| `ui.tokens` | `d275be61948974cf0b468b96c8951d0096cb70eac0be945800abdc2e294dfe42` |
| `abi` | `f9a57b009d47427fc1678da5dcbe7cc8b981ed3a5f03338f38d9924e60764cc8` |
