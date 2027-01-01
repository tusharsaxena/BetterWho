# Better Who: test and sim data, inventory, 2027-01-01

Standard v2.154.0 (its preview-mode section has not changed since v2.151.0). Tree c82f347, before the release after 2.2.0. Client: WoW
Forever only; the Retail data is dead code (#11) and was left alone. Baseline: 1392 passed, 0 failed, 1 skipped; luacheck 0 / 0.

The base is [the second look of 2026-12-31](../2026-12-31-2/01_INVENTORY.md). This one covers the addon files changed since 3a8301d.

## What came in since

| Feature | Where |
|---|---|
| The log line that ends a read of your own character says what the game's skill list gave | `modules/Self.lua` |
| Comments alone: the load-order notes, and what becomes of a note not saved | `BetterWho.toc`, `modules/MainWindow.lua` |

No window, tooltip, setting, text or stored value changed, and neither did LibKa0s (v1.152.0).

## The data and the scenarios

No sample, scenario or step changed: test mode has 66 people and the raid of nine, the simulator `who`, `guild`, `world`, `group`, `party` and
`scan`. **Suites:** `tests/test_testdata.lua`, `tests/test_sim.lua`, `tests/test_self.lua`, `tests/test_drafts.lua`; new, `debugtrace_self_skills`
in `tests/test_debugtrace.lua`. **Smoke rows:** TEST-1..26, SIM-1..12. **People:** all from the library.

## Combat and hidden values

As in the last look. The new case also feeds the skill list a hidden rank: it is left out of the count.
