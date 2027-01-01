# Settings review inventory: Ka0s Better Who, 2026-12-31, second pass

- **Addon:** Ka0s Better Who 2.2.0 at `3a13c82`, branch `feat/2026-12-30-pre-release`
- **Standard:** v2.154.0
- **Vendored LibKa0s:** v1.152.0, test kit as vendored with it
- **Clients:** WoW Forever only (16001). The Retail code is dead code (BetterWho#11).
- **Follows:** `docs/settings/2026-12-31/`, closed today. The tables of rows and elements are in `docs/settings/2026-12-30/01_INVENTORY.md`, with the changes in `docs/settings/2026-12-31/01_INVENTORY.md`; this file has what is different now.
- **Read again:** the standard's options-ui gained §36 (a settings page has no save box), so the files under `settings/`, the defaults and the register were read whole. Outside them, the code changed since `0f50ee3` was read, and the constants, timers, sounds and typed colors of every file were searched again and held against the register.
- **Asked for by players:** no open issue names a setting (#7, #8 and #11 are the Retail port), and the CurseForge journal has no comment on this addon.

## Rows

No row was added, moved or renamed since, and no path, type, default or range changed. The library's v1.152.0 changes no composed row. What changed is how two texts are typed:

| Page | What | Where | Change |
|---|---|---|---|
| capture | Never record tab: Add a zone | `settings/Pages.lua:44` | AceGUI's own box again: Enter or its Okay button adds the zone. The tooltip reads "Type a zone's name as the game shows it and press Enter." |
| recruit | Recruit message | `settings/PageRows.lua:651` | AceGUI's own box again, drawn by the library's row maker: Enter or its Okay button stores it |

## Density

Nine pages with rows, and Profiles. The counts of the earlier passes stand: 8 rows in the fullest section against 12, 3 sections in the fullest tab against 6 (options-ui-§34), and 34 characters in the longest label against 40 (options-ui-§35).

## Elements and knobs, new, changed or missed before

`F` is a row of `docs/settings-panel.md` `## Fixed by design`. A dash is a gap.

| Element or knob | Where | Value today | Kind | Reached by |
|---|---|---|---|---|
| A tag just added is green | `modules/Drafts.lua:25`, `modules/CardView.lua:776` | 2 seconds, 25% | a moment and a wash | `F`, since today |
| Your own character is read each time your own card opens | `modules/Card.lua:474` | always | behavior | an answer to opening the card, `n/a`; its pace is `F` |
| A profession's skill on your own card | `modules/Self.lua:188` | the higher of the skill list and the statistic | data source | `n/a`: the right number, not a choice |
| The color of an item level: how many players it takes, and where each color starts | `modules/PersonFacts.lua:28`, `modules/PersonFacts.lua:31` | 20 players of that level; gray, then white from 10%, green from 35%, yellow from 60%, orange from 80%, red from 95% | knob | the colors are `T:`; the counts are — |
| Bosses named in the tooltip of a kill count | `modules/Statistics.lua:31` | 5, the most killed | what shows | — |
| Parts of a search named in one line | `modules/WhoQuery.lua:259` | 3 | what shows | — |

The last three are older than the first pass, which did not list them. No trigger of a register row has fired.

## The renderer's rules

As read on 2026-12-30. The two Options files that changed in v1.152.0 only lost their save box.

## Baseline

`KA0S_KIT_CLIENT=forever lua tests/run.lua`: 1390 passed, 0 failed, 1 skipped. `luacheck`: 0 warnings, 0 errors in 203 files. `lua tests/perf.lua`: 45 budget checks, 0 over.
