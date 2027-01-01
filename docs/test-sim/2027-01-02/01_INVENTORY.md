# Better Who: test and sim data, inventory, 2027-01-02

Standard v2.154.0. Tree cccf7c54, before the release after 2.2.0. Client: WoW Forever only; the Retail data is dead code (#11) and was left
alone. Baseline: 1397 passed, 0 failed, 1 skipped; luacheck 0 / 0.

The base is [the look of 2027-01-01](../2027-01-01/01_INVENTORY.md). This one covers the addon files changed since.

## What came in since

| Feature | Where |
|---|---|
| First Aid without the Alchemy the client adds to it | `modules/Statistics.lua`, `modules/InspectStats.lua`, `modules/Self.lua`, `modules/StoreStats.lua`, `core/Database.lua` |
| The simulated client adds the Alchemy to First Aid, as the real one does | `modules/SimScenario.lua` |
| The tabs Who and Search, once Search and History, and the texts that name them | `modules/MainWindow.lua` and the files that name a tab |

## The data and the scenarios

No sample person, scenario or step was added. **Suites:** `tests/test_testdata.lua`, `tests/test_sim.lua`, `tests/test_statistics.lua`; new,
`testsim_first_aid`. **Smoke rows:** TEST-1..26, SIM-1..12. **People:** all from the library.
