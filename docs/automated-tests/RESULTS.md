# Automated test results

<!-- Regenerated whole by tests/_kit/run-automated-tests.sh on every run. -->
<!-- This file is OVERWRITTEN IN PLACE — the git history of this one path is the trend line. -->
<!-- Everything here is generated EXCEPT the watch list's Disposition column. -->

One row per run. The frozen evidence for each is in the dated folder beside this file;
the analysis of a given run is its `ANALYSIS.md`.

**`lint` and `tests` gate the run and gate the commit** (`testing-§4`).
**`perf` and `complexity` never fail a run and never block a commit** — they are recorded,
read and compared, not thresholded (`performance-§9`, `performance-§10`).

**The tag is gated on all four suites at `pass`, plus zero functions above CCN 15**
(`automated-tests-§3`, *The release gate*), evaluated by `/dev-copilot:bump-version` from the
`manifest.json` the release run writes — not by this script, whose exit code is unchanged.

A `skip` is a suite that did not run at all. It is never a pass, and at the release gate it is
**NOT EVALUATED** rather than passed: install the tool and re-run. A `—` is a suite that was
not selected, which is a different fact again.

The **Tests** cell reads `passed/skipped/total`.

**Commit** is the short sha the run measured and **Tree** is whether that tree was clean at the
time. Both are read from git by the runner; neither is ever typed. A **dirty** row measured bytes
that no sha can bring back, so it is kept as an experiment honestly labeled rather than dropped —
and a release record is refused outright on a dirty tree, so no release row can be one.

A row reading `unknown` in both cells was recorded before the runner emitted them. That is what
the record holds about those runs — it is not `clean`, and it is not reconstructed from git
archaeology, for the same reason a skip is never a pass (`automated-tests-§4`).

| Run | Commit | Tree | Version | Lint w/e | Files | Tests | Perf | NLOC | Funcs | Avg NLOC | Avg CCN | Max CCN | CCN warn | Verdict |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| [`20261225-041403`](20261225-041403/) | `de33fdb` | clean | 0.1.0 | 0/0 | 100 | 380/1/381 | fail (budgets 22/23) | 19161 | 2578 | 6.9 | 2.8 | 15 | 0 | **amber** |
| [`20261224-192645`](20261224-192645/) | `1329ecb` | clean | 0.1.0 → 0.1.0 | 0/0 | 50 | 164/1/165 | pass (budgets 5/5) | 3851 | 694 | 4.6 | 2.1 | 12 | 0 | **green** |

## Test suite

**381 cases** — 380 passed, 0 failed, 1 skipped. The generated inventory
[`20261225-041403/test-cases.md`](20261225-041403/test-cases.md) is the authority on which cases existed at this run;
`docs/test-cases.md` is that same list at HEAD.

Moved **165 → 381** since the previous run.

**1 case(s) reported a `skip`.** A skip is counted in the total and never in `passed`, and at
the release gate it is NOT EVALUATED rather than passed (`automated-tests-§3`).

## Lint

**0 warnings / 0 errors over 100 files** (`luacheck .`).

Read that figure with its scope attached: `.luacheckrc` excludes 6 path(s) from it — `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/` —
so nothing under them is in the count above. A `0/0` that never moves is partly a statement about
what was never looked at, which is why the exclusions are NAMED here on every run rather than left
to whoever thinks to open `.luacheckrc`.

## Perf

**3 scenarios** from `tests/perf.lua`; the measurements are in
[`20261225-041403/perf.json`](20261225-041403/perf.json).

| `scenario` | `iters` | `ms/iter` | `api/iter` | `bytes/iter` |
|---|---|---|---|---|
| `windowRenderOff` | 1000 | 0.01121 | 0.0 | 96.2 |
| `windowRenderOn` | 1000 | 0.01340 | 0.0 | 97.1 |
| `settingsRead` | 10000 | 0.00044 | 0.0 | 0.0 |

**Frame budgets: 22 of 23 checks within budget** (`performance-§13`; the kit's
`perf_budget.lua`: ms against the budget times the machine factor, the other figures against
their ceilings).

| Check | Kind | Result | Figures |
|---|---|---|---|
| `windowOpen` | open | ok | `ms=2.520/100 bytes=833622/922300 api=297/303` |
| `windowRepaint` | repaint | ok | `ms=0.042/32 bytes=1720/1800 api=0/1` |
| `windowFold` | transition | ok | `ms=0.088/32 bytes=2991/3100 api=2/3` |
| `testModeToggle` | transition | ok | `ms=5.109/32 bytes=960989/980200 api=694/708` |
| `reportDiagnostics` | frame | ok | `ms=0.662/32 bytes=65176/66100 api=6/6` |
| `nameplate_burst_capital_new` | frame | ok | `ms=9.826/32 bytes=1242931/1268000 api=5400/5400` |
| `nameplate_burst_capital_deduped` | frame | ok | `ms=7.935/32 bytes=608863/900000 api=5400/5400` |
| `nameplate_event` | step | ok | `ms=0.090/10 bytes=2803/2900 api=18/18` |
| `walker_snapshot` | step | ok | `ms=0.011/10 bytes=696/800 api=0/0` |
| `peoplewalker_snapshot` | step | ok | `ms=0.007/10 bytes=352/400 api=0/0` |
| `statswalker_snapshot` | step | ok | `ms=0.009/10 bytes=976/1000 api=0/0` |
| `history_render_150k_open` | open | ok | `ms=5.230/100 bytes=1192878/1250000 api=189/193` |
| `history_render_150k` | step | ok | `ms=6.583/10 bytes=164064192/168000000 api=491/700 steps=490/800` |
| `history_render_150k_repaint` | repaint | ok | `ms=0.162/32 bytes=1459/1500 api=0/5` |
| `insights_compute_150k_open` | open | **OVER** | `ms=8.637/100 bytes=1828080/1700000 api=850/850 over=bytes` |
| `insights_compute_150k` | step | ok | `ms=6.421/10 bytes=25017586/26000000 api=2486/3400 steps=342/600` |
| `insights_layout_150k` | frame | ok | `ms=13.529/32 bytes=3527800/3610000 api=1307/1340` |
| `guilds_read_150k_open` | open | ok | `ms=7.710/100 bytes=1014794/1040000 api=321/330` |
| `guilds_read_150k` | step | ok | `ms=4.466/10 bytes=4439605/4600000 api=82/120 steps=82/130` |
| `guilds_read_150k_repaint` | repaint | ok | `ms=0.500/32 bytes=904/1000 api=0/1` |
| `prune_150k_chunked` | step | ok | `ms=5.635/10 bytes=42408/43300 api=3/3 steps=30/70` |
| `prune_160k_global_cap` | step | ok | `ms=7.075/10 bytes=58816/60000 api=3/3 steps=73/130` |
| `load_150k` | frame | ok | `ms=29.285/100 bytes=4489867/4580000 api=0` |

`perf` never fails a run and never blocks a commit — it is recorded, read and compared, not
thresholded (`performance-§9`). It does gate the **tag** (`automated-tests-§3`).

## Complexity watch list

Current as of [`20261225-041403`](20261225-041403/) — **this run's measurement, not its diff.** Max CCN **15** across 2578
functions, **0** of them warned on; 1 file(s) in the 1000–1500 band and 0 over the 1500 cap
(`layout-§1`).

Every row below is generated from this run's own `lizard` output. **The `Disposition` column is
the one authored cell in this file** (`automated-tests-§4`, *the one boundary*): it is carried
forward verbatim while its entry is unchanged, and left **blank** when the entry is new — a blank
cell is this file saying something crossed and nobody has ruled on it yet.

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `modules/Store.lua` | 1287 | **Accepted** — the store's root, roster, walkers and prune share its private helpers (BW-PERF); split the walkers out to their own file before it passes 1400 (BW-GATE) |

`lizard` counts every `and`/`or` short-circuit as a decision, so in Lua a run of
`t.k = rec.k or D.k` defaulting lines scores high with no visible branching at all: a large CCN
here usually means *this function defaults or guards a lot of fields* rather than *this function
is tangled*, and the two want different fixes (`performance-§10`).

