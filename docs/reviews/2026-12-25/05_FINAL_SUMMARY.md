# Final summary — review 2026-12-25

**Headline.** The whole-addon review found two bugs in how test mode's sample store meets the real one.
First, a player seen while test mode was on was saved with zone, guild and "seen by" ids that pointed into
the sample data. Once test mode ended, those fields read back wrong or blank. Second, a saved search run in
test mode that finished after test mode ended could stamp its results onto a real saved search. Both are
fixed and each has a test that was red before its fix. Lint and both client suites are green, and every
offline perf ceiling holds.

**Counts:** Critical fixed 0, High fixed 1 (F-001), Medium fixed 2 (F-002, F-003), Low fixed 1 (F-004).
Deferred: F-005 (`SetWhoToUi` never restored), which waits on its probe on both clients.

## Changes by theme

### A. A write lands in the root it was read against

- **What changed:** the record packs a sighting against the root it writes into. A saved run commits only to
  the list it started in.
- **Why it mattered:** test mode is a documented feature, and capture keeps running under it by design.
  Without the fix, a normal session in test mode corrupted the newest history rows and could overwrite a
  real saved search's last run.
- **Findings / changes:** F-001, F-002 / C-01, C-02.
- **Files:** `modules/Store.lua`, `modules/Saved.lua`.

### B. Tests that can go red

- **What changed:** `testsim_capture_fields_true` and `saved_run_root_crossing` were added, each with a
  `-- red under:` comment. The inventory was regenerated.
- **Why it mattered:** the old test-mode capture case asserted only that the person existed, so it could not
  see F-001.
- **Findings / changes:** F-003, F-004 / C-01, C-02.
- **Files:** `tests/test_testdata.lua`, `tests/test_saved.lua`, `docs/test-cases.md`, `README.md`.

## API / behavior changes

- No slash, setting or schema change. A saved run that crosses a test-mode edge now commits nothing, the same
  as a stopped run. `Store.Pack` keeps its public behavior.

## Saved-variable / migration notes

- None. Rows already corrupted by F-001 cannot be told apart, and they age out with the 30-day retention.
  Before this fix, test mode had shipped only to the owner's own client.

## Test and complexity movement

- Tests: 381 → 383 passed (1 skipped, unchanged), on both clients. `docs/test-cases.md` and the README badge
  moved in the same commits.
- Complexity: still 0 warnings and max CCN 15 at review time. The changes add one small local function
  (`pack`), and the next release's regeneration should confirm the figures.

## Known follow-ups

- F-005: restore the client's `/who` routing once the probe says which value to restore, on both clients.
- BetterWho vendors LibKa0s v1.141.0 while 20 roster addons are on v1.142.0. That is a re-vendor question, not
  a defect.
- The roster row is still deferred by the owner. Remind them before any release.

## Verification evidence

- Commits `6bddcb3` (BW-RVW-01), `e777d4a` (BW-RVW-02) and BW-RVW-03 (this bundle and the smoke rows) on
  `feat/2026-12-24-better-who`.
- `03_SMOKE_TESTS.md` sign-off table, still to be filled by the owner in client.

## Suggested PR text

> Review fixes (F-001..F-004): sightings captured while test mode is on are packed against the real store's
> lists, so their zone, guild and seen-by survive the end of test mode. A saved search's run commits only to
> the list it started in. Two new red-first cases, inventory 383, smoke TEST-6 and SAVED-7.
