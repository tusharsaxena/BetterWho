# Execution plan: Ka0s Better Who, 2026-12-27

Ordered steps for a separate engagement. Every step ends on the green gate: both suite profiles at 0 failed and luacheck at 0/0.

## Owner decisions first

- [ ] BW-001: may an open tab's read pause in combat (the library's default), or should it go on?
- [ ] BW-012: confirm the roster row's values.

## Sprint 1: the disabled state and combat

- [ ] BW-006: extend steps 4 to 7 of `tests/test_disabled.lua`, and see steps 4 and 6 fail.
- [ ] BW-003: move the re-read and layout timers to AceTimer, and reset their flags at the stand-down.
- [ ] BW-004: add `Compat.RemoveChatFilter`, remove at the stand-down, add back at the stand-up; correct the comment and `docs/taint.md`.
- [ ] BW-005: hold the prune in combat, with a test.
- [ ] BW-017: return the locale key in the slash stub.

## Sprint 2: the library's stepper

- [ ] BW-001: move the Store and Guilds drivers, then the History, Insights and Guilds tabs, one commit each.
- [ ] BW-002: replace the three waiting notes with the library's loading state.
- [ ] Re-measure the ceilings in `tests/perf_bigdata.lua` and update `docs/performance.md`.

## Sprint 3: coverage

- [ ] BW-009: declare every window as a skin-switch surface, and fix what fails.
- [ ] BW-007: add the missing budget scenarios.
- [ ] BW-015: add the glyph guard case.
- [ ] BW-010: name the level in `TalentWindow`, rename the two layer keys, complete the comment.

## Sprint 4: docs and record

- [ ] BW-013, BW-014: the docs pass over `ARCHITECTURE.md`, `settings-panel.md` and `DEPENDENCIES.md`.
- [ ] BW-011: declare the history as large data and add the diagnostics line.
- [ ] BW-012: add the roster row in WowAddonStandards.
- [ ] BW-016: nothing now; the next plan ships with its `-design.md`.

## Before the first release

- [ ] BW-008: bring the seven functions to CCN 15 or less, clear the two blind files, split the walkers out of `modules/Store.lua`.
- [ ] BW-008: record a full four-suite run.
- [ ] Owner: run the smoke tests that have no result yet, on both clients.
