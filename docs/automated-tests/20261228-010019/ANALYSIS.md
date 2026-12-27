# Analysis — 20261228-010019

- **Addon:** Ka0s Better Who 0.1.0, released as 2.2.0
- **Verdict:** green
- **Commit:** 5fe51c6 (chore/2026-12-28-release-2.2.0)
- **Previous run:** [`20261225-041403`](../20261225-041403/ANALYSIS.md)

## Headline

The gate of the first release, 2.2.0. All four suites pass on a clean tree, no function is above CCN 15 and lizard read every file, so
the release gate is met. The addon has more than doubled since the last recorded run, three days and 354 commits ago. The one budget
that was over then is within its limits now.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261225-041403 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 190 files | [`lint.txt`](lint.txt) | 100 → 190 files, still 0/0 |
| tests | pass | 1238 passed, 1 skipped, 0 failed, 1239 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 381 → 1239 cases |
| perf | pass | 3 scenarios, budgets 44/44 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 23 → 44 budget checks, 1 → 0 over |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 15 → 15, 0 warnings |

| Metric | Value |
|---|---|
| Total NLOC | 52216 |
| Functions | 6677 |
| Avg NLOC / function | 7.4 |
| Avg CCN | 2.8 |
| Max CCN | 15 |
| Avg tokens / function | 70.9 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 10 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

**tests.** The run is under the WoW Forever profile, the only client the addon ships on. The skip is the kit's diagnostics case for an
addon that opts out of logging, which this one does not.

**perf.** These are headless figures, not a capture in the game. The owner waived the in-game capture for this release on 2026-12-27.
The tightest checks are on bytes: `nameplate_burst_capital_new` uses 1503377 of 1504000 and `prune_160k_global_cap` 88376 of 88500. On
time, the nearest to a limit are the two history clean-ups, at 7.5 of 10 ms a step.

**complexity.** The averages have hardly moved while the function count went from 2578 to 6677. The highest CCN is still exactly 15.

## What moved

- **tests**: 858 more cases.
- **perf**: 21 more budget checks. `insights_compute_150k_open`, over its bytes ceiling in the last run, is at 639686 of 654900.
  `load_150k` went from 29.3 to 52.4 of 100 ms and from 4.5 to 6.4 MB, within its budget: loading a very large history
  costs more than it did.
- **complexity**: NLOC 19161 → 52216, and nine more files in the 1000–1500 band.

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/Compat.lua` | 1170 | **Accepted** (newly crossed) — the one place that calls the client, which the standard keeps in one file; the Retail port (#11) is when to split it by area |
| 1000–1500 (on notice) | `locales/enUS.lua` | 1340 | **Accepted** (newly crossed) — one table of the addon's words, one line each; it grows with the text and has no logic |
| 1000–1500 (on notice) | `modules/CardView.lua` | 1404 | **Accepted** (newly crossed) — the nearest to the cap. Move the gear block (about 220 lines) to its own file before anything is added to it |
| 1000–1500 (on notice) | `modules/GuildsTab.lua` | 1279 | **Accepted** (newly crossed) — one tab. The recruiting view is the piece to move out when it next grows |
| 1000–1500 (on notice) | `modules/HistoryView.lua` | 1019 | **Accepted** (newly crossed) — just over the line: the matcher, the gather and the sort share one stepped read |
| 1000–1500 (on notice) | `modules/SearchTab.lua` | 1352 | **Accepted** (newly crossed) — one tab. Its rows and paint are the piece to move out before it passes 1400 |
| 1000–1500 (on notice) | `modules/Store.lua` | 1278 | **Accepted** — the store's root, roster, walkers and prune share its private helpers (BW-PERF); split the walkers out to their own file before it passes 1400 (BW-GATE) |
| 1000–1500 (on notice) | `tests/test_card.lua` | 1318 | **Accepted** (newly crossed) — the cards' cases, in sections; split at the sections both cards share when it next grows |
| 1000–1500 (on notice) | `tests/test_partyrun.lua` | 1006 | **Accepted** (newly crossed) — just over the line; one module's cases |
| 1000–1500 (on notice) | `tests/test_unittip.lua` | 1026 | **Accepted** (newly crossed) — just over the line; one module's cases |

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2026-12-28, by `/dev-copilot:bump-version` (refreshed by `/dev-copilot:wow-test-sim-mode-data`, bundles
  `docs/test-sim/2026-12-28/` and `docs/test-sim/2026-12-28-2/`)
- **Files reviewed:** `modules/TestData.lua`, `modules/SampleTalents.lua`, `core/SimSetup.lua`, `modules/Sim.lua`,
  `modules/SimScenario.lua`, `tests/test_testdata.lua`, `tests/test_sim.lua`
- **Commits since the previous release touching them:** 93 (no earlier release, so every commit)
- **Note:** fa35982 added an invite, a duel, a whisper sent and a change of guild to the simulator. The second look, after the tooltip
  change of 3876043, found nothing to fix. TS-4 (P3), another character who takes a known name, is left for later.

## Actions

1. `modules/CardView.lua` at 1404 lines: move the gear block to its own file before adding to it. New here.
2. `modules/UnitTip.lua`: take the in-game perf capture the owner put off, and record it with `/dev-copilot:wow-perf-analysis`. Tracked in
   the pre-release record, `docs/pre-release-checklist/2026-12-28/02_OWED.md`.
