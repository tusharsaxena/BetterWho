Status: closed
Lenses: coverage, layout, words

# Settings review plan: Ka0s Better Who, 2026-12-31, second pass

## Rulings

| Decision | Question id | Recommended | Ruling |
|---|---|---|---|
| D-1 | `SETTINGS:gap:modules/PersonFacts.lua:MIN_RANKED` | fixed | 2027-01-01: yes, as recommended |

## Final layout

As `docs/settings/2026-12-30/04_PLAN.md` has it.

## Claude's calls

- SC-1 and SC-2 are one question, because both only add a row to the register.
- The colors' limits and the 20 players are one register row: neither says anything without the other.

## Ledger

| Decision | Findings | Ruling | Files | Test | Smoke row | Status | Commit |
|---|---|---|---|---|---|---|---|
| D-1 | SC-1, SC-2 | fixed | `docs/settings-panel.md` | none, words only | none | done | the one with this row |
