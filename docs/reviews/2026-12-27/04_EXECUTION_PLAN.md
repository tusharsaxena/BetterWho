# Better Who review, 2026-12-27: execution plan

Gate for every commit: both test profiles at 0 failed, `luacheck` 0/0, and no authored Lua file over 1,500 lines.

## Milestones

**M1: history is safe.** Done when the new cases fail on today's code, pass with the fix on both profiles, and S-1 is signed off.

| Task | Role | Covers | Files |
|---|---|---|---|
| T1 | test-author | C-3, F-003 | `tests/wow_mock.lua`, `tests/test_settings.lua` |
| T2 | correctness-fixer | C-1, F-001 | `settings/PageRows.lua` |

**M2: saved searches.** Done when the new case passes and S-2 is signed off.

| Task | Role | Covers | Files |
|---|---|---|---|
| T3 | correctness-fixer | C-2, F-002 | `modules/Saved.lua`, `tests/test_saved.lua` |

**M3: ready to tag.** Done when the sighted complexity run lists nothing above CCN 15 and `tests/perf.lua` passes three times in a row on both profiles, once beside another suite.

| Task | Role | Covers | Files |
|---|---|---|---|
| T4 | refactorer | C-4, F-004 | `modules/SearchBuilder.lua`, `modules/Guilds.lua`, `modules/SimScenario.lua` |
| T5 | test-author | C-4, F-004 | `tests/test_testdata.lua`, `tests/test_tips.lua` |
| T6 | perf-engineer | C-6, F-005 | `tests/perf_bigdata.lua` |

**M4: tidy.** Done when each helper has one definition and the docs match the code.

| Task | Role | Covers | Files |
|---|---|---|---|
| T7 | refactorer | C-5, F-006, F-010 | a new `core/` file, `BetterWho.toc`, `docs/module-map.md`, `Card.lua`, `CardView.lua`, `Saved.lua`, `SearchBuilder.lua`, `SearchTab.lua`, `SearchStart.lua`, `GuildsTab.lua`, `HistoryTab.lua`, `HistoryView.lua`, `ModalList.lua`, one test file |
| T8 | doc-writer | C-7, F-007 to F-009 | `docs/ARCHITECTURE.md`, `modules/WhoHook.lua` |

**M5: upstream.** Done when the roster in WowAddonStandards has the row and the slash-root pass lists Better Who's commands. No commit is needed in this repo.

| Task | Role | Covers | Files |
|---|---|---|---|
| T9 | standards maintainer | U-1, F-011 | `WowAddonStandards/standards/ADDONS.md` |

## Order

- T1 before T2: the cases must be seen to fail first.
- T3 and T7 both change `modules/Saved.lua`; T4 and T7 both change `modules/SearchBuilder.lua`. T7 goes last.
- T1, T3, T5 and T7 can move the test count. `docs/test-cases.md` and the README badge are shared, so regenerate them one task at a time.
- Can run at the same time: T2 with T3; T4, T5 and T6 with each other; T8 and T9 with anything.

## Checkpoints

1. After M1: a human runs S-1 in the game. If S-1c fails, add the logout step to C-1 before going on.
2. After T4: compare `guilds*` in `tests/perf.lua` with the figures from before.
3. Before the tag: the full automated run, which also refreshes `RESULTS.md`.

## Commits

One per row, each with its tests and regenerated inventory. T1 and T2 go in together so that no commit is red.

| Tasks | Message |
|---|---|
| T1, T2 | `A shorter retention: each question keeps its own answer` |
| T3 | `Saved searches: a run is stamped after a visit to test mode` |
| T4, T5 | `Seven functions back under the complexity limit` |
| T6 | `The prune's step ceiling no longer follows the machine's load` |
| T7 | `One day start, one trim and one bar inset` |
| T8 | `Docs: what the typed /who does, and the frozen folders` |

M1 is worth releasing by itself. The tag still needs M3.
