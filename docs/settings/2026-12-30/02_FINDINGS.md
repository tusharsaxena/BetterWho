# Settings review findings: Ka0s Better Who, 2026-12-30

## Coverage now

WoW Forever only. The coverage is good: every main feature has its switch, and the register was kept up from the start.

| Mark | Elements and knobs |
|---|---|
| A row, a token, the library, or dragged | 16 |
| Fixed by design, trigger not fired | 7 |
| Not covered and not registered | 14 (2 worth building, 12 for the register) |
| Cannot apply (sounds: there are none) | 1 |

## Missing (SC)

- **SC-1 (P2). The party summary's small notice cannot be moved.** `modules/PartySummary.lua:395`. It stands 160 px under the top of the screen, and no drag, row or reset reaches it. Its window can be dragged and keeps its place. options-ui-§25 (size and position). The library's toast already takes a place and a drag.
- **SC-2 (P2). A change of *Master scale* or *Master opacity* misses what is open.** `settings/General.lua:88`. Only the Better Who window follows at once. An open full card, party summary, or window over the cards keeps its old size and opacity until it is closed and opened. The notice never follows *Master opacity* at all. options-ui-§28 (live apply), §25.
- **SC-3 (P3). Twelve fixed values are not on the register.** options-ui-§27. They are the dashes in `01_INVENTORY.md` that SC-1 and SC-2 do not cover, and `03_PROPOSAL.md` drafts their rows. The register's last lines also still call it a draft that waits for a coverage run, and name a folder that is gone (`docs/settings-panel.md:154`).

## Misplaced (SL)

- **SL-1. The Hooks page is named after the code.** `settings/Pages.lua:244`. "Hooks" is what the module is called (`modules/Hooks.lua`). A player looks for how to open a card, and the Card page is already there, with one tab. options-ui-§31.
- **SL-2. The Card page's *Gear* tab holds more than gear.** `settings/PageRows.lua:486`. Its four rows decide when players are inspected and whether their statistics are read; talents and PvP figures come the same way. options-ui-§31 (every row sits where its section's name says).
- **SL-3. *Rating* sits under *Lines, in the order they are shown*, and is no line.** `settings/PageRows.lua:636`. The stars stand beside the title and cannot be ordered. options-ui-§31.
- **SL-4. *Stored history* is a heading the page builds by hand.** `settings/Pages.lua:221`. options-ui-§7 has a heading declared by a row, and §21 has no built heading over the storage readout.

## Badly worded (SR)

### General > Master controls

- **SR-1.** *Master scale* and *Master opacity* (`scale`, `alpha`) read "Scales the whole addon's display. Scales the Better Who window." The second sentence narrows the first, and both rows also reach the full card, the party summary and the windows over the cards. `settings/General.lua:71`. options-ui-§32.
- **SR-2.** *Reset position* says that the full card goes back to the center, and leaves out the party summary, which it also resets. `settings/General.lua:74`. options-ui-§32.

### Party Summary > General

- **SR-3.** *Shortest group to ask about (minutes)* (`party.minMinutes`) goes down to 0, which means every group. The label does not say so. `settings/PageRows.lua:612`. options-ui-§21 (a sentinel shares the parenthesis).

### Tooltip > General

- **SR-4.** *Rating* (`tooltip.rating`) is a check box that shows something, so the glossary has it as *Show rating*. `settings/PageRows.lua:636`. options-ui-§33.

### Data > History

- **SR-5.** All ten rows (`global.retention.*`) are account-wide and say "Shared by every character." in the middle of the tooltip. The standard has them open with "Account-wide: shared by every profile." `settings/PageRows.lua:657`. options-ui-§21, §30, §32.
- **SR-6.** *Clean up capital nameplates* opens a confirmation and has no closing "…". `settings/Pages.lua:225`. options-ui-§21.

Every other label, unit, default sentence, tail and gray state was read and holds. No label is over 40 characters.

## Upstream items

None. The *Window* tab's "(s)" is the exception the standard records.

## Side findings

- `docs/settings-panel.md` and several smoke steps call the composed rows *Scale*, *Opacity*, *Fade windows*, *Fade in* and *Fade out*. On screen they are *Master scale*, *Master opacity*, *Fade windows and displays*, *Fade-in duration (s)* and *Fade-out duration (s)*. For `/dev-copilot:sync-docs`.
- The newest audit's BW-021 already holds the stale folder name at `docs/settings-panel.md:154`. Whichever is applied first clears it.

## Taste notes

- *Reply timeout (seconds)* uses a word the glossary lists against *Delay*. This is no delay: it is how long to wait before giving up, and the glossary has no entry for that. It stays, and is noted for the next standard release.
- *Groups it takes* and *Times seen it takes* read well beside their check boxes but say little on their own in the slash list.
- *Recruit* is a page with one row.

## For another part

None. All three parts ran.

## Carried forward

Nothing. This is the first bundle.
