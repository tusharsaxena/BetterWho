# Settings review findings: Ka0s Better Who, 2026-12-31, second pass

## Coverage now

Everything the two earlier passes found is built or on the register. Reading every file's constants again brought three fixed values that neither pass had listed.

## Missing (SC)

- **SC-1 (P3). What an item level's color goes by is not on the register.** `modules/PersonFacts.lua:28` and `:31`. An item level stays white until 20 players of that level were inspected, and its color then changes at 10, 35, 60, 80 and 95 in a hundred. The gear window's items go by the same numbers (`modules/SlotRanks.lua:137`). options-ui-§27.
- **SC-2 (P3). How many bosses and parts of a search one line or tooltip names is not on the register.** `modules/Statistics.lua:31` (5), `modules/WhoQuery.lua:259` (3). options-ui-§27.

## Misplaced (SL)

None.

## Badly worded (SR)

None. Every label, tooltip, default sentence and *Needs* tail on the feature pages was read against options-ui-§21, §32 and §33, and every default against `defaults/Profile.lua`. No settings page builds a save box, as options-ui-§36 asks.

## Upstream items

None.

## Side findings

None.

## Taste notes

- The three notes of 2026-12-30 stand: *Reply timeout*, the two minimum rows' names in the slash list, and *Recruit* as a page with one row.

## For another part

None. All three parts ran.

## Carried forward

Nothing. The one decision of `docs/settings/2026-12-31/` was answered and built.
