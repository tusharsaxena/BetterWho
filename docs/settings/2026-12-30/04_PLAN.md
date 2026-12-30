Status: closed
Lenses: coverage, layout, words

# Settings review plan: Ka0s Better Who, 2026-12-30

## Rulings

The owner answered all nine on 2026-12-31: "yes, as recommended". The questions and answers are in `docs/pre-release-checklist/attempt.json` under the `settings` step.

| Decision | Question id | Recommended | Ruling |
|---|---|---|---|
| D-1 | `SETTINGS:move:hooks/Full card` | do it | do it, 2026-12-31 |
| D-2 | `SETTINGS:words:card/Gear` | fix | fix, 2026-12-31 |
| D-3 | `SETTINGS:words:general/Master controls` | fix | fix, 2026-12-31 |
| D-4 | `SETTINGS:gap:settings/General.lua:live-scale-and-opacity` | build | build, 2026-12-31 |
| D-5 | `SETTINGS:gap:modules/PartySummary.lua:notice-place` | build | build, 2026-12-31 |
| D-6 | `SETTINGS:words:party/General` | fix | fix, 2026-12-31 |
| D-7 | `SETTINGS:words:tooltip/General` | fix | fix, 2026-12-31 |
| D-8 | `SETTINGS:words:data/History` | fix | fix, 2026-12-31 |
| D-9 | `SETTINGS:gap:docs/settings-panel.md:fixed-by-design` | fixed | fixed, 2026-12-31 |

## Final layout

Every answer is the recommendation, so the target panel of `03_PROPOSAL.md` stands as it was shown. D-4 and D-5 are both
built, so the fallback in D-3 applies: the sentences name the small notice as well.

| Page | Tab | Rows by section | Sections |
|---|---|---|---|
| General | Master controls, Window, Skin, Keybindings | as before | none |
| Capture | General, Never record | 4; the zone list | none |
| Search | General | 3 | none |
| Card | Opening the card, Inspecting | 3 (4 on Retail); 4 | none |
| Party Summary | General | 2, 5, 1 | 3 |
| Tooltip | General | 3, 1 and the list | 2 |
| Recruit | Message | 1 | none |
| Data | History | 3, 7, the note with the readout and the two buttons | 3 |
| Profiles | | AceDBOptions | |

Nine pages. The fullest section has 8 rows and the fullest tab 3 sections.

## Claude's calls

- The twelve register rows are one question, because none is a choice a player would look for.
- *Reply timeout* keeps its name, and the glossary's gap is noted for the standard.
- The Retail row and the Retail tooltip line are left alone (BetterWho#11).
- The taste notes and side findings are recorded and not asked.
- D-4: a window that was dragged keeps its place on the screen as it grows. When the profile changes, the party summary goes to the place the new profile stored.
- D-5: the whole notice is the handle, because its button covers it. A press that became a drag opens nothing.
- D-8: the note on the clean-up is a row now, so the library draws it, small and dim, and it stands before the readout instead of after it.

## Ledger

| Decision | Findings | Ruling | Files | Test | Smoke row | Status | Commit |
|---|---|---|---|---|---|---|---|
| D-1 | SL-1 | do it | `settings/PageRows.lua`, `settings/Pages.lua`, `settings/Schema.lua` | `test_settings`: the page list, the tabs, the Card rows | SETTINGS-1, SETTINGS-38 | done | 2bec845 |
| D-2 | SL-2 | fix | `settings/PageRows.lua` | `test_settings`: the tabs | SETTINGS-1 | done | bfd4e7d |
| D-3 | SR-1, SR-2 | fix | `settings/General.lua` | `test_settings`: Master controls' words | PANEL-8 | done | 49d3571 |
| D-4 | SC-2 | build | `settings/General.lua`, `core/BetterWho.lua`, `core/Place.lua`, `core/WidgetsSetup.lua`, `modules/Popup.lua`, `modules/PartySummary.lua`, `modules/Modal.lua` | `test_popup`, `test_partysummary`, `test_modal` | PANEL-7 | done | 01c3908 |
| D-5 | SC-1 | build | `modules/PartySummary.lua` | `test_partysummary`: the notice's place | PARTY-34 | done | 5152d89 |
| D-6 | SR-3 | fix | `settings/PageRows.lua` | `test_settings`: the outline | SETTINGS-39 | done | d451734 |
| D-7 | SL-3, SR-4 | fix | `settings/PageRows.lua` | `test_settings`: the outline | SETTINGS-40 | done | 5d060af |
| D-8 | SR-5, SR-6, SL-4 | fix | `settings/PageRows.lua`, `settings/Pages.lua` | `test_settings`: the account-wide opening, Data's last section | SETTINGS-41 | done | 58e7cdd |
| D-9 | SC-3 | fixed | `docs/settings-panel.md` | none, words only | none | done | 06139d5 |
