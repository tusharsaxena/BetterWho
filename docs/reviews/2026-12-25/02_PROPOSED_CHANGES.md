# Proposed changes — review 2026-12-25

Standard: v2.138.0, read from `WowAddonStandards@d95e280` (`origin/master`; local object store, matched by
`git ls-remote`). Every change below stays inside it.

## HLD

**Theme A: a write lands in the root it was read against.** Test mode lays a sample root over the store and
swaps the saved-search list with it. Two writers did not pin the root they began on: the record's packing
(F-001) and a saved run's commit (F-002). The fix pins the root at the start of the operation, rather than
asking `root()` again at the end.

- Rejected: stopping capture while test mode is on. Spec and TEST-5 say what Better Who sees in test mode is
  still recorded (`modules/Store.lua`, `THE OVERLAY`).
- Rejected: giving each root its own id space for saved searches. It needs a schema change, and a stale
  pending run would still cross roots.

**Theme B: tests that can go red.** The test-mode capture case asserted only presence (F-003). The new cases
read the stored fields back on values only the real root holds, and each carries a `-- red under:` comment
(testing-§12). The inventory and the badge move with each change that moves the count (testing-§7), which
also clears F-004.

## Upstream change-set

None.

## LLD

### C-01 (F-001, F-003, F-004): pack against the record's own root

- `modules/Store.lua`: a local `pack(r, s)` interns into `r.intern`, and `addSighting` calls
  `pack(r, sighting)` with the real root it writes. `Store.Pack(s)` stays public as `pack(root(), s)` for the
  suites and the perf scenario builder, which read and write one root.
- `tests/test_testdata.lua`: new case `testsim_capture_fields_true`. It captures a `/who` row with a zone and a
  guild that only the real root knows, takes test mode down, and reads back zone, guild, seen-by and
  `lastZone`. It is red before the fix (`expected Thousand Needles, got nil`).
- `docs/test-cases.md` regenerated (382), README badge to 382.
- Risk: none to the stored format. Ids now always index the root that holds the string.

### C-02 (F-002): a saved run remembers its root

- `modules/Saved.lua`: `pending = { id, serial, root = data() }`, and `S.OnDone` returns without committing
  when `p.root ~= data()`. The header's THE DELTA paragraph says so.
- `tests/test_saved.lua`: new case `saved_run_root_crossing`. It creates real search 1, overlays a root with
  sample search 1, runs it, removes the overlay, and lets the reply arrive. The real search must stay unrun.
  It is red before the fix (`the real search was not run (expected nil, got …)`).
- `docs/test-cases.md` regenerated (383), README badge to 383.
- Risk: a run that crosses a test-mode edge is dropped, not committed. That is the same outcome as a stopped
  run, which the header already documents.

### C-03 (smoke)

- `docs/smoke-tests.md`: TEST-6 (the fields of a sighting taken in test mode) and SAVED-7 (a sample run that
  outlives test mode stamps nothing real), with blank Results. The index ranges move to TEST-1..6 and
  SAVED-1..7.

## Not changed

- F-005 (`SetWhoToUi` never restored) waits on its probe (`RESUME.md`, M2/M3 hand-offs).

## Standards conformance

| Change | Check |
|---|---|
| C-01 | No new seam. Store remains the single writer of the history (architecture, the store's own header). No vendored path is touched. |
| C-02 | Saved remains the only writer of the saved list (docs/schema.md). No schema change, so no migration (savedvariables-§1 not engaged). |
| C-01, C-02 | New cases carry `-- red under:` comments (testing-§12). The inventory and the badge move in the same commit as the count (testing-§7). |
| C-03 | Smoke rows are added with blank Results. The build never fills a Result. |
