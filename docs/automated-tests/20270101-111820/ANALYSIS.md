# Analysis — 20270101-111820

- **Addon:** Ka0s Better Who 2.2.0, to be released as 2.3.0
- **Verdict:** green
- **Commit:** 39b9dc2 (feat/2026-12-30-pre-release)
- **Previous run:** [`20261228-010019`](../20261228-010019/ANALYSIS.md)

## Headline

The release gate for 2.3.0 is met: all four suites pass on a clean tree, no function is above CCN 15, and lizard read every file.
The suite has 154 more cases than at 2.2.0 and no time budget is close to its limit. Two files, `modules/Store.lua` and
`modules/CardView.lua`, have grown past the point where the last run said to split them. They are under the 1500-line cap, so they do
not hold the release.

## Suites

The release gate (automated-tests-§3), read from [`manifest.json`](manifest.json):

| Gate | Result | Detail |
|---|---|---|
| Lint | PASS | 0 warnings / 0 errors in 203 files |
| Tests | PASS | 0 failed of 1393 |
| Perf | PASS | 3 scenarios, budgets 45/45 |
| Complexity | PASS | ran; lizard 1.24.0 |
| CCN <= 15 | PASS | 0 functions over 15, max CCN 15 |
| Sighted | PASS | blindFiles 0, crashedFiles 0 |

| Suite | Status | Result | Artifact | Moved since 20261228-010019 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 203 files | [`lint.txt`](lint.txt) | 190 → 203 files, still 0/0 |
| tests | pass | 1392 passed, 1 skipped, 0 failed, 1393 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 1239 → 1393 cases |
| perf | pass | 3 scenarios, budgets 45/45 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 44 → 45 budget checks, none over |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 15 → 15, 0 warnings |

| Metric | Value |
|---|---|
| Total NLOC | 56758 |
| Functions | 7379 |
| Avg NLOC / function | 7.3 |
| Avg CCN | 2.8 |
| Max CCN | 15 |
| Avg tokens / function | 70.1 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 11 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

**tests.** The bundle ran under `forever`, the only client the addon ships on. The one skip is the kit's diagnostics case for an addon
that opts out of logging, which this one does not.

**perf.** These are headless figures, not a capture in the game. On time, the nearest to its limit is `insights_compute_150k`, at 6.7 of
10 ms a step. On bytes, `nameplate_burst_capital_new` uses 1503377 of 1504000, as it did in the last run.

## What moved

- **lint**: 13 more files, still clean.
- **tests**: 154 more cases.
- **perf**: one new check, `nameplate_burst_capital_later`, the same 300 people a second later. Several byte and call ceilings were
  raised on purpose between the two runs, each with its reason beside it in `tests/perf.lua`, `tests/perf_bigdata.lua` or
  `tests/perf_windows.lua`. The large ones come from keeping sightings for 90 days and limiting the history's size:
  `prune_150k_chunked` 45304 → 176504 bytes, `prune_160k_global_cap` 88376 → 407032 bytes, `insights_compute_150k` 3938 → 9656 calls.
  `partySummaryOpen` went from 1956160 to 2548250 bytes for the save boxes.
- **complexity**: NLOC 52216 → 56758 and functions 6677 → 7379. The average CCN did not move, and the average length went from 7.4 to
  7.3, so the code has grown without getting denser. `tests/test_history.lua` is new in the 1000–1500 band.

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/Compat.lua` | 1185 | **Accepted** — the one place that calls the client, which the standard keeps in one file; the Retail port (#11) is when to split it by area |
| 1000–1500 (on notice) | `locales/enUS.lua` | 1385 | **Accepted** — one table of the addon's words, one line each; it grows with the text and has no logic |
| 1000–1500 (on notice) | `modules/CardView.lua` | 1438 | **Peel next** — 34 lines longer than at 2.2.0, when the gear block (about 220 lines) was to move out before anything was added. Move it to its own file |
| 1000–1500 (on notice) | `modules/GuildsTab.lua` | 1283 | **Accepted** — one tab. The recruiting view is the piece to move out when it next grows |
| 1000–1500 (on notice) | `modules/HistoryView.lua` | 1019 | **Accepted** — just over the line: the matcher, the gather and the sort share one stepped read |
| 1000–1500 (on notice) | `modules/SearchTab.lua` | 1352 | **Accepted** — one tab. Its rows and paint are the piece to move out before it passes 1400 |
| 1000–1500 (on notice) | `modules/Store.lua` | 1439 | **Peel next** — past the 1400 lines set as its limit at 2.2.0: the limit on the history's size went into the prune. The walks are out already (`modules/StoreWalk.lua`); move the prune and its caps to their own file |
| 1000–1500 (on notice) | `tests/test_card.lua` | 1321 | **Accepted** — the cards' cases, in sections; split at the sections both cards share when it next grows |
| 1000–1500 (on notice) | `tests/test_history.lua` | 1141 | **Accepted** (newly crossed) — the History tab's cases, in sections; the export's cases are the piece to move out when it next grows |
| 1000–1500 (on notice) | `tests/test_partyrun.lua` | 1020 | **Accepted** — just over the line; one module's cases |
| 1000–1500 (on notice) | `tests/test_unittip.lua` | 1063 | **Accepted** — just over the line; one module's cases |

## Preview and simulation data

- **Answer:** Current
- **Asked:** 2027-01-01, by `/dev-copilot:wow-pre-release` (bundle `docs/test-sim/2027-01-01/`, made for this release)
- **Files reviewed:** `modules/TestData.lua`, `modules/SampleTalents.lua`, `core/SimSetup.lua`, `modules/Sim.lua`,
  `modules/SimScenario.lua`, `tests/test_testdata.lua`, `tests/test_sim.lua`
- **Commits since the previous release touching them:** 8 (since `2.2.0-release`)
- **Note:** the newest look found nothing to fix and left no row open. Three earlier looks for this release, `docs/test-sim/2026-12-30/`,
  `2026-12-31/` and `2026-12-31-2/`, did change data, scenarios and cases (cf23244 and 3757248 among them). One commit came after the
  newest look, 39b9dc2; in the code it changes only a comment in `modules/Self.lua`.

## Actions

1. `modules/Store.lua` at 1439 lines: move the prune and its caps to their own file. New here; no deviation id or finding tracks it.
2. `modules/CardView.lua` at 1438 lines: move the gear block to its own file. Carried from the last run, and not done.
