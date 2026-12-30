# BetterWho: checklist, 2026-12-31

Moment: check. Standard v2.153.1. HEAD 6830190 on feat/2026-12-30-pre-release.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current branch | pass | `git status --porcelain` empty (record left out); `git rev-list --count HEAD..origin/master` printed 0 after a fetch; on feat/2026-12-30-pre-release |
| releasing-§2.B2 | Newest LibKa0s | pass | `CLAUDE.md:57` v1.150.0 = newest tag v1.150.0; the payload test passes in the commit gate |
| releasing-§2.B3 | Standard reference | pass | TOC line, README badge and CLAUDE.md section all present; docs/forever-quirks.md stamped v2.153.1, the current version |
| releasing-§2.B4 | Four-suite battery | block | Commit gate at HEAD green: 1344 passed, 0 failed, 1 skipped; luacheck 0 warnings / 0 errors in 199 files. No release bundle for 2.3.0 (`holds --step tests --version 2.3.0`: "there is no release battery for 2.3.0"). Its trial was green; it waits for `LIB:icons` and `DEBUG:unsafe:modules/Self.lua:step`, whose answers can change the tree |
| releasing-§2.B5 | Interface numbers | pass | `BetterWho.toc` 16001 = the Forever number of clients-§1 and `forever=16001`, passed by the chain; the roster says Forever only, so there is no Retail number; README badge 1.60.1 matches |
| releasing-§2.B6 | Quirks catalog | pass | docs/forever-quirks.md present, v2.153.1; no docs/midnight-quirks.md, as a Forever-only addon should have |
| releasing-§2.B7 | Loads clean on each client | n/a | the roster's Clients value is Forever alone, so this dual-client check does not apply |
| releasing-§2.B8 | Smoke rows since the last release | block | 37 checks new since 2.2.0-release: 26 cleared, 11 blank (listed below) |
| releasing-§2.B9 | Critical and high bugs | pass | `gh issue list` with bug and severity:critical, then severity:high: both empty |
| releasing-§2.B10 | Upgrade test for the changed schema | pass | schema 10 to 11 (`core/Database.lua:6`, step `longerSightings`). `tests/test_database.lua:259` and `:267` start the addon on a store stamped 10 with the retention key, run the migration and read the value at its path (30 becomes 90, others stay); they pass in the gate |
| releasing-§2.B11 | In-game capture for changed hot paths | block | the unit tooltip's fill changed since the tag (list below), and docs/perf-analysis/ holds no capture. The last waiver ended with 2.2.0 |
| releasing-§2.B12 | Version named everywhere | owed | read after the bump; TOC and README are at 2.2.0 now |
| releasing-§2.B13 | Docs outside the README | block | three findings, all open questions: two functions nothing calls and one stale process sentence (list below) |
| releasing-§2.B14 | CurseForge page | owed | docs/curseforge.json exists. Owed after the bump (`/dev-copilot:wow-update-curseforge-project apply`) |
| releasing-§2.B15 | Test and sim data | block | no release bundle yet, so no ANALYSIS.md section to read (see B4). The re-look itself is done: docs/test-sim/2026-12-30/03_FIX_LIST.md has five rows, all fixed in cf23244, its one P1 row (TS-1) among them |
| releasing-§2.B16 | README check | block | shape, badges, links, slash parity and word budgets have no finding (247 lines; Usage 1296 words; counter rows below). Four content findings are open questions (list below) |
| releasing-§2.B17 | Audit deviations, Medium and above | pass | docs/audits/2026-12-30 against v2.153.1: four MUST rows, every one Low; none at Medium or above |
| releasing-§2.B18 | Debug coverage | block | docs/debug-coverage/2026-12-30 still covers the tree (`holds --step debug`: holds). One blocking row is open: DC-1, `DEBUG:unsafe:modules/Self.lua:step`. `modules/Self.lua:195` still counts the slots before the gate |
| releasing-§2.W1 | Older smoke debt | pass | `smoke.older_open` is empty |
| releasing-§2.W2 | Lesser bugs and enhancements | warn | no medium or low bug; three enhancements, all Retail work: #7, #8, #11 |
| releasing-§2.W3 | Screenshots older than the look | warn | newest under media/screenshots/ is of 2026-12-28; later commits change what a player sees (list below). Showcase: captured at 5133dee (2026-12-28), 31 UI commits since. Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots. |
| releasing-§2.W4 | Something for players changed | pass | `nothing_for_players` is false |
| releasing-§2.W5 | Seed lists | n/a | no docs/validate-seeds.md |
| releasing-§2.W6 | Low MUST deviations | warn | four rows not closed by B17's test: BW-018, BW-019, BW-020, BW-021. BW-021 is already right at HEAD (list below) |
| releasing-§2.W7 | Debug noise and small gaps | warn | nine open rows: one noisy, eight missing (list below). 183 lines in a normal session with the added steps, 100 in 100 unchanged passes, 51 in the report |

## B8: smoke rows with no result

All are new since 2.2.0-release and blank.

- WINDOW-19, `docs/smoke-tests.md:246`: Look up your target, on yourself
- PANEL-6, `docs/smoke-tests.md:1565`: the windows Tool window scale names
- TEST-25, `docs/smoke-tests.md:1984`: the date filters in test mode
- SIM-12, `docs/smoke-tests.md:2070`: the scan scenario played to its end
- PARTY-27, `docs/smoke-tests.md:2475`: no row for yourself in the party summary
- INSPECT-33, `docs/smoke-tests.md:2708`: your own character on History and its card
- INSPECT-34, `docs/smoke-tests.md:2715`: your card follows a gear, enchant or talent change
- INSPECT-35, `docs/smoke-tests.md:2722`: Rescan and Forget player on yourself
- HOOKS-8, `docs/smoke-tests.md:2952`: Better Who on your own frame's menu
- HOOKS-9, `docs/smoke-tests.md:2959`: the card opened by another addon
- UNITTIP-26, `docs/smoke-tests.md:3236`: the block in your own tooltip

## B11: hot-path files

All files changed since the tag were compared with it, the vendored ones too. No `OnUpdate` handler and no combat
event handler changed. One path did:

- `modules/UnitTip.lua`: `draw`, `gather` and `UnitTip.OnUnit`, which the game's tooltip runs for each player you point at (`modules/UnitTip.lua:547`). They now cover your own character, count hovers with no block and trace why there was none.
- `core/CompatTooltip.lua`: `Compat.TooltipPlayer`, read by the same fill, no longer leaves your own character out.

Looked at and not counted as hot: `modules/Self.lua` listens for the end of a fight, once a fight, to start a read it had put off;
`modules/ScanBar.lua` looks once a second while a card is open.

## B13: doc findings

- `core/SkinSetup.lua:58`: `NS.SkinPanelIgnored` has no caller. Question `DEAD:core/SkinSetup.lua:NS.SkinPanelIgnored`.
- `core/WidgetsSetup.lua:266`: `NS.FooterMetric` has no caller. Question `DEAD:core/WidgetsSetup.lua:NS.FooterMetric`.
- `docs/testing.md:117` and `docs/automated-tests/README.md:22` name bump-version as the judge of the release gate. Question `STD:docs/testing.md:evaluated by bump-version`.

Checked with no finding: the paths comments and live docs name, relative links, the case count (1344), the slash table, the suites
in docs/testing.md, the modules in the module map and the TOC.

## B16: README findings

- `README.md:190 (settings/PageRows.lua:674, modules/Card.lua:234)`: `README:Never delete rules`. Say in How Better Who works who the clean-up never deletes?
- `README.md:180 (modules/Capture.lua:29)`: `README:own faction only`. Say in How Better Who works that only your own faction is recorded?
- `README.md:161 (settings/Pages.lua:225)`: `README:purge and capital clean-up`. Mention the Data page's two clean-up buttons under History and Insights?
- `README.md:166 (core/SkinSetup.lua:24)`: `README:EllesmereUI look`. Mention under Skins and test mode that Better Who can take EllesmereUI's look?

Usage words: Getting started 187, The Search tab 193, Saved searches 179, Player cards 292, After a group 81, In the game's
tooltip 79, Guilds 79, History and Insights 94, Skins and test mode 88, configuration line 24, total 1296. Web links and images
were not fetched.

## W3: commits that change what a player sees

- 7d8e45f: cards say what was not scanned, with the Rescan bar
- b0541a6: your own character in the history and on a card
- 2f7fe7d: Better Who on your own frame's menu
- 3cc7e80: the strip that marks a sample export
- de914c2: the Tool window scale setting

## W6: Low deviations

- BW-018, `modules/UnitTip.lua:237`: profession icons cropped by hand
- BW-019, `modules/GuildsTab.lua:871` and `:1187`: typed arrows on two buttons
- BW-020, `BetterWho.toc:145`: no load-order comment
- BW-021: stale doc places. All four are right at HEAD (1e6619d), but that commit's subject does not start with the id, so the test does not count the row as closed. Nothing is left to do.

## W7: debug rows that do not block

- `modules/Self.lua:195`: `DEBUG:noise:modules/Self.lua:step`
- `modules/Self.lua:71`: `DEBUG:missing:modules/Self.lua:held`
- `modules/Inspect.lua:417`: `DEBUG:missing:modules/Inspect.lua:traceRead`
- `modules/Capture.lua:224`: `DEBUG:missing:modules/Capture.lua:FromWho`
- `modules/API.lua:28`: `DEBUG:missing:modules/API.lua:OpenCard`
- `modules/Store.lua:1339`: `DEBUG:missing:modules/Store.lua:Prune`
- `modules/Diagnostics.lua:37`: `DEBUG:missing:diagnostics:history size`
- `modules/Reads.lua:50`: `DEBUG:missing:modules/Reads.lua:SameWorld`
- `modules/ScanBar.lua:82`: `DEBUG:missing:modules/ScanBar.lua:Look`
