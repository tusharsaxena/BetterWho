# Better Who: debug coverage, inventory, 2027-01-02

- **Standard:** v2.154.0
- **Evaluated:** cccf7c54b183444d6af55be9ccffd739018ac70d
- **Clients:** WoW Forever only. Read and measured under `KA0S_KIT_CLIENT=forever`.
- **LibKa0s:** v1.152.0, vendored

This bundle follows [the one of 2027-01-01](../2027-01-01/01_INVENTORY.md). Two changes of code came since: First Aid without the
Alchemy (25e9835, BetterWho#13) and the tabs' new names (73a5957). Each changed Lua file was read. Flows F1 to F31 keep their numbers and
were played again.

## The flows

| # | Flow | Where | Kind |
|---|---|---|---|
| F1 to F31 | As in the inventories before | there | as there |
| F32 | What the client adds to a statistic is taken out: as a read ends, and once in every stored record (schema step 12) | `modules/Statistics.lua` (`Untangle`), `modules/InspectStats.lua`, `modules/Self.lua`, `modules/StoreStats.lua`, `core/Database.lua` | minor |

## The lines

No line is new and none is gone. Four say *Search* where they said *History*, after the tab's new name: the three `[Reads]` lines of
`modules/HistoryTab.lua` and the report's line on the reads (`modules/Diagnostics.lua`).
