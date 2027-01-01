# Better Who: debug coverage, inventory, 2027-01-01

- **Standard:** v2.154.0
- **Evaluated:** 5e8638610725548bf3d63f6281f3d55e298360ae
- **Clients:** WoW Forever only (`standards/ADDONS.md`). Everything here was read and measured under
  `KA0S_KIT_CLIENT=forever`. The Retail code does not ship, so it is out of scope.
- **LibKa0s:** v1.152.0, vendored

This bundle follows [the second of 2026-12-31](../2026-12-31-2/01_INVENTORY.md), whose one row was built first (its `04_PLAN.md`).
Since that bundle's evaluated commit, `3862707`, two Lua files of the addon changed: `modules/Self.lua`, by that row, and a comment in
`modules/MainWindow.lua`. Both were read. Flows F1 to F31 keep their numbers and were played again.

## The flows

| # | Flow | Where | Kind |
|---|---|---|---|
| F1 to F30 | As in the inventories of 2026-12-28, 2026-12-30 and 2026-12-31 | there | as there |
| F31 | Your professions' skills laid over the statistics of the last login. New: the read's line says what the skill list gave | `modules/Self.lua:196` | minor |

## The lines

Those of the inventories before, listed by tag in `docs/debug.md`. No line is new; one says more:

| Tag | Where | What it says | How often |
|---|---|---|---|
| `[Inspect]` | `modules/Self.lua:237` | your own character read: tries, slots pending, and now how many lines the skill list gave and how many professions it raised, or that there was no list | when it is another line than last time |

The library writes the same lines as before, through the same fields. Nothing in the addon repeats one.

## The report's sections (`modules/Diagnostics.lua`)

Unchanged: identity (5 lines), settings (6, and one for each setting the session changed), state (17), integrations (5), skin (2),
rejected (1), and 19 lines of the library's.
