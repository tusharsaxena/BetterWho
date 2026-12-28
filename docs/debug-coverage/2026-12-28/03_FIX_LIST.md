# Better Who: debug coverage, fix list, 2026-12-28

Every row is for WoW Forever, the one client the addon ships on. No row is in the newest audit
(`docs/audits/2026-12-27`), and no earlier bundle exists. "Per event" is one line for one thing that happened; "on change"
goes through the console's change gate, so a repeat of the same line is not written.

## Blocks a release

| Row | Stable id | Flow | Where | Rule |
|---|---|---|---|---|
| DC-1 | `DEBUG:unsafe:modules/WhoRunner.lua:onTimeout` | F3 | `modules/WhoRunner.lua:143`, `:441` | debug-logging-§4 |
| DC-2 | `DEBUG:unsafe:modules/Inspect.lua:store` | F14 | `modules/Inspect.lua:386` | debug-logging-§4 |
| DC-3 | `DEBUG:unsafe:core/BetterWho.lua:OnSharedFeatureEvent` | F23 | `core/BetterWho.lua:49`, `:64`, `core/Bus.lua:51`, `core/WidgetsSetup.lua:252`, `modules/Inspect.lua:425`, `:468`, `modules/InspectStats.lua:260`, `modules/Sim.lua:128` | debug-logging-§4 |
| DC-4 | `DEBUG:missing:modules/WhoRunner.lua:Start` | F3, F4 | `modules/WhoRunner.lua:135-470` | debug-logging-§8 |
| DC-5 | `DEBUG:missing:modules/Capture.lua:FromUnit` | F6 | `modules/Capture.lua:187`, `:224`, `:245` | debug-logging-§8 |
| DC-6 | `DEBUG:missing:modules/Store.lua:Prune` | F7 | `modules/Store.lua:1185` | debug-logging-§8 |
| DC-7 | `DEBUG:missing:modules/Store.lua:Forget` | F8 | `modules/Store.lua:1216`, `:1234`, `:1250`, `modules/StoreClean.lua:121`, `:153`, `settings/PageRows.lua:394` | debug-logging-§8 |
| DC-8 | `DEBUG:missing:modules/Window.lua:Show` | F9 | `modules/Window.lua:524`, `modules/MainWindow.lua:308`, `:354`, `modules/Popup.lua:182`, `modules/Modal.lua:202`, `modules/SearchBuilder.lua:745` | debug-logging-§8 |
| DC-9 | `DEBUG:missing:modules/HistoryTab.lua:landRead` | F10 | `modules/HistoryTab.lua:206`, `:842`, `modules/InsightsTab.lua:126`, `:564`, `modules/GuildsTab.lua:164` | debug-logging-§8, §9 |
| DC-18 | `DEBUG:missing:modules/WhoHook.lua:OnSlashWho` | F5 | `modules/WhoHook.lua:82`, `:119` | debug-logging-§8 |

| Row | Before | After, with an example | Fires | Test |
|---|---|---|---|---|
| DC-1 | The query is written out again before the gate, each time | The runner keeps the text it sent and passes it | per event | logging off, a lost and a foreign reply write out no query of their own |
| DC-2 | The slots are counted and the key turned to text before the gate, at every step of a read | The count is taken from the read when it ends, behind the gate (with DC-24) | per event | logging off, nothing on a debug call's lines is called |
| DC-3 | Values are turned to text, or joined, before the gate; the sink does that itself, safely | The values are passed as they are; the one join stands behind the flag | as today | every debug call of the addon is read: no text is built in one outside the flag |
| DC-4 | Nothing | `[Who] search: n-"Be" (1 queries)`, `[Who] sent 1 of 1: n-"Be"`, `[Who] reply: 50 rows of 90 listed, 50 people so far, split into 2, 2 queries left`, `[Who] search refused: no query`, `[Who] search over: 50 people, 2 of 3 queries sent, stopped=true, floor=false`, `[Who] guild list: 40 people (all)`, `[Who] no guild list: it came and could not be read` | per event, two per query | each end played, its line read |
| DC-5 | Nothing | `[Capture] target Dae recorded`, `[Capture] target Dae not recorded: a zone nobody is recorded in (Westfall)`, `[Capture] nameplate not recorded: the other faction`, `[Capture] group of 4: 1 new, 3 seen lately` | on change: a target by name, a crowd by reason | each reason played; 100 passes write nothing more |
| DC-6 | Nothing | `[Store] prune over: 12 people and 340 sightings removed, 1204 people left` | once per prune | a prune that removes, and one that does not |
| DC-7 | Nothing | `[Store] forgot Dae Sunforge`, `[Store] one sighting of Dae Sunforge deleted`, `[Store] history purged, everyone=false: 9 of 1204 people kept`, `[Store] purge refused: test mode or a simulation is on`, `[Store] capital nameplates removed: 88 sightings, 20 players` | per event | each played |
| DC-8 | Nothing | `[UI] window shown (tab=history folded=false)`, `[UI] window closed`, `[UI] tab search -> history`, `[UI] card of Dae Sunforge`, `[UI] full card of Dae Sunforge`, `[UI] BetterWhoGear of Dae Sunforge: nothing to show` | per event | each played |
| DC-9 | Nothing for a history that fits one step; the time alone for a larger one | `[UI] History read: 12 of 40 players shown, 90 sightings`, `[UI] History read held by the fight: rows on show kept` | when a view is opened or its filter changed; a re-read behind the same view is silent | one line for the read, none for 100 stale re-reads |
| DC-18 | Nothing | `[Who] typed /who taken over: n-De`, `[Who] typed /who left to the game: Replace /who output is off`, `[Who] Blizzard's Who list held shut` | per event | each way played |

## Does not block

| Row | Stable id | Flow | Where | Rule |
|---|---|---|---|---|
| DC-10 | `DEBUG:missing:settings/Schema.lua:format:capture.zones` | F11 | `settings/Schema.lua:187` | debug-logging-§10 |
| DC-11 | `DEBUG:missing:modules/StoreNotes.lua:SetRating` | F12 | `modules/StoreNotes.lua:33-153` | debug-logging-§8 |
| DC-12 | `DEBUG:missing:modules/Saved.lua:Run` | F13 | `modules/Saved.lua:349`, `:382`, `:410`, `:655`, `:671` | debug-logging-§8, §10 |
| DC-13 | `DEBUG:missing:modules/Inspect.lua:Request` | F14 | `modules/Inspect.lua:446`, `:711`, `modules/InspectWhen.lua:125` | debug-logging-§8 |
| DC-14 | `DEBUG:missing:modules/InspectStats.lua:pump` | F15 | `modules/InspectStats.lua:249`, `:270`, `:324`, `:333` | debug-logging-§8 |
| DC-15 | `DEBUG:missing:modules/PartyRun.lua:ask` | F16 | `modules/PartyRun.lua:116`, `:126`, `:168`, `:193`, `:421`, `:494`, `:509`, `modules/PartySummary.lua:469`, `:493`, `:500` | debug-logging-§8 |
| DC-16 | `DEBUG:missing:modules/Groups.lua:Sync` | F17 | `modules/Groups.lua:100`, `:173` | debug-logging-§8 |
| DC-17 | `DEBUG:missing:modules/Contacts.lua:keep` | F18 | `modules/Contacts.lua:46` | debug-logging-§8 |
| DC-19 | `DEBUG:missing:modules/Reads.lua:setFight` | F19 | `modules/Reads.lua:133` | debug-logging-§8 |
| DC-20 | `DEBUG:missing:modules/Hooks.lua:LookUpTarget` | F20 | `modules/Hooks.lua:121`, `:160`, `:171`, `modules/Card.lua:180` | debug-logging-§8 |
| DC-21 | `DEBUG:missing:diagnostics:who` | F3, F5, F10 | `modules/Diagnostics.lua:26` | debug-logging-§14 |
| DC-22 | `DEBUG:missing:core/LifecycleSetup.lua:StoodDownRefusal` | F2 | `core/LifecycleSetup.lua:16` | debug-logging-§8 |
| DC-23 | `DEBUG:missing:modules/UnitTip.lua:OnUnit` | F21 | `modules/UnitTip.lua:556` | debug-logging-§8 |
| DC-24 | `DEBUG:noise:modules/Inspect.lua:store` | F14 | `modules/Inspect.lua:386` | debug-logging-§9 |
| DC-25 | `DEBUG:noise:modules/Reads.lua:New` | F10 | `modules/Reads.lua:67` | debug-logging-§9 |

| Row | Before | After, with an example | Fires | Test |
|---|---|---|---|---|
| DC-10 | The value is a memory address | `[Set] capture.zones = Westfall, Durotar` | per write | the names are in the line, no address is |
| DC-11 | Nothing | `[Store] stars of Dae Sunforge: 4`, `[Store] note of Dae Sunforge saved` (never its words) | per event | each played; the note's words are nowhere in the console |
| DC-12 | Nothing | `[Saved] made #3 Mine`, `[Saved] run of #3: 12 found`, `[Saved] run of #3 not compared: the search was stopped` | per event | each played |
| DC-13 | Nothing until a reply | `[Inspect] asked for Dae by hand`, `[Inspect] sent for Dae (by hand)`, `[Inspect] target not inspected: inspected within the hour` | per inspect sent; a target's refusal on change | each reason; 100 times the same target writes nothing more |
| DC-14 | Nothing | `[Inspect] statistics of Dae: no answer after 5 s`, `[Inspect] statistics of Dae put off: someone else's comparison` | per event | each end played |
| DC-15 | Nothing | `[Party] dungeon run in Blackmaw Hold`, `[Party] summary skipped: nobody was there for 5 min`, `[Party] summary waits: in combat`, `[Party] summary of Blackmaw Hold: 3 players` | per event; the wait on change | each end played |
| DC-16 | Nothing | `[Groups] 4 with you: 1 joined, 0 left`, `[Groups] now in Blackmaw Hold` | on change | a group formed and left; 100 passes write nothing more |
| DC-17 | Nothing | `[Contact] whisper with Zul: kept`, `[Contact] whisper with Zul not kept: a never-record zone` (never its words) | on change | each reason; the words are nowhere in the console |
| DC-19 | Nothing | `[Combat] entered: large reads held=true`, `[Combat] left` | per edge | both edges |
| DC-20 | A shift-click alone | `[Hooks] look up refused: no player is targeted`, `[Hooks] shift-click left to the game: a chat box is open`, `[UI] card button invite for Dae: done=false` | per click | each played |
| DC-21 | Nothing | `who search running=true waiting=false sent=1 of 3 found=50 ...`, `who hook wrapped=true list held shut=true ...`, `fight=false reads held=false`, `History players=12 of 40 loading=false`, and `nobody known=` on the tooltip's line | five lines in the report | the report names them, and none while stood down |
| DC-22 | A chat line alone | `[State] refused while off: disabled` | per event | the window asked for while off |
| DC-23 | Nothing | `[Tooltip] no block: off in a fight` | on change | the reason; 100 fills write nothing more |
| DC-24 | A line at every step of one read, up to six | One line when the read ends: `[Inspect] read Dae Sunforge: stored, try 2, 0 slots pending` | per inspect | one line for a read of several steps |
| DC-25 | The library's time of each re-read of a large history, at most one in two seconds while a tab is open | Leave it: silencing it loses the times, which nothing else has | per re-read | none |

**Better left untraced** (to go in `docs/debug.md` with the ruling): the timed re-read behind a view that is already
open; sorting, folding and filtering rows in hand; hover tips and the block's own drawing; each single nameplate and
mouseover; dragging and sizing.

## For LibKa0s

- `LibKa0s/Stepper.lua:236` builds its `[TIMING]` text before it calls the host's `debug`, so every finished read formats
  a line while logging is off. The library cannot see the host's flag there. `Options.lua`, `Slash.lua`, `Lifecycle.lua`
  and `Launcher.lua` join their lines the same way, but only once per press or edge.

## Side findings

- `modules/WhoRunner.lua:166`: when the client cannot be asked for the guild list, the line says none came after five
  seconds, though nothing was waited for. DC-4 corrects the words. The search itself behaves.
