# Better Who: test and sim data, inventory, 2026-12-30

Standard v2.153.1. Tree 189c4c2, before the release after 2.2.0. Client: WoW Forever only; the Retail data is dead code (#11) and was
left alone. Baseline: 1340 passed, 0 failed, 1 skipped; luacheck 0 / 0.

The base is [the inventory of 2026-12-28](../2026-12-28/01_INVENTORY.md). This one covers the 63 addon files changed since
its second look (5fe51c6), and reads every step of every scenario again.

## What came in since

| Feature | Where |
|---|---|
| The bar and the words that say what a scan did not read | `modules/ScanState.lua`, `modules/ScanBar.lua`, `modules/CardSections.lua` |
| Your own character in the history, on its card, menu, key and tooltip | `modules/Self.lua`, `modules/Hooks.lua`, `modules/UnitTip.lua` |
| Sightings kept 90 days, and a limit on the history's file | `defaults/Profile.lua`, `modules/Store.lua` |
| An export marked as samples, and refused when its world changes | `modules/Window.lua`, `modules/Reads.lua` |
| The library's heatmap; Tool window scale | `modules/InsightsTab.lua`, `settings/General.lua` |
| `BetterWho.API.v1.OpenCard` | `modules/API.lua` |

## The data and the scenarios

- **Test mode** (`modules/TestData.lua`, `modules/SampleTalents.lua`): 66 sample people, a sample `/who` search, saved and recent
  searches, a sample party summary. Fixed by a seed, session-only, ends in combat.
- **Simulator** (`core/SimSetup.lua`, `modules/Sim.lua`, `modules/SimScenario.lua`): `who`, `guild`, `world`, `group`, `party` and, since
  the last look, `scan`. A scratch store; every outward member guarded.
- **Suites:** `tests/test_testdata.lua` (37 cases), `tests/test_sim.lua` (25). **Smoke rows:** TEST-1..24, SIM-1..11, CARD-69, all signed off.
- **People:** all from the library (`Sim.Sample`, `Sim.SampleCrowd`).
- **Docs:** `docs/data-flow.md`, `docs/known-limitations.md`, `docs/common-tasks.md`, `docs/module-map.md`.

## How it was measured

A copy of the repo in the scratchpad played `world` and `scan` with each step's detail and the card's bar printed. The rest was read from the
code, the locale file's new lines and the schema.

## Combat and hidden values

Test mode and the simulator refuse in combat. The bar's line in a fight is covered by `tests/test_scanbar.lua` and CARD-67, hidden values
by the capture, contact and inspect suites. WoW Forever's own reads are plain outside instances.
