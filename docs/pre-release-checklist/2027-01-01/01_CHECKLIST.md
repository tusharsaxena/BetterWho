# BetterWho: checklist, 2027-01-01

Moment: check. Standard v2.154.0. HEAD b1d689c on feat/2026-12-30-pre-release.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current branch | pass | `git status --porcelain` empty; `git rev-list --count HEAD..origin/master` printed 0 after a fetch; on feat/2026-12-30-pre-release |
| releasing-§2.B2 | Newest LibKa0s | pass | `CLAUDE.md:57` v1.152.0 = newest tag v1.152.0; the payload test passes in the commit gate |
| releasing-§2.B3 | Standard reference | pass | TOC line, README badge and CLAUDE.md section all present; docs/forever-quirks.md stamped v2.154.0, the current version |
| releasing-§2.B4 | Four-suite battery | pass | Commit gate at HEAD green: 1392 passed, 0 failed, 1 skipped; luacheck 0 warnings / 0 errors in 203 files. Release bundle docs/automated-tests/20270101-111820 names 2.3.0: lint, tests, perf and complexity pass, 0 functions above CCN 15, blindFiles 0, crashedFiles 0; `holds --step tests --version 2.3.0` printed holds |
| releasing-§2.B5 | Interface numbers | pass | `BetterWho.toc` 16001 = the Forever number of clients-§1 and `forever=16001`, passed by the chain; the roster says Forever only, so there is no Retail number; README badge 1.60.1 matches |
| releasing-§2.B6 | Quirks catalog | pass | docs/forever-quirks.md present, v2.154.0; no docs/midnight-quirks.md, as a Forever-only addon should have |
| releasing-§2.B7 | Loads clean on each client | n/a | the roster's Clients value is Forever alone, so this dual-client check does not apply |
| releasing-§2.B8 | Smoke rows since the last release | block | 66 checks new since 2.2.0-release: 27 cleared, 39 blank (listed below) |
| releasing-§2.B9 | Critical and high bugs | pass | `gh issue list` with bug and severity:critical, then severity:high: both empty |
| releasing-§2.B10 | Upgrade test for the changed schema | pass | schema 10 to 11 (`core/Database.lua:6`, step `longerSightings`). `tests/test_database.lua:259` and `:267` start the addon on a store stamped 10, run the migration and read the value at its path (30 becomes 90, others stay); they pass in the gate |
| releasing-§2.B11 | In-game capture for changed hot paths | block | the unit tooltip's fill changed since the tag (list below), and docs/perf-analysis/ holds no capture. No waiver in the attempt file; the last one ended with 2.2.0 |
| releasing-§2.B12 | Version named everywhere | owed | read after the bump; TOC and README are at 2.2.0 now |
| releasing-§2.B13 | Docs outside the README | pass | no finding. `holds --step docs` printed holds, and only the test record changed after that sync. Checked again: paths and line numbers in comments and live docs, relative links, the documentation and module maps, docs/testing.md's suites, unused functions, the files of 1000 lines and more |
| releasing-§2.B14 | CurseForge page | owed | docs/curseforge.json exists. Owed after the bump (`/dev-copilot:wow-update-curseforge-project apply`) |
| releasing-§2.B15 | Test and sim data | pass | the release bundle's ANALYSIS.md answers Current; docs/test-sim/2027-01-01/03_FIX_LIST.md has no row, so no P1 row is open |
| releasing-§2.B16 | README check | pass | no finding: 255 lines; Usage 1368 words of 1500, largest part 298 of 300 (counter rows below); badges, order, links, slash parity and fixed text read against documentation-§1 |
| releasing-§2.B17 | Audit deviations, Medium and above | pass | docs/audits/2026-12-31-2 against v2.154.0: two MUST rows, both Low; none at Medium or above |
| releasing-§2.B18 | Debug coverage | pass | docs/debug-coverage/2027-01-01 has no open row and still covers the tree (`holds --step debug` printed holds) |
| releasing-§2.W1 | Older smoke debt | warn | 12 older checks are blank (listed below) |
| releasing-§2.W2 | Lesser bugs and enhancements | warn | no medium or low bug; three enhancements, all Retail work: #7, #8, #11 |
| releasing-§2.W3 | Screenshots older than the look | warn | newest under media/screenshots/ is of 2026-12-28; later commits change what a player sees (list below). Showcase: captured at 5133dee (2026-12-28), 59 UI commits since. Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots. |
| releasing-§2.W4 | Something for players changed | pass | `nothing_for_players` is false |
| releasing-§2.W5 | Seed lists | n/a | no docs/validate-seeds.md |
| releasing-§2.W6 | Low MUST deviations | warn | one open: BW-023, whose fix belongs to LibKa0s (below). BW-025 is closed by daf51ea |
| releasing-§2.W7 | Debug noise and small gaps | pass | no open row. 151 lines in a normal session (67 more in the added steps), 0 in 100 unchanged passes, 57 in the report |

## B8: smoke rows with no result

All are new since 2.2.0-release and blank.

- WINDOW-19, `docs/smoke-tests.md:246`: Look up your target, on yourself
- CARD-71, `docs/smoke-tests.md:999`: the + tag box: Save, Enter and the tones
- CARD-72, `docs/smoke-tests.md:1006`: one player in two cards at once, note and tag not saved yet
- CARD-73, `docs/smoke-tests.md:1013`: unsaved text follows its player, and goes with a reload
- CARD-74, `docs/smoke-tests.md:1020`: your skills on your own card, as they are now
- GLD-11, `docs/smoke-tests.md:1391`: the two Guilds buttons with their arrows
- PANEL-6, `docs/smoke-tests.md:1607`: the windows Tool window scale names
- PANEL-7, `docs/smoke-tests.md:1614`: Master scale and Master opacity on every open window
- PANEL-8, `docs/smoke-tests.md:1621`: the tooltips of Master scale, Master opacity and Reset position
- SETTINGS-35, `docs/smoke-tests.md:1868`: Add a zone is a plain settings box
- SETTINGS-36, `docs/smoke-tests.md:1875`: Recruit message is a plain settings box
- SETTINGS-37, `docs/smoke-tests.md:1882`: Recruit message follows a profile change
- SETTINGS-38, `docs/smoke-tests.md:1889`: the old Hooks rows on Card > Opening the card
- SETTINGS-39, `docs/smoke-tests.md:1896`: Shortest group says what 0 means
- SETTINGS-40, `docs/smoke-tests.md:1903`: the Tooltip page's second section and Show rating
- SETTINGS-41, `docs/smoke-tests.md:1910`: the words of Data > History
- TEST-25, `docs/smoke-tests.md:2089`: the date filters in test mode
- TEST-26, `docs/smoke-tests.md:2096`: the sample raid's tags and long note
- SIM-12, `docs/smoke-tests.md:2182`: the scan scenario played to its end
- PARTY-27, `docs/smoke-tests.md:2587`: no row for yourself in the party summary
- PARTY-28, `docs/smoke-tests.md:2594`: Close keeps unsaved text
- PARTY-29, `docs/smoke-tests.md:2601`: no row moves while the summary is open
- PARTY-30, `docs/smoke-tests.md:2608`: Escape, Enter and Save in the summary's boxes
- PARTY-31, `docs/smoke-tests.md:2615`: the footer counts people not saved yet
- PARTY-32, `docs/smoke-tests.md:2622`: unsaved boxes in every skin
- PARTY-33, `docs/smoke-tests.md:2629`: a note typed in test mode goes with it
- PARTY-34, `docs/smoke-tests.md:2636`: the small notice can be dragged
- INSPECT-33, `docs/smoke-tests.md:2869`: your own character on History and its card
- INSPECT-34, `docs/smoke-tests.md:2876`: your card follows a gear, enchant or talent change
- INSPECT-35, `docs/smoke-tests.md:2883`: Rescan and Forget player on yourself
- POPUP-20, `docs/smoke-tests.md:3062`: the full card keeps an unsaved note
- HOOKS-8, `docs/smoke-tests.md:3120`: Better Who on your own frame's menu
- HOOKS-9, `docs/smoke-tests.md:3127`: the card opened by another addon
- UNITTIP-26, `docs/smoke-tests.md:3404`: the block in your own tooltip
- DIAG-13, `docs/smoke-tests.md:3497`: the log on reads of your own character
- DIAG-14, `docs/smoke-tests.md:3504`: the log on inspects and refusals
- DIAG-15, `docs/smoke-tests.md:3511`: the log on a prune, and the history's size in the report
- DIAG-16, `docs/smoke-tests.md:3518`: unsaved text in the report
- DIAG-17, `docs/smoke-tests.md:3525`: the log on your own skills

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

## W1: older smoke rows with no result

These checks are older than 2.2.0, and their results are blank at HEAD.

- CARD-2, `docs/smoke-tests.md:516`: write and remove a note and tags
- SETTINGS-1, `docs/smoke-tests.md:1630`: the settings sidebar
- TEST-10, `docs/smoke-tests.md:1984`: a note typed before test mode
- TEST-17, `docs/smoke-tests.md:2033`: the sample party summary
- PARTY-10, `docs/smoke-tests.md:2468`: rate, tag and note in a summary
- PARTY-11, `docs/smoke-tests.md:2475`: a note kept while you scroll
- PARTY-23, `docs/smoke-tests.md:2559`: a half-typed tag kept while you scroll
- PARTY-24, `docs/smoke-tests.md:2566`: a tag typed in a summary of two, and Escape
- PARTY-26, `docs/smoke-tests.md:2580`: the notice and test mode
- POPUP-7, `docs/smoke-tests.md:2971`: a note in the full card, and another player
- TIP-4, `docs/smoke-tests.md:3157`: every tooltip on the cards
- TIP-6, `docs/smoke-tests.md:3171`: every tooltip in the party summary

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
