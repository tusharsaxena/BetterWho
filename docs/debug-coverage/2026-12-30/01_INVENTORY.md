# Better Who: debug coverage, inventory, 2026-12-30

- **Standard:** v2.153.1
- **Evaluated:** 4a01396514ec09af05827fbf28e8a32b874ce0f7
- **Clients:** WoW Forever only (`standards/ADDONS.md`). Everything here was read and measured under
  `KA0S_KIT_CLIENT=forever`. The Retail code does not ship, so it is out of scope.
- **LibKa0s:** v1.150.0, vendored

This bundle follows [2026-12-28](../2026-12-28/01_INVENTORY.md), whose rows were built and closed. The code that changed
since `5607348` was read line by line; flows F1 to F23 keep their numbers and were played again. `main` marks a class
debug-logging-§8 names. The rest is `minor`.

## The flows

| # | Flow | Where | Kind |
|---|---|---|---|
| F1 to F23 | As in the 2026-12-28 inventory | there | as there |
| F7 | Retention. New: the prune also trims the history to what its file can hold (`CONSTANT_BUDGET`) | `modules/Store.lua:1276`, `:1315` | main |
| F14 | Inspects. New: a read can say that no talent point is spent, and the card says what was not read | `modules/Inspect.lua:359`, `:417` | minor |
| F24 | Your own character: asked for, held by a fight, test mode or an unknown guild, forgotten, read, a sighting kept or not | `modules/Self.lua` | minor |
| F25 | `BetterWho.API.v1.OpenCard`, the card for another addon: opened or refused | `modules/API.lua` | minor |
| F26 | The scan bar on both cards: what is missing, and whether Rescan is offered | `modules/ScanBar.lua` | minor |
| F27 | An export refused because test mode or a simulation came or went under it | `modules/Reads.lua:50` | minor |

F24 is a side feature, as the inspects are: the history is there to record other players, and nothing in the main flows
needs it to be followed.

## The lines

Those of the 2026-12-28 inventory with the rows its ledger built, listed by tag in `docs/debug.md`. New since then:

| Tag | Where | What it says | How often |
|---|---|---|---|
| `[Inspect]` | `modules/Self.lua:195` | your own character was read, its tries and pending slots | every read, at most one in 10 s |
| `[Hooks]` | `modules/Hooks.lua:181` | the look-up key or a menu used on yourself | an event |
| `[Hooks]` | `modules/API.lua:32` | another addon asked for a card | an event |
| `[Store]` | `modules/Store.lua:1279` | a prune ended over the file's budget | once per prune |

The library writes the same lines as before, through the same fields. Nothing in the addon repeats one.

## The report's sections (`modules/Diagnostics.lua`)

identity (5 lines), settings (6), state (14), integrations (5), skin (2), rejected (1), and 18 lines of the library's. No section
changed since the last bundle.
