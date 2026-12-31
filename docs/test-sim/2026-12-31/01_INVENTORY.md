# Better Who: test and sim data, inventory, 2026-12-31

Standard v2.153.1. Tree 3478d13, before the release after 2.2.0. Client: WoW Forever only; the Retail data is dead code (#11) and was
left alone. Baseline: 1385 passed, 0 failed, 1 skipped; luacheck 0 / 0.

The base is [the inventory of 2026-12-30](../2026-12-30/01_INVENTORY.md). This one covers the addon files changed since cf23244, and
reads the sample people's tags, notes and party summary again.

## What came in since

| Feature | Where |
|---|---|
| Notes and tags are saved by Enter or Save alone; text not saved stays with its person | `modules/Drafts.lua`, `modules/CardView.lua`, `modules/Card.lua` |
| A new tag is green for two seconds; a "+N" that holds one lights instead | `modules/CardView.lua` |
| The party summary counts who has something not saved; its notice can be dragged | `modules/PartySummary.lua` |
| Master scale and Master opacity reach what is open at once | `modules/Popup.lua`, `modules/PartySummary.lua`, `modules/Window.lua` |
| Arrows drawn as icons on Guilds; profession icons cropped | `modules/GuildsTab.lua`, `modules/UnitTip.lua` |
| The Card, Tooltip and Data pages' order and words; more trace and diagnostics lines | `settings/`, `modules/Self.lua`, `modules/Diagnostics.lua` |

## The data and the scenarios

- **Test mode** (`modules/TestData.lua`, `modules/SampleTalents.lua`): 66 sample people, a sample `/who` search, saved and recent
  searches, a sample party summary. Fixed by a seed, session-only, ends in combat.
- **Simulator** (`core/SimSetup.lua`, `modules/Sim.lua`, `modules/SimScenario.lua`): `who`, `guild`, `world`, `group`, `party`, `scan`.
- **Suites:** `tests/test_testdata.lua` (38 cases), `tests/test_sim.lua` (28), `tests/test_drafts.lua` (22). **Smoke rows:** TEST-1..25, SIM-1..12.
- **People:** all from the library (`Sim.Sample`, `Sim.SampleCrowd`).

## Combat and hidden values

As on 2026-12-30: neither mode runs in combat, and nothing that came in reads a value the game hides.
