# Review findings — Ka0s Better Who, 2026-12-25

**Verdict:** minor issues. One High data-corruption bug in test mode and one Medium cross-root bug in saved
searches, both fixed on the branch (BW-RVW-01, BW-RVW-02). Nothing blocks the owner's smoke.

**Resolved scope:** the whole addon (`all`), branch `feat/2026-12-24-better-who` at `892b04c`, which was
HEAD when the review started. Measured over the whole addon. Read in full: `modules/Store.lua`, `Capture.lua`,
`WhoRunner.lua`, `WhoHook.lua`, `Hooks.lua`, `Popup.lua`, `Inspect.lua`, `Groups.lua`, `Saved.lua`,
`TestData.lua` (enter, exit, build) and `core/BetterWho.lua` (test mode, the latch, the lifecycle). Swept by
pattern only: the UI tab bodies (`SearchTab`, `HistoryTab`, `InsightsTab`, `GuildsTab`, `SavedTab`, `Card`),
checked for frame creation inside paints, strata and level literals, raw `print`, `OnUpdate`, and protected or
addon-channel calls. `libs/` and `tests/_kit/` are vendored and were not reviewed.

**Profile:** `profile=wow kind=addon` (dev-copilot-profile 2.33.0, reason `toc:## Interface`). The
`dev-copilot:review` subagent could not be dispatched: the workflow agent running this item has no Task tool.
So the review ran in that agent's own thread, following `agents/review.md` and the WoW overlay
`profiles/wow/agent-review.md`, as installed with plugin 2.33.0.

**Standards cross-check:** standard v2.138.0, read from `WowAddonStandards` commit `d95e280`, which is
`origin/master` per `git ls-remote`. The sibling working tree is on another session's branch, so it was not
used.

## Measurement run

The runs below were made fresh at `892b04c`. Each went through
`~/.claude/dev-copilot/bin/ka0s-bounded`, with its output written to a scratch path.

| Suite | Result | Command |
|---|---|---|
| luacheck | **pass**: 0 warnings / 0 errors in 100 files | `ka0s-bounded luacheck .` |
| Headless suite, Retail | **pass**: 381 passed, 0 failed, 1 skipped, 382 total | `ka0s-bounded lua tests/run.lua` |
| Headless suite, Forever | **pass**: 381 passed, 0 failed, 1 skipped, 382 total | `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` |
| Inventory (`--list`) | **drift**: one line (F-004) | `ka0s-bounded lua tests/run.lua --list`, then `diff` against `docs/test-cases.md` with CR stripped |
| Offline perf, Retail | **pass**: 23 budget checks, 0 over (factor 2) | `ka0s-bounded lua tests/perf.lua` |
| Offline perf, Forever | **pass**: 23 budget checks, 0 over (factor 2) | `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/perf.lua` |
| Complexity (sighted, kit 81) | **pass**: 0 warnings, max CCN 15, 2587 functions / 19252 NLOC, no blind or crashed files | `ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` |
| `make test` | not applicable: there is no root `Makefile` | — |
| Vendor sync | **pass** inside the suite: `test_vendor_sync` compares both payloads against tag v1.141.0 in the sibling LibKa0s | covered by the headless run |
| Cross-addon, class 1 (slash) | **clean**: 22 repos (the 21 roster addons plus BetterWho), 40 literal or `NS.SLASH` roots, no duplicate, no raw `SLASH_*` in loaded source. BetterWho's `/bw`, `/bwho` and `/betterwho` are file locals in `settings/Slash.lua:74`, which the census grep cannot see. A separate grep found no sibling claiming `bwho` or `betterwho`. `/bw` goes through the BigWigs claim check. | the overlay's class 1 loops |
| Cross-addon, classes 2 and 3 (minors, bytes) | **split, expected**: 20 repos vendor v1.142.0, while BetterWho, KickCD and PGFE vendor v1.141.0 (a re-vendor sweep is in progress). No same-tag divergence. | the overlay's class 2 loop and the provenance-tag loop |
| Cross-addon, class 4 (`## Interface:`) | **clean**: Retail slot 120107 everywhere, Forever slot 16001 everywhere. BetterWho carries `120107, 16001`. | the overlay's class 4 loop |

Committed artifacts that disagree with today's run:

- `docs/test-cases.md`: header `### test_settings.lua (15)`, where the fresh run says 16. Its Total of 381 was
  right (F-004).
- `docs/automated-tests/RESULTS.md`: the newest bundle, `20261225-041403`, was measured at `de33fdb`, five
  commits behind. It reads amber because one perf ceiling was over. Today's run has 0 of 23 over on both
  clients, and 2587 functions against the record's 2578. The record is stale, which is not a finding. Release
  regenerates it.

BetterWho is not in `ADDONS.md` yet (the owner deferred the roster row on 2026-12-24). So the cross-addon pass
added it to the 21 roster addons by hand.

## High

### F-001 — a real sighting captured in test mode is packed against the sample root's lists `[correctness]`

- **Where:** `modules/Store.lua:352` at `892b04c`, `local i = root().intern` in `Store.Pack`, called from
  `addSighting` at `:517`, `list[#list + 1] = Store.Pack(sighting)`.
- **Problem:** `root()` answers test mode's overlay, but `Store.Record` writes into `home()`, the real root, as
  `THE OVERLAY` header says it must. So the zone, sub-zone, guild and "seen by" ids in a real sighting are
  interned into the sample root's `intern` lists, and the packed string that holds them lands in the real
  root.
- **Impact:** once test mode ends, every sighting recorded during it decodes against the real lists. Its zone,
  guild and "seen by" come back wrong (another zone's or guild's name) or blank. That is in History, Insights,
  the card's Seen section and the CSV export. The cooldown check also compares a real-root zone id against an
  overlay id, so dedup inside the test-mode window is off. The stored rows stay corrupt until pruned (30 days
  by default).
- **Reachability:** any player who turns on test mode (`/bwho test`, the launcher's Test mode entry, or the
  Master-controls box) and sees another player while it is on. On the default profile, capture is on in the
  open world and in capitals, so a single nameplate in a city is enough. TEST-5 even asks the owner to do
  this.
- **Why High and not Critical:** the defect is data corruption on a normal install. But it is bounded to the
  rows recorded while test mode is on, those rows are the newest and prune away, and no existing row is
  touched.
- **Coverage:** the suite was asleep over this path; see F-003.

## Medium

### F-002 — a saved search's run can stamp a different search after test mode comes or goes `[correctness]`

- **Where:** `modules/Saved.lua:420` at `892b04c`, `pending = { id = id, serial = NS.WhoRunner.State().serial }`,
  and `:433`, `if st.serial ~= p.serial or st.stopped then return end`, then `S.Commit(p.id, …)`.
- **Problem:** the saved list lives in the store's root (`Store.SavedSearches` → `root().saved`), and test mode
  swaps that root. Both roots number their searches from 1. The pending run is keyed by id and runner serial
  only, so a run that ends after the swap is committed to whichever search has that id in the list shown now.
- **Impact:** a sample search run in test mode that finishes after test mode ends (by its switch, or by combat,
  which ends test mode on its own) writes its delta, people (`last`), Found and Last run onto the player's
  real search with the same id. The next real run then compares against sample people. The reverse loses a
  real run into the sample list.
- **Reachability:** a player who presses Run on a Saved search in test mode, then leaves test mode before the
  run's last reply. Any multi-query search with a Continue step leaves that window open. So does entering
  combat.

### F-003 — `testsim_capture_live` cannot see F-001 `[tests]`

- **Where:** `tests/test_testdata.lua:91-99` at `892b04c`. The case asserts `real.people[key] ~= nil` and that
  `Store.Person(key)` is in view after test mode, but never reads the sighting back.
- **Problem:** the case covers the path that F-001 corrupts, but it asserts only that the person exists, and
  F-001 never touches the person summary. Its zone, Durotar, is one that both roots already hold. A read-back
  on a zone, guild or character that only the real root holds is what goes red, which is what the new case
  does.
- **Impact:** the inventory claims coverage of "capture underneath test mode" while providing none for what
  was stored.
- **Reachability:** the test inventory only. Capped at Medium.

### F-005 — the runner turns `SetWhoToUi(true)` on and never restores it `[design]` (carried, not fixed)

- **Where:** `modules/WhoRunner.lua:92`, `NS.Compat.SetWhoToUi(true)` in `sendHead`.
- **Problem:** this is already recorded as the M2/M3 open low finding in the bundle's `RESUME.md`. The runner
  asks for every reply on the list and leaves the client's routing that way, so a later Blizzard `/who` with
  Better Who's Replace switched off answers in the list rather than in chat.
- **Reachability:** a player who turns *Replace /who output* off after a Better Who search in the same session.
- **Status:** not fixed here. The restore rule needs the probe on both clients that `RESUME.md` names first.
  Raised to Medium for its visible effect on the game's own `/who`.

## Low

### F-004 — `docs/test-cases.md` lagged one suite's header `[tests]`

- **Where:** `docs/test-cases.md:30` at `892b04c`, `### test_settings.lua (15)`. The fresh `--list` says 16.
  `bfadd34` added the case but did not regenerate the header.
- **Reachability:** a doc. No runtime effect.

## Upstream

None. No defect was traced into `libs/` or `tests/_kit/`.
