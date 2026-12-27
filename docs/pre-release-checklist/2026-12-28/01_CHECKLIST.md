# BetterWho: checklist, 2026-12-28

Standard v2.149.0, HEAD 5e6ef40 on master, after the bump, no release tag.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current default branch | pass | on master; porcelain empty; 0 behind after git fetch, 1 ahead (the CurseForge settings file, pushed with this record) |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | CLAUDE.md:57 v1.147.0 = newest tag v1.147.0; byte identity by the vendor-sync suite in B4 |
| releasing-§2.B3 | Standard reference current | pass | all three places present; docs/forever-quirks.md stamped v2.149.0, the current version |
| releasing-§2.B4 | Commit gate / four-suite battery | pass | docs/automated-tests/20261228-010019/manifest.json, run on 5fe51c6 for 2.2.0: all four suites pass, 1238 passed and 0 failed, budgets 44/44, complexity warnings 0, blindFiles 0. The commit gate on this tree: 1238 passed, 0 failed, 1 skipped; luacheck 0 / 0 in 190 files |
| releasing-§2.B5 | Interface number current | pass | BetterWho.toc `## Interface: 16001`, Forever only as the roster says; clients-§1 table 16001; README badge Forever-1.60.1 |
| releasing-§2.B6 | Quirks catalog current | pass | docs/forever-quirks.md stamped v2.149.0, its text unchanged; docs/midnight-quirks.md absent, as it should be |
| releasing-§2.B7 | Loads clean on each client | n/a | roster Clients is Forever; one client |
| releasing-§2.B8 | No smoke debt | pass (owner's word) | the helper reads 418 checks, 0 blocking: 411 ruled passed, 3 the owner reported passed on 2026-12-28 (SIM-4, SIM-5, UNITTIP-25), 4 retired |
| releasing-§2.B9 | No open critical or high bug | pass | gh issue list, bug + severity:critical and severity:high: both empty |
| releasing-§2.B10 | Schema upgrade test | n/a | no release tag |
| releasing-§2.B11 | Fresh capture for hot paths | n/a (owner waiver) | the owner waived it for this release, 2026-12-27. The hot path it covers: modules/UnitTip.lua:588 (the unit tooltip's fill); also modules/ModelView.lua:112 (an OnUpdate, set only while the gear picture is dragged) |
| releasing-§2.B12 | Version named everywhere | pass | 2.2.0 in BetterWho.toc:7, core/Namespace.lua:10 and the top row of the README Version History, dated 2026-12-28 |
| releasing-§2.B13 | No doc drift outside the README | pass | the first run's findings are fixed in dee007c; the refresh and the re-vendor changed their own docs with the code, and the full read was not run again for them. Limits below |
| releasing-§2.B14 | CurseForge page matches | pass | project 1909695 read back after the apply of 2026-12-28: name, slug, summary, license, source and description all `same`; docs/curseforge.json holds the rest. The project is new and waits for a CurseForge moderator's approval |
| releasing-§2.B15 | Test and sim data re-looked at | pass | docs/automated-tests/20261228-010019/ANALYSIS.md, Preview and simulation data: Refreshed |
| releasing-§2.B16 | README passes its check | pass, one item deferred | the wrong and missing lines are fixed in dee007c; Usage is 1237 words, largest sub-section 271. The Screenshots gallery is deferred by the owner, 2026-12-27 |
| releasing-§2.W1 | Older smoke debt | pass | none: with no tag every check is under B8 |
| releasing-§2.W2 | Lesser bugs and enhancements | warn | 0 medium or low bugs; 3 enhancements, all Retail: #11, #8, #7 |
| releasing-§2.W3 | Screenshots older than the look | n/a | no tag and no media/screenshots/; the missing gallery is noted under B16 |
| releasing-§2.W4 | Nothing for players changed | n/a | no tag to compare with |

## B8: what the rulings are

A ruling is the owner's word, not a run of the check. The Result lines say `ruled passed`, so the two stay apart. The rulings are
those of 2026-12-25 and 2026-12-27. SIM-4 and SIM-5 lost
theirs on 2026-12-28, because their steps now do more; the owner then reported both passed, and UNITTIP-25 with them. The 4 retired
checks went with the Retail client: CARD-6, CARD-10, HOOKS-3, UNITTIP-9.

## B13: limits of the read

Two reviewers read the topic pages in full against the code, and each finding was checked before it was applied. For the
long behavior paragraphs about the Search, Saved, History, Insights and Guilds tabs, the party summary, statistics and the
store, they compared constants, names and main functions, not every line.

Two exports have no caller, and are left alone as candidates: `NS.SkinPanelIgnored` (core/SkinSetup.lua:58) and
`NS.FooterMetric` (core/WidgetsSetup.lua:264).
