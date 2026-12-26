# Party summary, ratings and the unit tooltip: design and plan

**Goal:** BetterWho#6 (party summary) and BetterWho#5 (unit tooltip), looking like
`../specs/2026-12-26-party-summary-mockups.html`.
**Resume:** read the ledger, `git log --oneline origin/master..`, then start the first row not `done`.
Work happens in `GIT/#Worktrees/BetterWho-party` on `feat/2026-12-26-party-summary`; a lane has its own
worktree `GIT/#Worktrees/BetterWho-party-<lane>` on `party/<lane>`, merged back here and removed. The main
checkout is the live game folder: never touch it. No merge to `master` without the owner's word.

## Global constraints

- Gate per commit, on both clients: the suite 0 failed (`--jobs 4` is the same run, split), luacheck 0/0.
- Test first. No `.lua` over 1500 lines (`modules/Store.lua` is at 1493: new store code goes in its own file),
  no new function above CCN 15 (`lizard`). CRLF files.
- Strings through `L[...]` and `locales/enUS.lua`; colors through skin tokens; every client call through `NS.Compat`.
- Never edit `libs/` or `tests/_kit/`. Never bump the version. New smoke rows keep their Result blank.
- A secret value is never compared, stored or used as a key. No real player names in tests, samples or docs.

## Owner's answers (2026-12-26)

1. The summary opens when the client says the run is complete, else on leaving the instance after a boss kill,
   else when the group ends. One popup per group, never in combat.
2. Dungeons, raids, open-world parties and battlegrounds are all on by default, each with a switch.
3. One rating of 1 to 5 stars per player, like the note.
4. A Tank, Healer or DPS tag once per role. Source: the assigned role, else the inspected talents when they
   settle it, else none.
5. The window opens by itself, or a small notice opens it: a setting, the window by default.
6. Tooltip: rating, tags, note, groups together, last seen, gear and talents, all on by default.
7. Tooltip always, in combat too, by default.
8. Mockups approved before anything is built.

## Builder's calls

- A group shorter than 2 minutes (a setting) asks nothing. Someone who left early is listed when they were in the
  group that long.
- Unrated players first, then rated ones, each by name. Edits save at once; there is no submit.
- `/bwho party` reopens the last summary of the session.
- A rating counts as the owner's own words, as a note does: Purge and the prune keep it.
- A role tag the owner removed is not added again. A role tag alone keeps nobody from the prune or Purge.
- The tooltip block needs a person known before this encounter: grouped, inspected, rated, tagged, noted, or
  last seen before the current sighting. It reads one stored person by GUID or name and never writes.
- An unreadable (secret) name and GUID means no block, never an error.
- History gains a Rating column and filter. The card and the popup carry the stars in the header.
- Test mode and the simulator show a sample summary and a sample tooltip block.

## To prove in the game (new probes)

- WoW Forever: does `TooltipDataProcessor` answer for units (else the tooltip's own unit script), what
  `UnitGroupRolesAssigned` says, and which event marks a finished run.

## Ledger

| # | Item | Status |
|---|---|---|
| B0 | Issue #4 closed, questions answered, worktree, mockups, this plan | done |
| B1 | Owner approves the mockups | done |
| L1 | Store: ratings, automatic tags, stars, defaults, `GROUP_SYNCED`, Compat reads (role, instance kind) | done |
| L2 | Party summary window, notice, triggers, `/bwho party` | done |
| L3 | Unit tooltip block | done |
| L4 | Stars on both cards, History column and filter | done |
| L5 | Settings pages, test mode and simulator samples, diagnostics counts | done |
| M1 | Docs, probes, smoke rows, perf scenarios on both clients | doing |
| R1 | Adversarial review by workflow, fixes | doing |
| G1 | Owner's go-ahead, merge, clean-up, close #5 and #6 | todo |
