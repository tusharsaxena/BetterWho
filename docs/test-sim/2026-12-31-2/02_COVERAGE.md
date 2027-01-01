# Better Who: test and sim data, coverage, second look of 2026-12-31

T: test mode. S: a scenario. K: a suite alone. M: a smoke row. What is not here is as [the first look](../2026-12-31/02_COVERAGE.md) left it.

| What a player sees | Before | After |
|---|---|---|
| Your own card: professions as they are now, a read at each opening | live; K | same, see below |
| Your own card's bar while test mode or a simulation holds the read | not covered, though a case's name said so | K (TS-1) |
| The box of a note or a tag, its bottom line, what is not saved | T, by typing on a sample player | same |
| Professions on anyone else's card | T, S:group | same |

**Your own character is in neither mode, and why.** The sample "you" is somebody else on purpose (preview-mode, *Sample characters*), and the
read of the real one waits until the mode is over (`modules/Self.lua`). The line in the log and the report's count draw nothing on a window.

## The three counts (preview-mode, *Kept current at every release*)

- **Coverage:** one gap, in the suites alone, closed (TS-1).
- **Currency:** no sample id was added, and the TOC still says 16001. The skill line ids that came in are used on your own character only.
- **Fidelity:** all six scenarios play to their end, every Compat member is behind the simulator's seam, the two new ones too, and every field
  of the data still has a reader. No break.

preview-mode's rules hold: the strip on every window, the refusals, nothing sent, nothing saved, the panel on every start, sample names
from the library alone.
