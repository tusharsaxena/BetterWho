# Better Who review, 2026-12-27: findings

**Verdict:** blocking issue. One: the question asked before a shorter retention can be answered No and history is still deleted (F-001).

**Scope:** `all`, the whole repository at `a8852d0` on `master`, Retail and WoW Forever. Vendored code (`libs/`, `tests/_kit/`) was compared with its tag, not reviewed line by line. `docs/audits/2026-12-27/` was left out: another agent was writing it.

**Not read in full:** the last part of `modules/CardView.lua` and most of `modules/CardSections.lua`, the last part of `modules/GuildsTab.lua`, `FilterBar.lua` and `core/SkinSetup.lua`, the middle of `modules/SearchBuilder.lua`, `modules/LetterMenu.lua` and `defaults/Statistics.lua`. The suites cover them; this review makes no claim about them.

## Measurement run

Run today on a clone of `a8852d0` in a scratch directory. The suites, `luacheck` and `lizard` went through `~/.claude/dev-copilot/bin/ka0s-bounded`.

| Suite | Result | Command |
|---|---|---|
| Tests, Retail | **pass**: 912 passed, 0 failed, 2 skipped, 914 total | `lua tests/run.lua` |
| Tests, Forever | **pass**: 912 passed, 0 failed, 1 skipped, 913 total | `KA0S_KIT_CLIENT=forever lua tests/run.lua` |
| Lint | **pass**: 0 warnings, 0 errors, 158 files | `luacheck .` |
| Inventory | **pass**: 913 cases, no difference from `docs/test-cases.md` (CR stripped) | `lua tests/run.lua --list` |
| Perf, Retail | **pass**: 26 budget checks, 0 over | `lua tests/perf.lua` |
| Perf, Forever | **1 over, then 0 over**: 160 steps against 155 in the first run, 115 in the second (F-005) | `KA0S_KIT_CLIENT=forever lua tests/perf.lua` |
| Complexity (sighted) | **fail**: 7 functions above CCN 15, highest 27; 5,120 functions, average 2.8; 2 blind files (F-004) | `bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` |
| Vendor sync | **pass**: `tests/_kit` identical to LibKa0s v1.143.0; no file in `libs/LibKa0s` differs from the tag, only pruned files are absent | `diff -rq` against `git archive v1.143.0` |
| `make test` | not applicable: no Makefile | |
| Cross-addon | **pass** for Better Who, see below | run from the folder holding the siblings |

Skips: `compat_trees` runs on Forever only. The diagnostics opt-out contract does not apply to this addon, on either client.

**Cross-addon, four classes.** Slash roots: the 21 roster addons register 40 with no duplicate, and none is `/bwho`, `/betterwho` or `/bw`. Library minors: Better Who's 30 match Aura Master's. Library bytes: Better Who's files match those of six siblings sampled (Aura Master, KickCD, Character Ledger, TradeCraft, Search Master, Multi Meters). `## Interface:` is `120107, 16001`, as for the other two-client addons. The roster has no row for Better Who, so its roots were checked by hand (F-011).

**Committed artifact that disagrees.** `docs/automated-tests/RESULTS.md` describes `de33fdb`, 210 commits back: 381 cases, 2,578 functions, highest CCN 15. Today it is 913, 5,120 and 27. It is regenerated at release, so this is stale and not a defect.

**Size.** Of 158 authored Lua files (`git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)'`), none is over 1,500 lines. `modules/Store.lua` is the closest at 1,460.

## The review of 2026-12-25

| Then | Now |
|---|---|
| F-001 real sighting packed against the sample lists | **Fixed**; `testsim_capture_fields_true` reads the record back |
| F-002 saved run stamps another search | **Fixed** by the root check; the serial check beside it causes today's F-002 |
| F-003 a test that could not see F-001 | **Fixed** by the same new case |
| F-004 inventory behind by one header | **Fixed** |
| F-005 `SetWhoToUi(true)` never restored | **Fixed** (`WhoRunner` release, `Compat.RestoreWhoToUi`) |

## Critical

### F-001: answering the shorter-retention question can still delete history `[correctness]`

- **Where:** `settings/PageRows.lua:208-209`, with `:142`, `:161-163`, `:167-183`
  > `pending = { path = path, value = value, old = old }`
  > `StaticPopup_Show("BETTERWHO_SHORTEN", retentionLabel(path), tostring(value))`
- **Problem:** there is one `pending` record for every question. When a second retention value is lowered while the first question is still up, Blizzard's `StaticPopup_Show` hides the visible dialog first. Its `OnHide` runs `PR.DeclineShorten`, which by then finds the *new* record, puts the new value back and clears `pending`.
- **Impact:** three wrong outcomes:
  1. **Two different limits.** Lower *Keep people for* from 365 to 30, then *Maximum sightings per person* from 50 to 10. The dialog asks about the second. Yes or No, the second goes back to 50 and the first stays at 30, unconfirmed. The next prune deletes what is past it.
  2. **The same limit twice.** Lower it to 30, then to 20, and press Yes. It goes back to 50 with no message.
  3. **Data page Defaults with the question still up.** `pending` survives the bulk write (`:202-206`), so a later No writes the old value over the default. Traced, not run.
- **Evidence:** reproduced today on both client profiles, with a dialog stand-in that hides on reuse as the client does (`Blizzard_StaticPopup/StaticPopup.lua:297-311, 384-387, 652-653`, `Gethe/wow-ui-source`, branch `live`). A person last seen 100 days ago is kept at 365 days. After the two changes, **No**, and one prune, the person is gone.
- **Reachability:** any player on Data > History, on either client with default settings, who lowers a second limit before answering the first question. The settings page stays usable while the dialog is up.
- **Severity note:** Critical because it is permanent data loss on a normal install after the player said No. The trigger is narrow, and people with a rating, a note or a typed tag are not deleted.
- **Coverage:** the suite covers this path and is asleep over it (F-003).

## Medium

### F-002: a saved search that spans a visit to test mode records nothing `[correctness]`

- **Where:** `modules/Saved.lua:558` and `:572`; `modules/WhoRunner.lua:209`
  > `if st.serial ~= p.serial or st.stopped then return end`
  > `serial = serial + 1`
- **Problem:** `serial` also goes up when test mode's sample search is laid over the real one and when it is lifted. A run that finishes after test mode is off again therefore fails the check, although the search and the history are the ones it began with. `State().run` counts the runner's own searches only.
- **Impact:** the search finishes and shows its results, but *Last run*, *Found* and the new, gone and leveled-up figures are not updated, with no message. The next run compares against an older one.
- **Evidence:** reproduced today on both profiles: 1 found, `lastRun` still nil.
- **Reachability:** a player who turns test mode on and off while a saved search waits for a reply or for Continue.

### F-003: the suite's dialog stand-in cannot show F-001 `[tests]`

- **Where:** `tests/wow_mock.lua:18`, `tests/test_settings.lua:313-335`
  > `M.StaticPopup_Show = function(name) M.__popups[#M.__popups + 1] = name end`
- **Problem:** the stand-in only notes the name. It has no visible dialog, no hide on reuse and no `data`. The retention case calls `popup.OnHide()` and `popup.OnAccept()` itself, one question at a time.
- **Impact:** any fault in how a dialog is reused or closed passes. The case reads as cover for the confirmation that protects the player's history.
- **Reachability:** the test suite only. The shipped fault is F-001.

### F-004: seven functions are above CCN 15, which blocks the release tag `[complexity]`

| CCN | Function | Where |
|---|---|---|
| 27 | `B.Open` | `modules/SearchBuilder.lua:661` |
| 17 | `P.InspectTalentSource` | `modules/SimScenario.lua:255` |
| 17 | `countMember` | `modules/Guilds.lua:220` |
| 19 | anonymous case | `tests/test_testdata.lua:148` |
| 17 | anonymous case | `tests/test_testdata.lua:213` |
| 16 | `tallySample` | `tests/test_testdata.lua:35` |
| 17 | `nameOf` | `tests/test_tips.lua:82` |

- **Problem:** `docs/testing.md:99` gates the tag on "zero functions above CCN 15". The last recorded run had none, so all seven came in the 210 commits since.
- **Impact:** the release is refused until they are down. `B.Open` picks a search, sets up the window's state, handles Escape and paints, all in one function.
- **Also:** two files are partly invisible to the tool, `tests/test_modal.lua` (46 of 47 functions listed) and `tests/test_unittip.lua` (79 of 81), so the count is a floor.
- **Reachability:** maintainers, at release. No runtime effect. It does not gate a commit.

## Low

### F-005: one performance ceiling depends on how busy the machine is `[perf]` `[tests]`

- **Where:** `tests/perf_bigdata.lua:99`: `pruneCap       = { bytes = 88500, api = 3, steps = 155 },`
- **Problem:** a prune step ends on a clock, so the step count follows machine speed. The same code took 96 steps (Retail), 160 (Forever, beside other suites) and 115 (Forever, again).
- **Impact:** `tests/perf.lua` exits 1 on unchanged code, and the tag is gated on that suite. The file's own note (`:43-45`) says such counts only catch a runaway.
- **Reachability:** maintainers running the suite on a loaded machine.

### F-006: "today" starts an hour off on the two clock-change days `[correctness]`

- **Where:** `modules/SearchTab.lua:218-222`, `modules/HistoryView.lua:329-333`
  > `d.hour, d.min, d.sec = 0, 0, 0`
- **Problem:** `d.isdst` keeps the current hour's value. `modules/Insights.lua:287` clears it.
- **Impact:** in New York the day starts at 01:00 on 1 November 2026 and at 23:00 the evening before on 8 March 2026 (run today). History's *Today* filter and the *New to you* mark are wrong for sightings in that hour.
- **Reachability:** players in a zone with daylight saving time, two days a year.

### F-007: the architecture page misstates the typed `/who` `[docs]`

- **Where:** `docs/ARCHITECTURE.md:121-122`: "passing straight to Blizzard's handler when *Replace /who output* is off"
- **Problem:** `modules/WhoHook.lua:104-114` never calls Blizzard's handler. It sends the query itself, on purpose, so that no Blizzard Lua runs tainted.
- **Impact:** this is the page's taint notes. A maintainer could "restore" the call the code avoids.
- **Reachability:** documentation text, no runtime effect.

### F-008: the architecture page says only one frozen folder exists `[docs]`

- **Where:** `docs/ARCHITECTURE.md:209-210`: "Only `docs/automated-tests/<run>/` exists today."
- **Problem:** `docs/reviews/`, `docs/revendor/`, `docs/perf-analysis/` and `docs/superpowers/` exist too.
- **Reachability:** documentation text.

### F-009: a doc comment sits on the wrong declaration `[naming]`

- **Where:** `modules/WhoHook.lua:75-79`
- **Problem:** the comment and `--- @return boolean` describe `Hook.Sync` (`:81`) but stand above `local wrap`.
- **Reachability:** a comment.

### F-010: small helpers are copied between modules `[design]`

- **Where:** `barInset` in `GuildsTab.lua:374`, `HistoryTab.lua:451`, `ModalList.lua:22`, `SearchStart.lua:59` and `SearchTab.lua:836`; `trim` in `Card.lua:42`, `CardView.lua:81`, `Saved.lua:74`, `SearchBuilder.lua:60` and `SearchTab.lua:505` (all in `modules/`). Counted with `git grep -n 'local function <name>' -- '*.lua' ':!libs' ':!tests'`.
- **Problem:** five copies of each, with the same meaning and no per-caller variation. `dayStart` has two, and both carry F-006.
- **Impact:** a fix has to be made in each copy, as `dayStart` shows.
- **Reachability:** maintainers only.

## Upstream

### F-011: the collection's roster has no row for Better Who `[upstream]` `[cross-addon]`

- **Owner:** WowAddonStandards, `standards/ADDONS.md`, *In-scope addons*, read at `a369c5c`. Repositories involved: WowAddonStandards and BetterWho.
- **Problem:** this repo's `CLAUDE.md` cites a roster entry ("roster Clients `Retail · Forever`, clients-§2"). The roster lists 21 addons and Better Who is not one of them.
- **Impact:** checks that take their list from the roster, the slash-root pass among them, skip this addon. **Severity: Low.**
- **Reachability:** maintainers and tools. It cannot be fixed in this repo.

## Not verified: needs the game

These were not traced to a defect and are not counted. They are steps in `03_SMOKE_TESTS.md`.

- Whether a lowered limit is kept when the player reloads with F-001's question still up.
- `GameTooltip:RefreshData` called by the addon with *Only while holding* set, in combat (`core/CompatTooltip.lua`).
- Whether a login inside a group can read `IsInGroup()` as false at first and so count the same group twice (`modules/Groups.lua:106`).
- Whether opening a whisper from the card taints the chat box.
