# Analysis — 20261225-041403

- **Addon:** Ka0s Better Who 0.1.0
- **Verdict:** amber
- **Commit:** de33fdb (feat/2026-12-24-better-who)
- **Previous run:** [`20261224-192645`](../20261224-192645/ANALYSIS.md)

## Headline

The record of the finished build (BW-GATE, every feature milestone in). Lint, tests and complexity
pass: 0/0 over 100 files, 380 of 381 cases pass with the one declared skip on both clients, and no
function is above CCN 15 with lizard sighted in every file. `perf` reads `fail` on one frame-budget
check, `insights_compute_150k_open`, over its bytes ceiling. That breach is timing-dependent and
predates this item (below), so the verdict is amber. It does not gate a commit, but it would block a
tag until the check is fixed.

The first run of this item found 18 functions above CCN 15 and lizard blind in `modules/Store.lua`.
Both were fixed in de33fdb before this run (see *What moved*).

## Suites

| Suite | Status | Result | Artifact | Moved since 20261224-192645 |
|---|---|---|---|---|
| lint | pass | 0 warnings / 0 errors in 100 files | [`lint.txt`](lint.txt) | 50 → 100 files, still 0/0 |
| tests | pass | 380 passed, 1 skipped, 0 failed, 381 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 165 → 381 cases |
| perf | fail | 3 scenarios, budgets 22/23 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 5 → 23 budget checks, 1 over |
| complexity | pass | see below | [`complexity.txt`](complexity.txt) | max CCN 12 → 15, 0 warnings |

| Metric | Value |
|---|---|
| Total NLOC | 19161 |
| Functions | 2578 |
| Avg NLOC / function | 6.9 |
| Avg CCN | 2.8 |
| Max CCN | 15 |
| Avg tokens / function | 62.8 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 1 (`modules/Store.lua`, 1287) |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

**tests.** The runner's tests suite ran both kit profiles. The same commit also passed both by hand
(`lua tests/run.lua` and `KA0S_KIT_CLIENT=forever lua tests/run.lua`): 380 passed, 0 failed, 1
skipped each time. The skip is the same kit diagnostics-contract case as in the first run. Better Who
keeps the default, so the case above it covers the behavior.

**perf.** `insights_compute_150k_open OVER ms=8.637/100 bytes=1828080/1700000 api=850/850 over=bytes`.
This is a pre-existing condition, not a regression from this item. The Insights tab's first paint does
a time-budgeted walk step, so the bytes and API calls it spends grow with how much the machine gets
through inside the step. A quieter machine walks further and goes over a ceiling that a busier
machine stays under. Measured on 2026-12-25:

- HEAD~1, before the BW-GATE refactor: 1,905,417 (over, API 889/850), 1,748,886 (over) and 1,278,571 bytes.
- de33fdb: 1,730,727, 1,757,080 and 1,795,523 bytes (all over), and earlier 1,253,004, 1,308,242 and 1,617,027.

The walk code this item touched, `inBudget`, adds a call to each step and does no extra allocation. The
other 22 checks are within budget, but several sit close to their ceilings. `prune_160k_global_cap`
went over on wall clock once under machine load (load average about 12), at 10.2 and 11.2 ms against
10, and measured 6.5 to 9.8 ms on quieter runs. The largest ms per window against its budget is
`load_150k` at 29.3 of 100 ms (the 50 ms load budget times the factor of 2). Each check holds a
deterministic count (API calls, steps, bytes), so a pass does not rest on ms alone.

**complexity.** Clean and sighted. The 2578 functions are 3.7 times the scaffold's 694. The average
CCN rose from 2.1 to 2.8 and the average NLOC from 4.6 to 6.9, the normal density of feature code
compared with a skeleton. Max CCN is now exactly at the limit, 15.

## What moved

- **lint**: 50 → 100 files in scope, 0/0 both times. `.luacheckrc` still excludes the same six paths.
- **tests**: 165 → 381 cases (164 → 380 passed). The one skip has not changed.
- **perf**: 5 → 23 frame-budget checks. The 150k-sighting scenarios came in with BW-PERF. The three
  `tests/perf.lua` scenarios are the same, and their ms/iter changed only in noise.
- **complexity**: NLOC 3851 → 19161, functions 694 → 2578, avg CCN 2.1 → 2.8, max 12 → 15, and one
  file in the band. The first run of this item, before de33fdb, read max CCN 24, 18 warnings, and
  1 blind file:
  - **Blind in `modules/Store.lua` (93 of 95 functions listed).** A `while` condition continued onto
    a new line that starts with `or (` (`while pos <= n and (budgetMs == nil` / `or (walked < ...)) do`)
    made lizard 1.24.0 drop the function around it. That dropped `Store.Walker` and
    `Store.PeopleWalker`, and the kit's sighted shadow does not neutralize this pattern. Builder's
    call: the budget test became one helper, `inBudget`, and both conditions now fit on one line.
    That fixes the source, which is the opposite of the kit's "fix the measurement" approach, so the
    pattern is a candidate for the kit's sanitizer (follow-up below).
  - **18 functions above CCN 15**, each split into named helpers with the same behavior:
    `Compat.UnitPlayer`, `Inspect.Request`, the Guilds tab's recruit row binder, the sim's `/who`
    matcher, `Query.Format`, `S.Delta`, `Hook.ParseLine`, `HV.Set`, the two `job.Step`s in
    HistoryView (the stepped merge sort and the stepped item build), Guilds `history`, `G.Detail`
    and `keeps`, Store `ensure` and the StatsWalker step, `OnWhoListUpdate`, `Groups.Sync`, and one
    test body in `tests/test_testdata.lua`. Builder's call: the StatsWalker's phases are module-level
    functions over the walker's own table rather than per-walker closures, so making a walk does not
    allocate extra closures. `statswalker_snapshot` reads 976 bytes against its 1000 ceiling (944
    before).

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `modules/Store.lua` | 1287 | **Accepted** — the store's root, roster, walkers and prune share its private helpers (BW-PERF); split the walkers out to their own file before it passes 1400 (BW-GATE) |

## Actions

1. `tests/perf_bigdata.lua`, `insights_compute_150k_open`: the bytes and API ceilings of a
   time-budgeted first step depend on the machine. Either bound the first step by a count as well as
   by time, so that the figures are deterministic, or set the ceilings from the step's largest
   possible walk. New here. BW-REVIEW should rule on it before any tag, because `perf` gates the tag.
2. LibKa0s kit, `tests/_kit/lizard_sighted.lua`: the shadow does not neutralize a condition continued
   onto a new line that starts with `or (`, and lizard 1.24.0 drops the enclosing function. Parity
   caught it, as designed. This is a candidate for a LibKa0s issue (not filed: this run writes
   nothing to GitHub). New here.
3. `modules/Store.lua` at 1287 lines: split the walkers (`Walker`, `PeopleWalker`, `StatsWalker`)
   into their own file before the store passes 1400 lines. New here, and recorded as the band
   disposition.
