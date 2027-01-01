# BetterWho: release checklist, 2027-01-02

Last release: 2.2.0-release (2026-12-26), 127 commits since, merges included. HEAD e97119a6 on feat/2026-12-30-pre-release. Moment: check. Standard v2.154.0.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current branch | pass | `git status --porcelain` empty; after `git fetch`, `git rev-list --count HEAD..origin/master` prints 0; on feat/2026-12-30-pre-release |
| releasing-§2.B2 | Newest LibKa0s | pass | `CLAUDE.md:57` v1.152.0 = newest tag v1.152.0. The payload test passed in B4's commit gate |
| releasing-§2.B3 | Standard reference | pass | TOC line, README badge and CLAUDE.md section all present; docs/forever-quirks.md stamped v2.154.0, the current version |
| releasing-§2.B4 | Four-suite battery | pass | The gate at HEAD e97119a6, in a clone of that commit: Total: 0 warnings / 0 errors in 203 files; Forever 1392 passed, 0 failed, 1 skipped, 1393 total (4 shards). The battery, docs/automated-tests/20270101-111820 for 2.3.0, still covers the tree (`holds --step tests` prints `holds`): only documents changed since |
| releasing-§2.B5 | Interface numbers | pass | `BetterWho.toc` 16001 = the Forever number of clients-§1 and `forever=16001`, passed by the chain; the roster says Forever only, so there is no Retail number; README badge 1.60.1 matches |
| releasing-§2.B6 | Quirks catalog | pass | docs/forever-quirks.md present, v2.154.0; no docs/midnight-quirks.md, as a Forever-only addon should have |
| releasing-§2.B7 | Loads clean on each client | n/a | the roster's Clients value is Forever alone, so this dual-client check does not apply |
| releasing-§2.B8 | Smoke rows since the last release | pass | 66 checks new since 2.2.0-release, all cleared; the helper's blocking list is empty. ff7a975 filled the last 39 with the owner's word of 2027-01-01 |
| releasing-§2.B9 | Critical and high bugs | pass | `gh issue list` with bug and severity:critical, then severity:high: both empty |
| releasing-§2.B10 | Upgrade test for the changed schema | pass | schema 10 to 11 (`core/Database.lua:6`, step `longerSightings`). `tests/test_database.lua:259` and `:267` start the addon on a store stamped 10, run the migration and read the value at its path (30 becomes 90, others stay); they passed in B4's commit gate |
| releasing-§2.B11 | In-game capture for changed hot paths | block (waived by the owner 2027-01-01: "skip perf") | the unit tooltip's fill changed since the tag (list below), and docs/perf-analysis/ holds no capture. The waiver is in the attempt file, so this does not hold the release |
| releasing-§2.B12 | Version named everywhere | owed | read after the bump; TOC and README are at 2.2.0 now |
| releasing-§2.B13 | Docs outside the README | pass | The sync-docs analysis was run over the whole addon again on 2027-01-02. What it found wrong in the live docs is fixed in the commits named below the table |
| releasing-§2.B14 | CurseForge page | owed | docs/curseforge.json exists. Owed after the bump (`/dev-copilot:wow-update-curseforge-project apply`) |
| releasing-§2.B15 | Test and sim data | pass | the release bundle's ANALYSIS.md answers Current; docs/test-sim/2027-01-01/03_FIX_LIST.md has no row, so no P1 row is open |
| releasing-§2.B16 | README check | pass | No finding. Its changed lines were read against the code. 256 lines, Usage 1391 words (cap 1500), no sub-section over 300 |
| releasing-§2.B17 | Audit deviations, Medium and above | pass | docs/audits/2026-12-31-2 against v2.154.0: two MUST rows, both Low; none at Medium or above |
| releasing-§2.B18 | Debug coverage | pass | docs/debug-coverage/2027-01-01 has no open row and still covers the tree (`holds --step debug` printed holds) |
| releasing-§2.W1 | Older smoke debt | warn | 12 older checks are blank |
| releasing-§2.W2 | Lesser bugs and enhancements | warn | no medium or low bug; four enhancements: #7, #8 and #11 for Retail, and #12, a /who when another addon opens a card and from Rescan |
| releasing-§2.W3 | Screenshots older than the look | warn | newest under media/screenshots/ is of 2026-12-28; later commits change what a player sees (list below). Showcase: captured at 5133dee (2026-12-28), 59 UI commits since. Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots. |
| releasing-§2.W4 | Something for players changed | pass | `nothing_for_players` is false |
| releasing-§2.W5 | Seed lists | n/a | no docs/validate-seeds.md |
| releasing-§2.W6 | Low MUST deviations | warn | one open: BW-023, whose fix belongs to LibKa0s (below). BW-025 is closed by daf51ea |
| releasing-§2.W7 | Debug noise and small gaps | pass | no open row. 151 lines in a normal session (67 more in the added steps), 0 in 100 unchanged passes, 57 in the report |

## What changed since the last record (2027-01-01, at e85c87ef)

Only documents. Every row but B1, B4, B13 and B16 is carried, and the facts behind them were read again for this record.

- e97119a Docs: last sync before 2.3.0 (the tooltip covers your own character, Tool window scale)

## The last docs sync

- docs/scope.md, docs/taint.md and docs/module-map.md said the tooltip block is for another player. Your own character gets one too (modules/UnitTip.lua:2).
- README.md did not name Tool window scale (settings/General.lua:137).
- Note, not drift: no doc names the test helper tests/degraded_env.lua.

# The lists of the last record, carried

Where these name a count, a line or a HEAD, they speak of e85c87ef.

## B11: hot-path files

The diff since the tag was read for frame updates, combat events and tooltip fills, the vendored files too. No `OnUpdate` handler
changed. One path did:

- `modules/UnitTip.lua`: `draw`, `gather` and `UnitTip.OnUnit`, which the game's tooltip runs for each player you point at (`modules/UnitTip.lua:548`). They now cover your own character, count hovers with no block, trace why there was none and draw the profession icons through the library.
- `core/CompatTooltip.lua`: `Compat.TooltipPlayer`, read by the same fill, no longer leaves your own character out.

Looked at and not counted as hot: `modules/Self.lua` listens for the end of a fight, once a fight, to start a read it had put off;
`modules/ScanBar.lua` looks once a second while a card is open.

## B16: README words

Getting started 187, The Search tab 193, Saved searches 179, Player cards 298, After a group 81, In the game's tooltip 79, Guilds 79,
History and Insights 146, Skins and test mode 102, configuration line 24 (`README.md:177`), total 1368. Web links and images were not
fetched.

## B17: a row a commit closed

- BW-025: daf51ea corrects five notes, 17d9c7a had added the sixth. Read at HEAD: `BetterWho.toc:107`, `:178`, `:181`, `:296`, `:301` and `:322` all say LOAD-BEARING.

## W3: commits that change what a player sees

- 7d8e45f: cards say what was not scanned, with the Rescan bar
- b0541a6, 2f7fe7d: your own character in the history, and Better Who on your own frame's menu
- 4509414, 84d51c6, 2042ae7: the note and tag boxes with their Save buttons, and the footer's count
- 062a506: arrows on two Guilds buttons
- 2bec845, bfd4e7d, 5d060af, d451734, 58e7cdd: settings pages moved or reworded
- 3757248: a larger sample raid in test mode
- de914c2: the Tool window scale setting

## W6: Low deviations

- BW-023, `libs/LibKa0s/WidgetsSaveBox.lua:158` and `libs/LibKa0s/WidgetsSearchBox.lua:324`: two library text boxes leave a short timer running when the addon is turned off. It does nothing when it fires. The addon has nothing to fix; the newest audit says LibKa0s has no issue for it.
