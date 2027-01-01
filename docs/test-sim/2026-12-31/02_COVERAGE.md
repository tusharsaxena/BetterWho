# Better Who: test and sim data, coverage, 2026-12-31

T: test mode. S: a scenario. K: a suite alone. M: a smoke row. What is not here is as
[the look of 2026-12-30](../2026-12-30/02_COVERAGE.md) left it.

| What a player sees | Before | After |
|---|---|---|
| Party summary: everyone fits | T, S:party | S:party |
| Party summary: more people than rows, the scroll bar and "4 of N shown" | K, M:PARTY-31 | T (TS-1) |
| Party summary: a line of tags cut to "+N" | K, M:CARD-71 | T (TS-2) |
| A tag in the Bad color | K | T (TS-2) |
| A tag in the Good, Caution and info colors | T | same |
| A note longer than its box | none | T (TS-3) |
| A note or a tag typed and not saved, Save, the green after it, the footer's count | T, by typing on a sample player | same |
| The small notice, and dragging it | S:party, with *Show as* on Small notice | same |
| Master scale and Master opacity on what is open | T | same |
| The Guilds arrows, the profession icons | T, S:group | same |

Not seen in either mode, and why: the trace and the diagnostics report draw nothing on a window, and a card or an export refused
leaves only its line.

## The three counts (preview-mode, *Kept current at every release*)

- **Coverage:** three gaps, closed (TS-1 to TS-3).
- **Currency:** no item, statistic, enchant, talent or map id was added, and the TOC still says 16001, the client they were checked against.
  "Barrow Deeps" is WoW Forever's 10-player raid as `defaults/Statistics.lua` has it from the client's tables.
- **Fidelity:** all six scenarios play to their end, and every field of the data still has a reader. No break.

preview-mode's rules hold: the strip on every window, the refusals, nothing sent, nothing saved, the panel on every start, sample names
from the library alone. The standard has not changed since the last look.
