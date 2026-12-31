# Settings review proposal: Ka0s Better Who, 2026-12-31, second pass

## Target panel

No row, tab, section or label moves. The panel stays as `docs/settings/2026-12-30/04_PLAN.md` has it under *Final layout*.

## Decisions

### D-1: the item level's colors, and two short lists (`SETTINGS:gap:modules/PersonFacts.lua:MIN_RANKED`)

Findings SC-1 and SC-2. Recommended: **fixed**, with the two rows below. The colors compare one player with the others, so they only mean something while their limits stay the same, and the lists are cut to what a line or a tooltip holds.

## Fixed-by-design draft

| Element | Where | Fixed value | Why | Re-open when | Ruled |
|---|---|---|---|---|---|
| What the color of an item level goes by, on the cards and in the gear window | `modules/PersonFacts.lua` `PF.MIN_RANKED`, `BANDS` | White until 20 players of that level were inspected; then gray, white from 10%, green from 35%, yellow from 60%, orange from 80%, red from 95% | They define what each color says; with fewer players or other limits the same color would mean something else | A player finds a color misleading, or stays on white for too long | pending |
| Bosses named in the tooltip of a kill count, and parts of a search named in one line | `modules/Statistics.lua` `TOP_BOSSES`, `modules/WhoQuery.lua` `PARTS_SHOWN` | 5 and 3 | Tooltip and window geometry (options-ui-§25); the statistics window has every boss | A player asks for more names | pending |

## Standards check

The checks of 2026-12-30 hold. options-ui-§36, new in v2.154.0, is met: both text boxes on the settings pages are AceGUI's own.

## Trade-offs

A slider for the 20 players would let someone see colors sooner, but from so few players that a color would say little.

## Upstream items

None.
