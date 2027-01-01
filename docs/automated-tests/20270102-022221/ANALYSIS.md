# Analysis — 20270102-022221

- **Addon:** Ka0s Better Who 2.2.0, to be released as 2.3.0
- **Verdict:** green
- **Commit:** 59c2741 (feat/2026-12-30-pre-release)
- **Previous run:** [`20270101-111820`](../20270101-111820/ANALYSIS.md)

## Headline

The release gate for 2.3.0 is met again, after the First Aid fix (#13) and the tabs' new names: all four suites pass on a clean tree, no
function is above CCN 15, and lizard read every file. This bundle takes the place of the one of 2027-01-01. `modules/Store.lua` and
`modules/CardView.lua` are still past the point where they were to be split, under the 1500-line cap.

## Suites

The release gate (automated-tests-§3), read from [`manifest.json`](manifest.json):

| Gate | Result | Detail |
|---|---|---|
| Lint | PASS | 0 warnings / 0 errors in 203 files |
| Tests | PASS | 0 failed of 1398 |
| Perf | PASS | 3 scenarios, budgets 45/45 |
| Complexity | PASS | ran; lizard 1.24.0 |
| CCN <= 15 | PASS | 0 functions over 15, max CCN 15 |
| Sighted | PASS | blindFiles 0, crashedFiles 0 |

| Suite | Status | Result | Artifact | Moved since 20270101-111820 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 203 files | [`lint.txt`](lint.txt) | 203 files, still 0/0 |
| tests | pass | 1397 passed, 1 skipped, 0 failed, 1398 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 1393 → 1398 cases |
| perf | pass | 3 scenarios, budgets 45/45 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 45 budget checks, none over |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 15 → 15, 0 warnings |

| Metric | Value |
|---|---|
| Total NLOC | 56856 |
| Functions | 7388 |
| Avg NLOC / function | 7.3 |
| Avg CCN | 2.8 |
| Max CCN | 15 |
| Avg tokens / function | 70.2 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 11 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

**tests.** The bundle ran under `forever`, the only client the addon ships on. The one skip is the kit's diagnostics case for an addon
that opts out of logging, which this one does not.

**perf.** These are headless figures, not a capture in the game. On time, the nearest to its limit is `insights_compute_150k`, at 6.9 of
10 ms a step. On bytes, `nameplate_burst_capital_new` uses 1503377 of 1504000, as it did in the last run.

## What moved

- **lint**: nothing.
- **tests**: 5 more cases, all on First Aid: the read, your own character, an inspect, the stored records and the simulated client.
- **perf**: no ceiling moved and no check was added. `insights_compute_150k` made 9722 calls in 382 steps, where it was 9656 in 360; the
  steps follow the machine's load, and both are inside their limits.
- **complexity**: NLOC 56758 → 56856 and functions 7379 → 7388. No average moved but the tokens, 70.1 → 70.2.

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `core/Compat.lua` | 1185 | **Accepted** — the one place that calls the client, which the standard keeps in one file; the Retail port (#11) is when to split it by area |
| 1000–1500 (on notice) | `locales/enUS.lua` | 1386 | **Accepted** — one table of the addon's words, one line each; it grows with the text and has no logic |
| 1000–1500 (on notice) | `modules/CardView.lua` | 1438 | **Peel next** — 34 lines longer than at 2.2.0, when the gear block (about 220 lines) was to move out before anything was added. Move it to its own file |
| 1000–1500 (on notice) | `modules/GuildsTab.lua` | 1283 | **Accepted** — one tab. The recruiting view is the piece to move out when it next grows |
| 1000–1500 (on notice) | `modules/HistoryView.lua` | 1019 | **Accepted** — just over the line: the matcher, the gather and the sort share one stepped read |
| 1000–1500 (on notice) | `modules/SearchTab.lua` | 1352 | **Accepted** — one tab. Its rows and paint are the piece to move out before it passes 1400 |
| 1000–1500 (on notice) | `modules/Store.lua` | 1439 | **Peel next** — past the 1400 lines set as its limit at 2.2.0: the limit on the history's size went into the prune. The walks are out already (`modules/StoreWalk.lua`); move the prune and its caps to their own file |
| 1000–1500 (on notice) | `tests/test_card.lua` | 1321 | **Accepted** — the cards' cases, in sections; split at the sections both cards share when it next grows |
| 1000–1500 (on notice) | `tests/test_history.lua` | 1141 | **Accepted** — the Search tab's cases, in sections; the export's cases are the piece to move out when it next grows |
| 1000–1500 (on notice) | `tests/test_partyrun.lua` | 1020 | **Accepted** — just over the line; one module's cases |
| 1000–1500 (on notice) | `tests/test_unittip.lua` | 1063 | **Accepted** — just over the line; one module's cases |

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2027-01-02, by `/dev-copilot:wow-pre-release` (bundle `docs/test-sim/2027-01-02/`, made for this release)
- **Files reviewed:** `modules/TestData.lua`, `modules/SampleTalents.lua`, `core/SimSetup.lua`, `modules/Sim.lua`,
  `modules/SimScenario.lua`, `tests/test_testdata.lua`, `tests/test_sim.lua`
- **Commits since the previous release touching them:** 10 (since `2.2.0-release`)
- **Note:** 25e9835 made the simulated client answer First Aid as the real one does, with the Alchemy added. No row is open.

## Actions

1. `modules/Store.lua` at 1439 lines: move the prune and its caps to their own file. Carried from the last run; no deviation id or finding tracks it.
2. `modules/CardView.lua` at 1438 lines: move the gear block to its own file. Carried from the last two runs, and not done.
