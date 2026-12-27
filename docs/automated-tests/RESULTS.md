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
| [`20261228-010019`](20261228-010019/) | `5fe51c6` | clean | 0.1.0 → 2.2.0 | 0/0 | 190 | 1238/1/1239 | pass (budgets 44/44) | 52216 | 6677 | 7.4 | 2.8 | 15 | 0 | **green** |
| [`20261225-041403`](20261225-041403/) | `de33fdb` | clean | 0.1.0 | 0/0 | 100 | 380/1/381 | fail (budgets 22/23) | 19161 | 2578 | 6.9 | 2.8 | 15 | 0 | **amber** |
| [`20261224-192645`](20261224-192645/) | `1329ecb` | clean | 0.1.0 → 0.1.0 | 0/0 | 50 | 164/1/165 | pass (budgets 5/5) | 3851 | 694 | 4.6 | 2.1 | 12 | 0 | **green** |

## Test suite

**1239 cases** — 1238 passed, 0 failed, 1 skipped. The generated inventory
[`20261228-010019/test-cases.md`](20261228-010019/test-cases.md) is the authority on which cases existed at this run;
`docs/test-cases.md` is that same list at HEAD.

Moved **381 → 1239** since the previous run.

**1 case(s) reported a `skip`.** A skip is counted in the total and never in `passed`, and at
the release gate it is NOT EVALUATED rather than passed (`automated-tests-§3`).

## Lint

**0 warnings / 0 errors over 190 files** (`luacheck .`).

Read that figure with its scope attached: `.luacheckrc` excludes 6 path(s) from it — `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/`, `tests/_kit/` —
so nothing under them is in the count above. A `0/0` that never moves is partly a statement about
what was never looked at, which is why the exclusions are NAMED here on every run rather than left
to whoever thinks to open `.luacheckrc`.

## Perf

**3 scenarios** from `tests/perf.lua`; the measurements are in
[`20261228-010019/perf.json`](20261228-010019/perf.json).

| `scenario` | `iters` | `ms/iter` | `api/iter` | `bytes/iter` |
|---|---|---|---|---|
| `windowRenderOff` | 1000 | 0.01521 | 0.0 | 480.0 |
| `windowRenderOn` | 1000 | 0.01517 | 0.0 | 480.9 |
| `settingsRead` | 10000 | 0.00052 | 0.0 | 0.0 |

**Frame budgets: 44 of 44 checks within budget** (`performance-§13`; the kit's
`perf_budget.lua`: ms against the budget times the machine factor, the other figures against
their ceilings).

| Check | Kind | Result | Figures |
|---|---|---|---|
| `windowOpen` | open | ok | `ms=3.961/100 bytes=1426229/1457300 api=440/457` |
| `windowRepaint` | repaint | ok | `ms=0.163/32 bytes=2576/2600 api=0/1` |
| `windowFold` | transition | ok | `ms=0.205/32 bytes=3280/3300 api=2/3` |
| `testModeToggle` | transition | ok | `ms=16.057/32 bytes=2163275/2359500 api=1206/1476` |
| `reportDiagnostics` | frame | ok | `ms=0.975/32 bytes=72100/72900 api=6/6` |
| `unitTipHover` | frame | ok | `ms=0.385/32 bytes=640/700 api=13/15` |
| `unitTipHoverFull` | frame | ok | `ms=0.613/32 bytes=640/700 api=69/75` |
| `nameplate_burst_capital_new` | frame | ok | `ms=14.371/32 bytes=1503377/1504000 api=5700/5820` |
| `nameplate_burst_capital_deduped` | frame | ok | `ms=13.938/32 bytes=992829/1013000 api=5700/5820` |
| `nameplate_burst_nearby` | frame | ok | `ms=2.259/32 bytes=75993/77500 api=601/615` |
| `nameplate_event` | step | ok | `ms=0.248/10 bytes=3505/3520 api=19/20` |
| `walker_snapshot` | step | ok | `ms=0.013/10 bytes=696/800 api=0/0` |
| `peoplewalker_snapshot` | step | ok | `ms=0.010/10 bytes=352/400 api=0/0` |
| `statswalker_snapshot` | step | ok | `ms=0.017/10 bytes=976/1000 api=0/0` |
| `history_render_150k_open` | open | ok | `ms=3.738/100 bytes=699204/709600 api=215/224` |
| `history_render_150k` | step | ok | `ms=5.246/10 bytes=38165757/43700000 api=1068/1745 steps=356/570` |
| `history_render_150k_repaint` | repaint | ok | `ms=0.290/32 bytes=1540/1600 api=0/5` |
| `insights_compute_150k_open` | open | ok | `ms=3.587/100 bytes=639686/654900 api=244/253` |
| `insights_compute_150k` | step | ok | `ms=6.541/10 bytes=28319904/28967000 api=3938/4710 steps=374/600` |
| `insights_layout_150k` | frame | ok | `ms=20.110/32 bytes=4250774/4362000 api=1631/1707` |
| `guilds_read_150k_open` | open | ok | `ms=8.955/100 bytes=985213/1004800 api=346/357` |
| `guilds_read_150k` | step | ok | `ms=6.261/10 bytes=4676216/4767000 api=262/400 steps=87/130` |
| `guilds_read_150k_repaint` | repaint | ok | `ms=0.713/32 bytes=941/1000 api=0/1` |
| `guilds_noguild_150k` | step | ok | `ms=4.481/10 bytes=24299344/30200000 api=164/284 steps=41/75` |
| `prune_150k_chunked` | step | ok | `ms=7.547/10 bytes=45304/46000 api=2/3 steps=38/70` |
| `prune_160k_global_cap` | step | ok | `ms=7.467/10 bytes=88376/88500 api=2/3 steps=132/350` |
| `load_150k` | frame | ok | `ms=52.370/100 bytes=6394630/6612800 api=0` |
| `popupOpen` | open | ok | `ms=18.501/100 bytes=2500377/2557300 api=1361/1371` |
| `interactionsOpen` | open | ok | `ms=7.049/100 bytes=989014/1010500 api=1172/1196` |
| `whereaboutsOpen` | open | ok | `ms=7.054/100 bytes=1467771/1499100 api=1250/1275` |
| `gearOpen` | open | ok | `ms=12.051/100 bytes=1802534/1842000 api=1092/1114` |
| `talentsOpen` | open | ok | `ms=5.683/100 bytes=1805373/3043100 api=955/1672` |
| `statisticsOpen` | open | ok | `ms=6.401/100 bytes=1175053/1201800 api=921/940` |
| `popupPerson` | transition | ok | `ms=4.499/32 bytes=658327/701400 api=465/474` |
| `partySummaryOpen` | open | ok | `ms=9.472/100 bytes=1956160/2005800 api=722/737` |
| `searchBuilderOpen` | open | ok | `ms=5.370/100 bytes=716053/750200 api=320/326` |
| `cardFirst` | frame | ok | `ms=11.896/32 bytes=2480660/2537700 api=1418/1430` |
| `cardPerson` | transition | ok | `ms=7.285/32 bytes=758555/807200 api=542/552` |
| `simStart` | transition | ok | `ms=3.766/32 bytes=942106/1002700 api=278/284` |
| `settingsCaptureOpen` | open | ok | `ms=0.763/100 bytes=188963/192500 api=7/8 widgets=10/10` |
| `settingsZonesTab` | transition | ok | `ms=1.384/32 bytes=1156336/1221300 api=1/2 widgets=126/126` |
| `settingsZonesRedraw` | transition | ok | `ms=1.826/32 bytes=1226512/1308900 api=1/2 widgets=126/126` |
| `settingsDataOpen` | open | ok | `ms=1.472/100 bytes=479605/489000 api=72/80 widgets=45/45` |
| `settingsDataRedraw` | transition | ok | `ms=2.104/32 bytes=417914/426000 api=2/3 widgets=43/43` |

`perf` never fails a run and never blocks a commit — it is recorded, read and compared, not
thresholded (`performance-§9`). It does gate the **tag** (`automated-tests-§3`).

## Complexity watch list

Current as of [`20261228-010019`](20261228-010019/) — **this run's measurement, not its diff.** Max CCN **15** across 6677
functions, **0** of them warned on; 10 file(s) in the 1000–1500 band and 0 over the 1500 cap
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

`lizard` counts every `and`/`or` short-circuit as a decision, so in Lua a run of
`t.k = rec.k or D.k` defaulting lines scores high with no visible branching at all: a large CCN
here usually means *this function defaults or guards a lot of fields* rather than *this function
is tangled*, and the two want different fixes (`performance-§10`).

