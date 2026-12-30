# Better Who: test and sim data, coverage, 2026-12-30

T: test mode. S: a scenario. K: a suite alone. M: a smoke row. What is not here is as
[the look of 2026-12-28](../2026-12-28/02_COVERAGE.md) left it.

| What a player sees | Before | After |
|---|---|---|
| Bar: not scanned, too far away | T, S:scan | same |
| Bar: incomplete, with Rescan and without | T, S:scan | same |
| Bar: scanning | S:scan, after Rescan | same |
| Bar: the other faction | K, M:CARD-68 | S:scan (TS-3) |
| Bar: in a fight | K, M:CARD-67 | same, neither mode runs in a fight |
| Blocks: no talent points, professions, bosses or PvP | T, S:scan | same |
| Block: Nothing counted yet | K | S:scan (TS-4) |
| Block: No gear worn | K | same: the game cannot tell this of anyone but you |
| Blocks: Statistics are turned off | T, with the setting off | same |
| Someone else who has a name you know | K | S:scan (TS-5) |
| A player of the other faction left out of the history | K, M | S:scan (TS-3) |
| A target recorded in `scan`; group members recorded as they join, in `group` and `party` | said, and did not happen | S (TS-1) |
| History and Guilds: the 30 and 90 day filters | T, but nobody was that old | T (TS-2) |
| An export of samples and its strip, the heatmap | T | same |
| Your own character's card and tooltip | live, seconds after login; K, M | same, see below |
| A history over its limits | K | same: a prune shows nothing but fewer rows |
| A card another addon asks for | K | same: it is the card of any other way in, and it ends both modes first |

Every row can now be seen in test mode, in a scenario or live, or says why it cannot.

**Events with no scenario step, and why.** Your own character's read: it is the real character's, so it waits until a simulation is over
(`modules/Self.lua`). `OpenCard` and the menu entries: they end a simulation before they open anything.

## The three counts (preview-mode, *Kept current at every release*)

- **Coverage:** four gaps, closed (TS-2 to TS-5).
- **Currency:** the items, statistics, enchants, talents and places are those checked on 2026-12-26 to 2026-12-28 against
  Forever 16001, still the TOC's number. None was added, and none was looked up again.
- **Fidelity:** all six scenarios play to their end. One break, closed (TS-1).

preview-mode's rules hold: the strip on every window, the refusals, nothing sent, nothing saved (the byte-identical case covers all six
scenarios), the panel on every start, and sample names from the library alone. Its text changed since v2.149.0 only in who runs this look.
