# BetterWho: release checklist, 2027-01-02

HEAD eb81b082 on master. Moment: after-bump. Standard v2.154.0. Carried rows speak of the commit they were read at, and their lists are in the ready record: `git show edd3fc8e^:docs/pre-release-checklist/2027-01-02/01_CHECKLIST.md`.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current branch | pass | `git status --porcelain` empty; on master; HEAD and origin/master are both eb81b082 after `git fetch` |
| releasing-§2.B2 | Newest LibKa0s | pass | carried from the ready record of 2027-01-02: `CLAUDE.md:57` v1.152.0 = newest tag v1.152.0. The payload test passed in B4's commit gate |
| releasing-§2.B3 | Standard reference | pass | carried from the ready record of 2027-01-02: TOC line, README badge and CLAUDE.md section all present; docs/forever-quirks.md stamped v2.154.0, the current version |
| releasing-§2.B4 | Four-suite battery | pass | The gate on this tree, in a clone (edd3fc8e, the same tree as HEAD): Total: 0 warnings / 0 errors in 203 files; 1397 passed, 0 failed, 1 skipped, 1398 total (4 shards). The battery docs/automated-tests/20270102-022221 for 2.3.0 still covers it (`holds --step tests` prints `holds`) |
| releasing-§2.B5 | Interface numbers | pass | carried from the ready record of 2027-01-02: `BetterWho.toc` 16001 = the Forever number of clients-§1 and `forever=16001`, passed by the chain; the roster says Forever only, so there is no Retail number; README badge 1.60.1 matches |
| releasing-§2.B6 | Quirks catalog | pass | carried from the ready record of 2027-01-02: docs/forever-quirks.md present, v2.154.0; no docs/midnight-quirks.md, as a Forever-only addon should have |
| releasing-§2.B7 | Loads clean on each client | n/a | carried from the ready record of 2027-01-02: the roster's Clients value is Forever alone, so this dual-client check does not apply |
| releasing-§2.B8 | Smoke rows since the last release | pass | carried from the ready record of 2027-01-02: 68 checks new since 2.2.0-release, all cleared; the helper's blocking list is empty. CARD-75 and WINDOW-20, the two newest, carry the owner's word of 2027-01-02 |
| releasing-§2.B9 | Critical and high bugs | pass | `gh issue list --repo tusharsaxena/BetterWho --state open --label bug` with `severity:critical`, then `severity:high`: both list nothing |
| releasing-§2.B10 | Upgrade test for the changed schema | pass | carried from the ready record of 2027-01-02: schema 10 to 12 (`core/Database.lua:6`, steps `longerSightings` and `untangleStatistics`). `tests/test_database.lua:259` and `:267` start on a store stamped 10 and read the retention at its path (30 becomes 90, others stay); `:295` starts on one stamped 11 with First Aid stored with the Alchemy in it, and reads both figures after one run and after a second. They passed in B4's commit gate |
| releasing-§2.B11 | In-game capture for changed hot paths | block (waived by the owner 2027-01-01: "skip perf") | carried from the ready record of 2027-01-02: the unit tooltip's fill changed since the tag (list below), and docs/perf-analysis/ holds no capture. The waiver is in the attempt file, so this does not hold the release |
| releasing-§2.B12 | Version named everywhere | pass | `BetterWho.toc` and the README Version History top row (2027-01-02) say 2.3.0, and so does `core/Namespace.lua:11` |
| releasing-§2.B13 | Docs outside the README | pass | Only the files changed since the ready record were looked at, 5 of them: each change is the version number (and its release date), the README row. None misstates the code |
| releasing-§2.B14 | CurseForge page | pass | The live project, read on authors.curseforge.com after the last save, against master at eb81b082: all 19 fields `same` (`preview` false) |
| releasing-§2.B15 | Test and sim data | pass | carried from the ready record of 2027-01-02: the release bundle's ANALYSIS.md answers Refreshed; docs/test-sim/2027-01-02/03_FIX_LIST.md has no open row, so no P1 row is open |
| releasing-§2.B16 | README check | pass | carried from the ready record of 2027-01-02: No finding. The lines that name the two renamed tabs were read against the window. 256 lines, Usage 1391 words (cap 1500), no sub-section over 300 |
| releasing-§2.B17 | Audit deviations, Medium and above | pass | carried from the ready record of 2027-01-02: docs/audits/2026-12-31-2 against v2.154.0: two MUST rows, both Low; none at Medium or above |
| releasing-§2.B18 | Debug coverage | pass | carried from the ready record of 2027-01-02: docs/debug-coverage/2027-01-02 has no open row and covers the tree (`holds --step debug` prints holds) |
| releasing-§2.W1 | Older smoke debt | warn | carried from the ready record of 2027-01-02: 12 older checks are blank |
| releasing-§2.W2 | Lesser bugs and enhancements | warn | carried from the ready record of 2027-01-02: no medium or low bug; four enhancements: #7, #8 and #11 for Retail, and #12, a /who when another addon opens a card and from Rescan |
| releasing-§2.W3 | Screenshots older than the look | warn | carried from the ready record of 2027-01-02: newest under media/screenshots/ is of 2026-12-28; later commits change what a player sees (list below), the tabs' names among them. The owner ruled on 2027-01-02 that the pictures stay for now. Showcase: captured at 5133dee (2026-12-28), 61 UI commits since. Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots. |
| releasing-§2.W4 | Something for players changed | pass | carried from the ready record of 2027-01-02: `nothing_for_players` is false |
| releasing-§2.W5 | Seed lists | n/a | carried from the ready record of 2027-01-02: no docs/validate-seeds.md |
| releasing-§2.W6 | Low MUST deviations | warn | carried from the ready record of 2027-01-02: one open: BW-023, whose fix belongs to LibKa0s (below). BW-025 is closed by daf51ea |
| releasing-§2.W7 | Debug noise and small gaps | pass | carried from the ready record of 2027-01-02: no open row. 151 lines in a normal session (67 more in the added steps), 0 in 100 unchanged passes, 57 in the report |

## B13: the files changed since the ready record

- `BetterWho.toc`
- `README.md`
- `core/Namespace.lua`
- `docs/smoke-tests.md`
- `tests/wow_mock.lua`
