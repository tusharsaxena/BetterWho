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
| [`20270102-022221`](20270102-022221/) | `59c2741` | clean | 2.2.0 → 2.3.0 | 0/0 | 203 | 1397/1/1398 | pass (budgets 45/45) | 56856 | 7388 | 7.3 | 2.8 | 15 | 0 | **green** |
| [`20270101-111820`](20270101-111820/) | `39b9dc2` | clean | 2.2.0 → 2.3.0 | 0/0 | 203 | 1392/1/1393 | pass (budgets 45/45) | 56758 | 7379 | 7.3 | 2.8 | 15 | 0 | **green** |
| [`20261228-010019`](20261228-010019/) | `5fe51c6` | clean | 0.1.0 → 2.2.0 | 0/0 | 190 | 1238/1/1239 | pass (budgets 44/44) | 52216 | 6677 | 7.4 | 2.8 | 15 | 0 | **green** |
| [`20261225-041403`](20261225-041403/) | `de33fdb` | clean | 0.1.0 | 0/0 | 100 | 380/1/381 | fail (budgets 22/23) | 19161 | 2578 | 6.9 | 2.8 | 15 | 0 | **amber** |
| [`20261224-192645`](20261224-192645/) | `1329ecb` | clean | 0.1.0 → 0.1.0 | 0/0 | 50 | 164/1/165 | pass (budgets 5/5) | 3851 | 694 | 4.6 | 2.1 | 12 | 0 | **green** |

## Test suite

**1398 cases** — 1397 passed, 0 failed, 1 skipped. The generated inventory
[`20270102-022221/test-cases.md`](20270102-022221/test-cases.md) is the authority on which cases existed at this run;
`docs/test-cases.md` is that same list at HEAD.

Moved **1393 → 1398** since the previous run.

**1 case(s) reported a `skip`.** A skip is counted in the total and never in `passed`, and at
the release gate it is NOT EVALUATED rather than passed (`automated-tests-§3`).

## Lint

**0 warnings / 0 errors over 203 files** (`luacheck .`).

Read that figure with its scope attached: `.luacheckrc` excludes 6 path(s) from it — `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/` —
so nothing under them is in the count above. A `0/0` that never moves is partly a statement about
what was never looked at, which is why the exclusions are NAMED here on every run rather than left
to whoever thinks to open `.luacheckrc`.

## Perf

**3 scenarios** from `tests/perf.lua`; the measurements are in
[`20270102-022221/perf.json`](20270102-022221/perf.json).

| `scenario` | `iters` | `ms/iter` | `api/iter` | `bytes/iter` |
|---|---|---|---|---|
| `windowRenderOff` | 1000 | 0.01918 | 0.0 | 480.0 |
| `windowRenderOn` | 1000 | 0.01482 | 0.0 | 480.9 |
| `settingsRead` | 10000 | 0.00043 | 0.0 | 0.0 |

**Frame budgets: 45 of 45 checks within budget** (`performance-§13`; the kit's
`perf_budget.lua`: ms against the budget times the machine factor, the other figures against
their ceilings).

| Check | Kind | Result | Figures |
|---|---|---|---|
| `windowOpen` | open | ok | `ms=3.778/100 bytes=1426229/1457300 api=440/457` |
| `windowRepaint` | repaint | ok | `ms=0.090/32 bytes=2576/2600 api=0/1` |
| `windowFold` | transition | ok | `ms=0.104/32 bytes=3280/3300 api=2/3` |
| `testModeToggle` | transition | ok | `ms=13.791/32 bytes=2182187/2359500 api=1269/1476` |
| `reportDiagnostics` | frame | ok | `ms=0.887/32 bytes=82566/83000 api=7/8` |
| `unitTipHover` | frame | ok | `ms=0.322/32 bytes=640/700 api=12/15` |
| `unitTipHoverFull` | frame | ok | `ms=0.322/32 bytes=640/700 api=68/75` |
| `nameplate_burst_capital_new` | frame | ok | `ms=13.153/32 bytes=1503377/1504000 api=5700/5820` |
| `nameplate_burst_capital_deduped` | frame | ok | `ms=8.742/32 bytes=992829/1013000 api=5100/5210` |
| `nameplate_burst_capital_later` | frame | ok | `ms=10.856/32 bytes=829629/846300 api=5700/5820` |
| `nameplate_burst_nearby` | frame | ok | `ms=1.599/32 bytes=75993/77500 api=601/615` |
| `nameplate_event` | step | ok | `ms=0.177/10 bytes=3505/3520 api=19/20` |
| `walker_snapshot` | step | ok | `ms=0.026/10 bytes=696/800 api=0/0` |
| `peoplewalker_snapshot` | step | ok | `ms=0.010/10 bytes=352/400 api=0/0` |
| `statswalker_snapshot` | step | ok | `ms=0.014/10 bytes=976/1000 api=0/0` |
| `history_render_150k_open` | open | ok | `ms=3.107/100 bytes=699204/709600 api=215/224` |
| `history_render_150k` | step | ok | `ms=5.455/10 bytes=38265525/43700000 api=1065/1745 steps=355/570` |
| `history_render_150k_repaint` | repaint | ok | `ms=0.402/32 bytes=1540/1600 api=0/5` |
| `insights_compute_150k_open` | open | ok | `ms=2.836/100 bytes=639694/654900 api=244/253` |
| `insights_compute_150k` | step | ok | `ms=6.902/10 bytes=33534625/34200000 api=9722/10580 steps=382/600` |
| `insights_layout_150k` | frame | ok | `ms=15.876/32 bytes=4250835/4362000 api=1631/1707` |
| `guilds_read_150k_open` | open | ok | `ms=4.241/100 bytes=991764/1004800 api=346/357` |
| `guilds_read_150k` | step | ok | `ms=6.114/10 bytes=4676245/4767000 api=262/400 steps=87/130` |
| `guilds_read_150k_repaint` | repaint | ok | `ms=0.904/32 bytes=941/1000 api=0/1` |
| `guilds_noguild_150k` | step | ok | `ms=4.501/10 bytes=24298338/30200000 api=154/284 steps=37/75` |
| `prune_150k_chunked` | step | ok | `ms=4.916/10 bytes=176504/179400 api=2/3 steps=39/70` |
| `prune_160k_global_cap` | step | ok | `ms=5.701/10 bytes=407032/415200 api=2/3 steps=176/350` |
| `load_150k` | frame | ok | `ms=42.614/100 bytes=6372242/6612800 api=0` |
| `popupOpen` | open | ok | `ms=19.712/100 bytes=2608833/2660100 api=1419/1448` |
| `interactionsOpen` | open | ok | `ms=9.271/100 bytes=989197/1010500 api=1172/1196` |
| `whereaboutsOpen` | open | ok | `ms=11.224/100 bytes=1467954/1499100 api=1250/1275` |
| `gearOpen` | open | ok | `ms=9.961/100 bytes=1806826/1842000 api=1097/1114` |
| `talentsOpen` | open | ok | `ms=8.317/100 bytes=1805373/3043100 api=955/1672` |
| `statisticsOpen` | open | ok | `ms=5.935/100 bytes=1175802/1201800 api=921/940` |
| `popupPerson` | transition | ok | `ms=7.092/32 bytes=665266/701400 api=494/504` |
| `partySummaryOpen` | open | ok | `ms=13.311/100 bytes=2548250/2593700 api=914/933` |
| `searchBuilderOpen` | open | ok | `ms=3.493/100 bytes=715453/750200 api=320/326` |
| `cardFirst` | frame | ok | `ms=11.295/32 bytes=2639056/2689800 api=1492/1520` |
| `cardPerson` | transition | ok | `ms=7.396/32 bytes=766260/807200 api=575/585` |
| `simStart` | transition | ok | `ms=5.048/32 bytes=951232/1002700 api=306/313` |
| `settingsCaptureOpen` | open | ok | `ms=0.908/100 bytes=188707/192500 api=7/8 widgets=10/10` |
| `settingsZonesTab` | transition | ok | `ms=1.995/32 bytes=1156336/1221300 api=1/2 widgets=126/126` |
| `settingsZonesRedraw` | transition | ok | `ms=2.256/32 bytes=1226512/1308900 api=1/2 widgets=126/126` |
| `settingsDataOpen` | open | ok | `ms=1.371/100 bytes=488136/498100 api=72/80 widgets=46/46` |
| `settingsDataRedraw` | transition | ok | `ms=1.545/32 bytes=426417/435200 api=2/3 widgets=44/44` |

`perf` never fails a run and never blocks a commit — it is recorded, read and compared, not
thresholded (`performance-§9`). It does gate the **tag** (`automated-tests-§3`).

## Complexity watch list

Current as of [`20270102-022221`](20270102-022221/) — **this run's measurement, not its diff.** Max CCN **15** across 7388
functions, **0** of them warned on; 11 file(s) in the 1000–1500 band and 0 over the 1500 cap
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

`lizard` counts every `and`/`or` short-circuit as a decision, so in Lua a run of
`t.k = rec.k or D.k` defaulting lines scores high with no visible branching at all: a large CCN
here usually means *this function defaults or guards a lot of fields* rather than *this function
is tangled*, and the two want different fixes (`performance-§10`).

