# Settings review inventory: Ka0s Better Who, 2026-12-31

- **Addon:** Ka0s Better Who 2.2.0 at `0f50ee3`, branch `feat/2026-12-30-pre-release`
- **Standard:** v2.153.1
- **Vendored LibKa0s:** v1.151.0, test kit as vendored with it
- **Clients:** WoW Forever only (16001). The Retail code is dead code (BetterWho#11).
- **Follows:** `docs/settings/2026-12-30/`, closed today. Its inventory was read at `b676f95`.
- **Read again:** the files changed since: the save boxes (`modules/Drafts.lua`, `modules/Card.lua`, `modules/CardView.lua`, `modules/PartySummary.lua`, `core/WidgetsSetup.lua`), the marks on two Guilds buttons (`core/UI.lua`, `modules/GuildsTab.lua`), the tooltip's cropped profession icons (`modules/UnitTip.lua`), the simulator and test data, the settings files, and what the nine decisions of 2026-12-30 changed. Everything else stands as that bundle has it.
- **Asked for by players:** no open issue names a setting.

## Rows

No row was added or taken away, and no path, type, default or range moved. The library's v1.151.0 changed no composed row. The words and places that changed:

| Path | Was | Is |
|---|---|---|
| `card.click`, `card.menu`, `card.menuModifier` (and the Retail `card.applicants`) | Hooks > Full card | Card > Opening the card |
| `capture.inspect`, `capture.nearby`, `capture.stats`, `capture.reinspect` | Card > Gear | Card > Inspecting |
| `scale`, `alpha` | a sentence on the Better Who window alone | "Covers the Better Who window, the full card, the party summary and its small notice, and the windows opened from a card." |
| `party.minMinutes` | Shortest group to ask about (minutes) | Shortest group (minutes, 0 = any) |
| `tooltip.rating` | Rating, under *Lines, in the order they are shown* | Show rating, under *What the tooltip shows* |
| `global.retention.*` (ten rows) | "Shared by every character." inside the tooltip | opens with "Account-wide: shared by every profile." |

### Host tabs, hooks and buttons

| Page | What | Where | Change |
|---|---|---|---|
| capture | Never record tab: Add a zone | `settings/Pages.lua:45` | the library's save box: Enter or **Add** adds the name, Escape takes it back, and a name not added is there again when the page is drawn |
| data | *Stored history* and the note on the clean-up | `settings/PageRows.lua:708` | declared by a `note` row; it stood in the host's code |
| data | The storage readout, Clean up capital nameplates…, Purge history… | `settings/Pages.lua:225` | the first button ends in an ellipsis |
| general | Reset position | `settings/General.lua:74` | also puts the small notice back |

## Density

Nine pages, one fewer than on 2026-12-30: Hooks is gone. The ceilings are 12 rows a section and 6 sections a tab (options-ui-§34).

| Page | Tab | Section | Rows |
|---|---|---|---|
| card | Opening the card | - | 3 |
| card | Inspecting | - | 4 |
| data | History | Stored history | 0 rows, one note |

The other counts stand. The fullest section has 8 rows and the fullest tab 3 sections. The longest label has 34 characters, against a budget of 40.

## Elements and knobs, new or changed

`F` is a row of `docs/settings-panel.md` `## Fixed by design`. A dash is a gap.

| Element or knob | Where | Value today | Kind | Reached by |
|---|---|---|---|---|
| Better Who window, full card, party summary, windows over the cards: scale and opacity | `settings/General.lua:88` | 1, 100% | size and opacity | `R:scale`, `R:alpha`, live on whatever is open |
| Party summary's small notice: scale and opacity | `modules/PartySummary.lua:390` | 1, 100% | size and opacity | `R:scale`, `R:alpha`, live |
| Party summary's small notice: where it stands | `modules/PartySummary.lua:392` | top center, 160 px down | position | dragged, stored in `party.noticePoint`; Reset position |
| The save box: Save, Saved, unsaved | `core/WidgetsSetup.lua:149` | the library's states and colors | look | `L:W.SaveBox`, tokens |
| A tag just added is green | `modules/Drafts.lua:25`, `modules/CardView.lua:776` | 2 seconds, a tint of 25% | a moment and a wash | the color is `T:sem.good`; the time and the share are — |
| "3 not saved yet" in the party summary's footer | `modules/PartySummary.lua:316` | while there are any | what shows | `T:sem.warn`; an answer to what the player typed, `n/a` as a choice |
| Text not saved, and how long it is kept | `modules/Drafts.lua:24` | until saved, taken back, or a logout | behavior | the standard's rule for typed text, `n/a` |
| The arrow marks on *Guilds* and */who all of* | `core/UI.lua:90` | 12 px | geometry | the internal geometry row, `F` |
| The other fixed values of 2026-12-30 | their files | as they were | - | the twelve rows added to `F` today |

No trigger of a register row has fired.

## Baseline

`KA0S_KIT_CLIENT=forever lua tests/run.lua`: 1376 passed, 0 failed, 1 skipped. `luacheck`: 0 warnings, 0 errors in 203 files. `lua tests/perf.lua`: 45 budget checks, 0 over. The ceilings of `settingsDataOpen` and `settingsDataRedraw` were raised today for the note row (one widget more).
