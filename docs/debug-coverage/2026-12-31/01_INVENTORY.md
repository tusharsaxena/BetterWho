# Better Who: debug coverage, inventory, 2026-12-31

- **Standard:** v2.153.1
- **Evaluated:** 186f1e5ffed012060635c00459f4684fe402b8ec
- **Clients:** WoW Forever only (`standards/ADDONS.md`). Everything here was read and measured under
  `KA0S_KIT_CLIENT=forever`. The Retail code does not ship, so it is out of scope.
- **LibKa0s:** v1.151.0, vendored

This bundle follows [2026-12-30](../2026-12-30/01_INVENTORY.md), whose rows were built first (its `04_PLAN.md`). The code
that changed since that bundle's commit `4a01396` was read; flows F1 to F27 keep their numbers and were played again. `main` marks a
class debug-logging-§8 names. The rest is `minor`.

## The flows

| # | Flow | Where | Kind |
|---|---|---|---|
| F1 to F27 | As in the 2026-12-28 and 2026-12-30 inventories | there | as there |
| F12 | Stars, tags, notes. New: a note and a tag are save boxes, stored by Enter or Save alone; a save is refused when another history came under the box | `modules/CardView.lua:1372`, `modules/Card.lua:361`, `modules/StoreNotes.lua` | minor |
| F28 | Text typed and not saved: kept by person for the session, dropped with a pretend history or a forgotten player, gone at a logout | `modules/Drafts.lua` | minor |
| F29 | *Master scale* and *Master opacity* on every open window; the party summary's small notice dragged and put back | `settings/General.lua`, `modules/PartySummary.lua` | minor |

## The lines

Those of the two inventories before, with the rows built from the 2026-12-30 bundle, listed by tag in `docs/debug.md`. New or
changed since then:

| Tag | Where | What it says | How often |
|---|---|---|---|
| `[Inspect]` | `modules/Self.lua:72` | your own character read, waiting for what, or not read and why | on change |
| `[Inspect]` | `modules/Self.lua:122` | no sighting of your own character kept in this zone | on change |
| `[Inspect]` | `modules/Inspect.lua:426` | the end of a read, now with the talents and the PvP figures | once per inspect |
| `[Capture]` | `modules/Capture.lua:226` | your own `/who` row left out | on change |
| `[Hooks]` | `modules/API.lua:31`, `:36` | a card refused to another addon | an event |
| `[Store]` | `modules/Store.lua:1360` | the prune's end, now with what went to make room | once per prune |
| `[UI]` | `modules/Reads.lua:53` | an export refused | an event |

The library writes the same lines as before, through the same fields. Nothing in the addon repeats one.

## The report's sections (`modules/Diagnostics.lua`)

identity (5 lines), settings (6), state (16), integrations (5), skin (2), rejected (1), and 19 lines of the library's. New in state: how big
the history is (`:38`) and where the reads of your own character stand (`:65`). The library has one line more, for the modules
of v1.151.0.
