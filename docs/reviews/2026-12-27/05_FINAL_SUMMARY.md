# Better Who review, 2026-12-27: final summary

> **A draft for after the work.** Nothing here has been implemented. It assumes every change in `02_PROPOSED_CHANGES.md` was made and every check in `03_SMOKE_TESTS.md` passed. Fill in the parts marked *to fill* before using it.

## Headline

Lowering how long Better Who keeps history now always does what the player answered. Before, changing a second limit while the first question was still open could delete history after the player said No. Saved searches also keep their last-run figures when test mode is opened in the middle, and the code is back under the limits a release needs.

## Counts

Critical fixed: 1, High fixed: 0, Medium fixed: 3, Low fixed: 7 (one of them upstream). None deferred.

## Changes by theme

**A question carries its own record** (F-001, F-003; C-1, C-3)
- *What changed:* each retention question holds its own limit and values, and the tests' dialog closes and reopens as the game's does.
- *Why it mattered:* one shared record could be answered by the wrong question, and history went for good.
- *Files:* `settings/PageRows.lua`, `tests/wow_mock.lua`, `tests/test_settings.lua`

**Saved searches follow their own run** (F-002; C-2)
- *What changed:* a finished run is matched by the search, not by what is on show.
- *Why it mattered:* the last run and what changed since were lost without a word.
- *Files:* `modules/Saved.lua`, `tests/test_saved.lua`

**Under the complexity limit** (F-004; C-4)
- *What changed:* seven functions were split by what they decide.
- *Why it mattered:* the release was blocked, and opening the search builder was hard to change safely.
- *Files:* `modules/SearchBuilder.lua`, `modules/Guilds.lua`, `modules/SimScenario.lua`, `tests/test_testdata.lua`, `tests/test_tips.lua`

**One home for small helpers** (F-006, F-010; C-5)
- *What changed:* the start of the day, trimming and the scroll bar's width are each worked out in one place.
- *Why it mattered:* the start of the day was an hour off twice a year, in two copies.
- *Files:* a new `core/` file and its users in `modules/`

**Docs and the performance check** (F-005, F-007, F-008, F-009; C-6, C-7)
- *What changed:* the taint notes say what the typed `/who` does, and a busy machine no longer fails the prune check.
- *Files:* `docs/ARCHITECTURE.md`, `modules/WhoHook.lua`, `tests/perf_bigdata.lua`

**Upstream** (F-011; U-1): Better Who is on the collection's roster.

## Behavior changes

- Lowering a second limit while a question is open puts the first limit back.
- Lowering the same limit twice asks about the newest value, and Yes keeps it.
- No command, setting, default or message bus change.

## Saved data

No schema change and no migration. History already deleted cannot be brought back.

## Deprecated APIs

None found, none changed.

## Tests and complexity

| | Before | After |
|---|---|---|
| Cases in the inventory | 913 | 918 expected, *to fill* |
| Functions above CCN 15 | 7, highest 27 | 0, *to fill* |

`docs/test-cases.md` and the README badge move with the cases.

## Follow-ups

- `modules/Store.lua` is at 1,460 of 1,500 lines. The next feature there needs a split first.
- `docs/automated-tests/RESULTS.md` is refreshed by the release run.
- Two test files are partly invisible to the complexity tool: `test_modal.lua` and `test_unittip.lua`.

## Evidence

- Sign-off table in `03_SMOKE_TESTS.md`: *to fill*
- Commit range: *to fill*

## Suggested commit message

```
A shorter retention: each question keeps its own answer

Lowering a second limit while the first question was still up answered the
wrong one: the first limit stayed lowered, even after No, and the next prune
deleted the history past it. Each question now carries its own record.

Review 2026-12-27: F-001, F-003.

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01JV4dmJzbmFB423t3xGzeq1
```
