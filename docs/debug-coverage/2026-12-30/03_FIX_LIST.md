# Better Who: debug coverage, fix list, 2026-12-30

Every row is for WoW Forever, the one client the addon ships on. The newest audit (`docs/audits/2026-12-30`) lists no
debug-logging row. DC-25 of 2026-12-28 was ruled *left as it is*, its code has not changed, and it is not raised again. The
numbers below are this bundle's own; the stable ids are what lasts.

## Blocks a release

| Row | Stable id | Flow | Where | Rule |
|---|---|---|---|---|
| DC-1 | `DEBUG:unsafe:modules/Self.lua:step` | F24 | `modules/Self.lua:195` | debug-logging-§4 |

| Row | Before | After, with an example | Fires | Test | Recommendation |
|---|---|---|---|---|---|
| DC-1 | The pending gear slots are counted in a loop before the debug line's gate, at the end of every read of your own character, with logging off too | The count stands behind `NS.State.debug`. The line reads the same | per read | logging off, a read of your own character counts no slots for the trace | Yes. A debug line must do no work while logging is off, and it is a one-line guard. |

## Does not block

| Row | Stable id | Flow | Where | Rule |
|---|---|---|---|---|
| DC-2 | `DEBUG:noise:modules/Self.lua:step` | F24 | `modules/Self.lua:195` | debug-logging-§9 |
| DC-3 | `DEBUG:missing:modules/Self.lua:held` | F24 | `modules/Self.lua:71` | debug-logging-§8 |
| DC-4 | `DEBUG:missing:modules/Inspect.lua:traceRead` | F14 | `modules/Inspect.lua:417` | debug-logging-§8 |
| DC-5 | `DEBUG:missing:modules/Capture.lua:FromWho` | F6 | `modules/Capture.lua:224` | debug-logging-§8 |
| DC-6 | `DEBUG:missing:modules/API.lua:OpenCard` | F25 | `modules/API.lua:28` | debug-logging-§8 |
| DC-7 | `DEBUG:missing:modules/Store.lua:Prune` | F7 | `modules/Store.lua:1339` | debug-logging-§8 |
| DC-8 | `DEBUG:missing:diagnostics:history size` | F7 | `modules/Diagnostics.lua:37` | debug-logging-§14 |
| DC-9 | `DEBUG:missing:modules/Reads.lua:SameWorld` | F27 | `modules/Reads.lua:50` | debug-logging-§8 |
| DC-10 | `DEBUG:missing:modules/ScanBar.lua:Look` | F26 | `modules/ScanBar.lua:82` | debug-logging-§8 |

| Row | Before | After, with an example | Fires | Test | Recommendation |
|---|---|---|---|---|---|
| DC-2 | `[Inspect] read your own character: 1 tries, 0 slots pending` after every read: 100 lines for 100 reads that found the same | The same line, written only when it says something else than last time | on change; takes the steady state from 100 lines to 0 | 100 reads with nothing changed write one line | Yes. Every gear or skill event can bring another copy, up to one in 10 seconds. |
| DC-3 | Nothing when the read of your own character waits, is refused or keeps no sighting (`modules/Self.lua:71`, `:87`, `:108`, `:199`) | `[Inspect] your own character waits: in combat`, `... waits: test mode or a simulation`, `... waits: the guild is not known yet`, `... not read: forgotten until the next login`, `... not read: its name cannot be read yet`, `... no sighting: nobody is recorded in this zone (Westfall)`; and in the report `own character reading=false waiting=false forgotten=true` | on change; one line more in the report | each reason played; 100 passes write nothing more | Yes. Without it, "I am not in my own history" cannot be explained. |
| DC-4 | `[Inspect] read Dae Sunforge: stored, 2 tries, 0 slots pending` | `[Inspect] read Dae Sunforge: stored, 2 tries, 0 slots pending, talents=no answer, pvp=true` (talents: read, none spent, no answer) | per inspect; no new line | a read with trees, one with no point spent and one with no answer | Yes. The card now says what was not scanned, and the log cannot say why. |
| DC-5 | `[Capture] who not recorded: no other player there, or their name cannot be read` for your own row in a `/who` answer | `[Capture] who not recorded: your own character` | on change; no new line | a `/who` answer with your own row | Yes. The line that is there now is wrong. |
| DC-6 | Nothing when another addon asks for a card and is refused | `[Hooks] full card for another addon refused: stood down`, `... refused: no player's name` | per event | both refusals played, the name in neither | Yes. Chat Sorter's button uses it, and a click that does nothing leaves no trace. |
| DC-7 | `[Store] prune over: 21 people and 40 sightings removed, 1204 people left` | `[Store] prune over: 21 people (18 to make room) and 40 sightings (0 to make room) removed, 1204 people left` | once per prune; no new line | a prune by age, one over a cap and one over the file's budget | Yes. It answers why a history shrinks that is set to keep 90 days. |
| DC-8 | The report gives the people at login alone, and nothing of the sightings or of the file's budget | `[Diag] history people=1204; at the last prune sightings=5310 constants=9500 of 200000`, from what the last prune counted | one line more in the report | the line after a prune, before any prune, and none while stood down | Yes. A file past the limit does not load, so a report should show how near it is. The prune has the figures already. |
| DC-9 | Nothing. The export window alone says that the rows changed | `[UI] export refused: test mode or a simulation came or went under it` | per event | an export under way as test mode starts | Yes. It is a refusal, and the log should name its reason. |
| DC-10 | Nothing: the bar's look, once a second, has no line and is not on the list of flows left untraced | A row in `docs/debug.md`, *Not traced on purpose*: the bar says on the screen what is missing and why there is no Rescan, and the press of Rescan has its line | never | none | Yes, leave it untraced. The bar shows its own state on the card. |

No line is unsafe because of a secret value or of personal data: the new ones pass names of players, counts and fixed words,
and the sink reads every value safely.

DC-1 to DC-3 share one place and can be built together.

## For LibKa0s

- `DEBUG:unsafe:LibKa0s/Stepper.lua:log`: `LibKa0s/Stepper.lua:238` still builds its `[TIMING]` text before it calls the host's
  `debug`, so a finished read formats a line while logging is off. The 2026-12-28 bundle found it at v1.147.0, and it is the
  same at v1.150.0. No open or closed LibKa0s issue was found for it.

## Side findings

None.
