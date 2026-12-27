# BetterWho: checklist, 2026-12-28

Standard v2.149.0, HEAD 98da027 on master, no release tag.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current default branch | pass | on master; porcelain empty (record left out); 0 ahead, 0 behind after git fetch |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | CLAUDE.md:57 v1.147.0 = newest tag v1.147.0; byte identity by the vendor-sync suite in B4 |
| releasing-§2.B3 | Standard reference current | pass | all three places present; docs/forever-quirks.md stamped v2.149.0, the current version |
| releasing-§2.B4 | Commit gate / four-suite battery | owed | decided by the bump's battery; the commit gate was green on this tree: 1238 passed, 0 failed, 1 skipped; luacheck 0 / 0 in 190 files; complexity 0 warnings |
| releasing-§2.B5 | Interface number current | pass | BetterWho.toc `## Interface: 16001`, Forever only as the roster says; clients-§1 table 16001; README badge Forever-1.60.1 |
| releasing-§2.B6 | Quirks catalog current | pass | docs/forever-quirks.md stamped v2.149.0, its text unchanged; docs/midnight-quirks.md absent, as it should be |
| releasing-§2.B7 | Loads clean on each client | n/a | roster Clients is Forever; one client |
| releasing-§2.B8 | No smoke debt | pass (owner's word) | the helper reads 418 checks, 0 blocking: 411 ruled passed, 3 the owner reported passed on 2026-12-28 (SIM-4, SIM-5, UNITTIP-25), 4 retired |
| releasing-§2.B9 | No open critical or high bug | pass | gh issue list, bug + severity:critical and severity:high: both empty |
| releasing-§2.B10 | Schema upgrade test | n/a | no release tag |
| releasing-§2.B11 | Fresh capture for hot paths | n/a (owner waiver) | the owner waived it for this release, 2026-12-27. The hot path it covers: modules/UnitTip.lua:588 (the unit tooltip's fill); also modules/ModelView.lua:112 (an OnUpdate, set only while the gear picture is dragged) |
| releasing-§2.B12 | Version named everywhere | owed | after the bump; TOC 0.1.0, README top row 0.1.0 "unreleased" |
| releasing-§2.B13 | No doc drift outside the README | pass | the first run's findings are fixed in dee007c; the refresh and the re-vendor changed their own docs with the code, and the full read was not run again for them. Limits below |
| releasing-§2.B14 | CurseForge page matches | owed | after the bump is merged and pushed; project 1909695 in BetterWho.toc. docs/curseforge.json does not exist yet and will be needed |
| releasing-§2.B15 | Test and sim data re-looked at | owed | the refresh ran today: docs/test-sim/2026-12-28/, commit fa35982. The bump records it in its ANALYSIS.md |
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
