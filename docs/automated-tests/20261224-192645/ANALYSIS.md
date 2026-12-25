# Analysis — 20261224-192645

- **Addon:** Ka0s Better Who 0.1.0
- **Verdict:** green
- **Commit:** 1329ecb (feat/2026-12-24-better-who)
- **Previous run:** none — this is the first

## Headline

The first record of the scaffold (BW-SCAF). All four suites pass: lint is clean, 164 of 165 cases
pass with one declared skip, the five frame-budget checks are within budget and no function is above
CCN 15. Nothing to act on; this run is the baseline every later release diffs against.

## Suites

| Suite | Status | Result | Artifact | Moved since none |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 50 files | [`lint.txt`](lint.txt) | first run |
| tests | pass | 164 passed, 1 skipped, 0 failed, 165 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | first run |
| perf | pass | 3 scenarios, budgets 5/5 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | first run |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | first run |

| Metric | Value |
|---|---|
| Total NLOC | 3851 |
| Functions | 694 |
| Avg NLOC / function | 4.6 |
| Avg CCN | 2.1 |
| Max CCN | 12 |
| Avg tokens / function | 36.9 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 0 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

The one skip is the kit's diagnostics-contract case for an addon that opts out of the report turning
logging on; Better Who keeps the default, so the case above it holds the behavior instead
([`tests.txt`](tests.txt)). The tests suite ran the default (Retail) profile; the WoW Forever profile
was run by hand at the same commit, also 164 passed, 0 failed, 1 skipped.

## What moved

First run — nothing to diff against; every figure below is a baseline reading.

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|

None.

## Preview and simulation data

- **Answer:** Not applicable
- **Asked:** 2026-12-24, by hand
- **Files reviewed:** `core/BetterWho.lua` (test mode), `core/SimSetup.lua` and `modules/Sim.lua` (the simulator host), `tests/test_window.lua`, `tests/test_sim.lua`
- **Commits since the previous release touching them:** none; there is no previous release
- **Note:** The scaffold ships test mode's strip and the simulator's host with no sample data and no scenarios. Both are filled by BW-TESTSIM once the features they preview exist.

## Actions

None.
