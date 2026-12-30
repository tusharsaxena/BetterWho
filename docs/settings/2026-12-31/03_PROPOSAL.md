# Settings review proposal: Ka0s Better Who, 2026-12-31

## Target panel

No row, tab, section or label moves. The panel stays as `docs/settings/2026-12-30/04_PLAN.md` has it under *Final layout*.

## Decisions

### D-1: the green of a new tag (`SETTINGS:gap:modules/Drafts.lua:new-tag-green`)

Finding SC-1. Recommended: **fixed**, with the row below. A setting would be one more switch for a two-second hint.

## Fixed-by-design draft

| Element | Where | Fixed value | Why | Re-open when | Ruled |
|---|---|---|---|---|---|
| How long a tag just added is green, and how strongly | `modules/Drafts.lua` `D.NEW_SECS`, `modules/CardView.lua` `FLASH_TINT` | 2 seconds, 25% of the skin's color | It only shows that the tag was saved, and it ends before the next one is typed | A player misses it, or finds it in the way | pending |

## Standards check

The checks of 2026-12-30 hold after the build. Headings are all declared by a row (options-ui-§7), and the Card page has two tabs (options-ui-§13).

## Trade-offs

None.

## Upstream items

None.
