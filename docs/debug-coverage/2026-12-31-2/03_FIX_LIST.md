# Better Who: debug coverage, fix list, 2026-12-31, second pass

The row is for WoW Forever, the one client the addon ships on. The newest audit (`docs/audits/2026-12-31-2`) lists no
debug-logging row. Both rows of the first pass are built and neither came back. DC-25 of 2026-12-28 was ruled *left as it is*, its
code has not changed, and it is not raised again. The number below is this bundle's own; the stable id is what lasts.

## Blocks a release

Nothing.

## Does not block

| Row | Stable id | Flow | Where | Rule |
|---|---|---|---|---|
| DC-1 | `DEBUG:missing:modules/Self.lua:overlaySkills` | F31 | `modules/Self.lua:227` | debug-logging-§8 |

| Row | Before | After, with an example | Fires | Test | Recommendation |
|---|---|---|---|---|---|
| DC-1 | `[Inspect] read your own character: 1 tries, 0 slots pending`, the same line whether or not the game's skill list answered | `[Inspect] read your own character: 1 tries, 0 slots pending, skills=12 (1 over the statistics)`, and `skills=no list` when the game has none to give | on change, as today; no line more | a read with a raised skill, one with none raised and one with no skill list; 100 reads the same write one line; nothing is counted while logging is off | Yes. A profession behind on one's own card was a real report today, and the log could not have explained it. |

No line is unsafe: the new ones pass names of players, counts and fixed words, the sink reads every value safely, and nothing is
counted or built for a line while logging is off.

## For LibKa0s

- `DEBUG:unsafe:LibKa0s/Stepper.lua:log` is still there at v1.152.0 (`LibKa0s/Stepper.lua:238`). The owner answered it on
  2026-12-31, and LibKa0s#184 is open for it, so it is not asked again.

## Side findings

- Forgotten, your own character stays out "until the next login or a Rescan from its card" (`modules/Self.lua:22`,
  `docs/data-flow.md:315`). Since d3f7fda the window's card reads you each time it opens (`modules/Card.lua:473`), so opening your
  own card, from a `/who` row for example, puts you back in the history as well. The fakes show it (`+4 own card: forgotten, then
  opened`). Either the two texts or the behavior is out of date.
