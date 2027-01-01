# Better Who: test and sim data, inventory, second look of 2026-12-31

Standard v2.154.0 (its preview-mode section is the one of v2.153.1). Tree b856fe8, before the release after 2.2.0. Client: WoW Forever
only; the Retail data is dead code (#11) and was left alone. Baseline: 1391 passed, 0 failed, 1 skipped; luacheck 0 / 0.

The base is [the first look of today](../2026-12-31/01_INVENTORY.md). This one covers the addon files changed since 3757248, and reads
the sample data and the scenarios' steps again.

## What came in since

| Feature | Where |
|---|---|
| Your own card shows your professions as they are now, and reads you each time it opens | `core/CompatStats.lua`, `defaults/Statistics.lua`, `modules/Self.lua`, `modules/Card.lua` |
| A note or a tag refused because test mode or a simulation came or went under its box says so in the log; the report counts what is not saved | `modules/Drafts.lua`, `modules/CardView.lua`, `modules/Card.lua`, `modules/Diagnostics.lua` |
| *Add a zone* on the Capture page is a plain text box again | `settings/Pages.lua` |
| LibKa0s v1.152.0: the line under the box of a note or a tag | `libs/LibKa0s/WidgetsSaveBox.lua` |

## The data and the scenarios

No sample, scenario or step changed: test mode has 66 people and the raid of nine, the simulator `who`, `guild`, `world`, `group`, `party` and
`scan`. **Suites:** `tests/test_testdata.lua`, `tests/test_sim.lua`, `tests/test_self.lua`, `tests/test_drafts.lua`. **Smoke rows:** TEST-1..26,
SIM-1..12. **People:** all from the library.

## Combat and hidden values

As in the first look. The new skill reads are of your own character, wait for a fight's end, and take no hidden value (`core/CompatStats.lua`).
