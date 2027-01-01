# Better Who: debug coverage, inventory, 2026-12-31, second pass

- **Standard:** v2.154.0
- **Evaluated:** 3862707f25d0bde02d48af43051118d0cee3e9d1
- **Clients:** WoW Forever only (`standards/ADDONS.md`). Everything here was read and measured under
  `KA0S_KIT_CLIENT=forever`. The Retail code does not ship, so it is out of scope.
- **LibKa0s:** v1.152.0, vendored

This bundle follows [the first of the day](../2026-12-31/01_INVENTORY.md), whose two rows were built first (its `04_PLAN.md`). The
Lua that changed since that bundle's commit `186f1e5` was read; flows F1 to F29 keep their numbers and were played again. `main`
marks a class debug-logging-§8 names. The rest is `minor`.

## The flows

| # | Flow | Where | Kind |
|---|---|---|---|
| F1 to F29 | As in the inventories of 2026-12-28, 2026-12-30 and 2026-12-31 | there | as there |
| F12 | Stars, tags, notes. New: a save refused over another history says so | `modules/Drafts.lua:66` | minor |
| F28 | Text typed and not saved. New: the report counts it | `modules/Drafts.lua:81` | minor |
| F29 | A zone added on the settings page: a plain text box again, stored by Enter | `settings/Pages.lua:44` | minor |
| F30 | Your own card read each time it opens, in the window as in the full card | `modules/Card.lua:473` | minor |
| F31 | Your professions' skills as they are now, laid over the statistics of the last login; a skill under a folded header asked for by itself | `modules/Self.lua:188`, `core/CompatStats.lua:132` | minor |

The other changes have no flow of their own: the test mode's raid is sample data, and the tag's green and the TOC's comments are drawn or
read by nobody's log.

## The lines

Those of the inventories before, listed by tag in `docs/debug.md`. New since then:

| Tag | Where | What it says | How often |
|---|---|---|---|
| `[Store]` | `modules/Drafts.lua:68` | a note or a tag not saved, another history in view | an event |

The library writes the same lines as before, through the same fields. Nothing in the addon repeats one.

## The report's sections (`modules/Diagnostics.lua`)

identity (5 lines), settings (6, and one for each setting the session changed), state (17), integrations (5), skin (2), rejected (1),
and 19 lines of the library's. New in state: how many notes and tags are typed and not saved (`:53`).
