# Interfaces with testable state

Start with the app's manifest, lockfile and host entry point. Use `blood guide ui` and
`blood show --docs` in that project to confirm its callback types and available controls.
Keep the app's compiler pin and capability grants. The links below describe specific versions.

## Try the headless example

[review_model](../examples/review_model/lib.blood) is a dependency-free Blood 0.0.23
library for archiving one item. From that package run `blood test`, `blood check` and
`blood lint` using the [toolchain setup](toolchains.md). It opens no window and performs no I/O.

1. Keep one `Model {}` per item. Translate a deliberate trigger activation into `.Ask`.
   Capture the ticket when the dialog opens. Send `.Cancel(ticket)` on dismissal and
   `.Confirm(ticket)` only on explicit confirmation. Start focus on Cancel.
2. Call `update(model, event)` once on the UI loop. Store the returned model **before**
   dispatching any `archive` request. A synchronous callback can otherwise race the update.
   Keep the operation out of `render`, which may run repeatedly.
3. Send `.Saved(ticket)` or `.Failed(ticket)` with the original request ticket.
   Never read the latest ticket to label a reply. Scope callbacks to the item and screen
   lifetime so reopening a model cannot admit old replies. Treat uncertain outcomes as
   pending until reconciled. A UI ticket alone cannot deduplicate server writes.
4. Use `render` for text and initial focus. Apply focus on phase entry after layout.
   Repaint without resetting keyboard navigation. Keep the trigger disabled while saving.

[Tests](../examples/review_model/lib_tests.blood) cover cancellation, retry and counter exhaustion.
The bounded test checks five phases × nine events at ticket 2, including four stale events
per phase. Its 45 cases exercise 110 assertions plus a case-count check. The other three
tests add 13, for 124 evaluated assertions. This covers single transitions at those bounds.
For longer races, replay a failing sequence and record the first divergent state.
See [Quorum's bounded verification approach](https://github.com/elianiva/quorum/blob/d4abdf04b3046daa9b5cf9c11341ba5985b31f14/.agents/skills/formal-verification/SKILL.md).

## Connect to the existing host

- [Desktop UI](https://github.com/anomalyco/blood/blob/v0.0.23/pkg/ui/README.md) — keep
  stable widget keys in `draw`, route messages through `on`, and issue effects there.
  Check routing with `ui.Window.headless` and `ui.FakeShell`. For projects already using
  [BloodHeroUI](https://github.com/Porabuild/BloodHeroUI/blob/9ba142db506c52d034abbe92f3d2b79d4418cfe3/skills/blood-heroui/SKILL.md), check `hero.scene.Harness` against the installed version.
  That guide targets 0.0.25.
- [Terminal](https://github.com/anomalyco/blood/blob/v0.0.23/pkg/tui/README.md) — use
  `tui.TestApp` to check rendered cells and focus after Escape and resize. Measure columns
  with `str_width()`. Render external strings through `text_untrusted`. Ensure pasted
  text cannot activate a command. See [Boxcrane's input tests](https://github.com/ZNZ-systems/boxcrane/blob/62b7ad56765d83c00eda0ae43e1996506436ec83/src/ui_tests.blood).
- **Mobile and web** — follow the existing host, such as `ui.ios.Surface` or
  `ui.web.Surface`. For [Blood Native](https://github.com/erkamyaman/blood-native/blob/d59710d488156f813edd339dabb127d3f6e6f8d7/template/AGENTS.md) projects, use
  `native.Test.open` to exercise taps, replies and resume paths. Edit app sources,
  keeping generated host files intact. Validate bridge messages before dispatch.

## Verify the real surface

Build the app and run its host. Exercise keyboard, pointer or touch, dismissal, double
activation, delayed failure and retry. Check actual focus, screen reader labels and
blocked input behind the dialog. Inspect a narrow viewport, enlarged text, light and
dark appearances or a resized terminal. For mobile, repeat across background and resume.
Report headless results separately from actual host interactions and screenshots.
