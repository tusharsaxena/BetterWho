# Better Who: debug coverage, fix list, 2026-12-31

Every row is for WoW Forever, the one client the addon ships on. The newest audit (`docs/audits/2026-12-31`) lists no
debug-logging row. All ten rows of 2026-12-30 are built or listed as untraced, and none came back. DC-25 of 2026-12-28 was ruled *left as it is*, its code
has not changed, and it is not raised again. The numbers below are this bundle's own; the stable ids are what lasts.

## Blocks a release

Nothing.

## Does not block

| Row | Stable id | Flow | Where | Rule |
|---|---|---|---|---|
| DC-1 | `DEBUG:missing:modules/CardView.lua:saveNote` | F12 | `modules/CardView.lua:1373`, `modules/Card.lua:363` | debug-logging-§8 |
| DC-2 | `DEBUG:missing:diagnostics:unsaved text` | F28 | `modules/Diagnostics.lua:46` | debug-logging-§14 |

| Row | Before | After, with an example | Fires | Test | Recommendation |
|---|---|---|---|---|---|
| DC-1 | Nothing when Enter or Save on a note or a tag is refused because test mode or a simulation came or went under the box | `[Store] note on Dae Sunforge not saved: another history is in view`, and the same for a tag; never the words | per event | a save after the history changed, on both; the words are in no line | Yes. The text stays there unsaved with no reason, and it is one line. |
| DC-2 | The report does not say that text typed on a card waits to be saved | `[Diag] typed and not saved: notes=1 tags=0`, counts alone | one line more in the report | the line with none, with a note and with a tag typed; the words are not in it | Yes. "The note I typed is not there" is the likely report now that only Enter and Save store it. |

No line is unsafe: the new ones pass names of players, zones, counts and fixed words, the sink reads every value safely, and nothing is
counted or built for a line while logging is off.

## For LibKa0s

- `DEBUG:unsafe:LibKa0s/Stepper.lua:log` is still there at v1.151.0 (`LibKa0s/Stepper.lua:238`). The owner answered it on
  2026-12-31, and LibKa0s#184 is open for it, so it is not asked again.

## Side findings

None.
