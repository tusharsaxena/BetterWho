# Debug — Ka0s Better Who

## The console

LibKa0s-DebugLog-1.0's console (`core/DebugLogSetup.lua`). `/bwho debug` toggles the window;
`/bwho debug on` and `/bwho debug off` turn logging on and off. The flag is session-only
(`NS.State.debug`, off at every login and `/reload`, never saved) and independent of the window.

## The tags

One line for one thing that happened. A path that repeats writes when its line changes, so the console is quiet while
nothing new happens. With logging off no line is written and no text is built for one.

| Tag | What it says |
|---|---|
| `[Init]` | the start-up summary, whether `/bw` was claimed, a handler or a start or stop step that raised |
| `[Migrate]`, `[Bus]` | a migration that ran; messages refused on the way up |
| `[Set]` | every settings write, and a profile switched, copied or reset |
| `[Test]`, `[Sim]` | test mode on, off, refused or ended by combat; the simulator's own lines |
| `[Who]` | a search: refused and why, started, each query sent, held for the gap, each reply with its rows and its split, a lost or late one, one that is not ours, the guild list, the end; a typed `/who` taken over or left to the game and why; the client's own Who list held off its event and let go |
| `[Hooks]` | a player looked up from the target or a menu; a shift-click on a name taken, or left to the game and why; its reply in chat; a full card another addon asked for, or refused and why |
| `[Capture]` | a target or an inspected player recorded, seen here lately, or left out and why, by name; a group in one line a pass; for nameplates, the mouse and `/who` rows only a reason they are left out, when it is another than last time, your own row in a `/who` answer included |
| `[Store]` | a prune over, with what it removed and how much of that to make room (a cap, or what the file can hold) and not by age or the limit per player; a sighting deleted, a player forgotten, the history purged, the clean-up of capital nameplates counted, run or refused; the other faction's players removed; stars, a tag, a note or *Always keep* changed on a card, and a note or a tag not saved because test mode or a simulation came or went under its box, never the words |
| `[Saved]` | a saved search made, renamed, edited or deleted, by its number; run, or not and why; its run kept or not |
| `[Tooltip]` | why hovers have no block: switched off, a fight, its key |
| `[UI]` | the window shown or closed, a tab changed, a card, a full card, a window over them or the search builder opened, or not and why; a card's button and whether it did anything, without the name when it reaches another player; an export, or its refusal |
| `[State]` | something asked for while the addon is off, and what holds it off |
| `[Reads]` | what a tab's read of the history found, once for each set of filters; one that a fight holds |
| `[Combat]` | both edges of a fight, and whether large reads wait for its end |
| `[Inspect]` | an inspect asked for by hand or not, sent and for whom, held by the client's own inspect window, dropped, unanswered, and one line once its read is over, with whether the talents (`read`, `none spent`, `no answer`) and the PvP figures came; a target not inspected by itself; the statistics behind an inspect, stored, lost, dropped or unanswered; your own character read, with what the game's skill list gave (`skills=12 (1 over the statistics)`: its lines, and the professions it raised on your card; `skills=no list`: none to read), waiting for what, or not read or kept off the History tab and why, when it is another line than last time |
| `[Groups]` | who is with you, as a count with how many joined and left; the place after a loading screen; a pass that could not tell |
| `[Party]` | a run started, entered, left and complete, its bosses, and its summary: due, held by what, asked for, shown, or not and why |
| `[Contact]` | a whisper, an invite, a trade or a duel kept, or not and why. A talk is one line until that changes. Never with whom, nor a word of it |

The library writes `[Cmd]`, `[Cfg]`, `[Launcher]`, `[Lifecycle]`, `[Perf]` and `[TIMING]` (how long a read of a large
history took) itself.

**Never in the trace:** a word of a whisper, a note or a tag, whom a contact was with (a card's whisper, invite, friend and ignore
buttons included), and the name of a saved search. The text of a `/who` search is in it, and so are
the names of players you target, inspect or look up.

**Adding a line.** Hand `NS.Debug` the raw values and let it write them. A text that has to be built first goes behind
`if NS.State.debug then`. What repeats goes through `NS.DebugChanged` with a key of its own. `debugtrace_costs` in
`tests/test_debugtrace.lua` fails on a debug call that builds its text with logging off.

## Not traced on purpose

Ruled on 2026-12-28 by Claude, under the owner's go-ahead for the debug coverage run
(`docs/debug-coverage/2026-12-28/`), but for the last row, the owner's of 2026-12-31 (`docs/debug-coverage/2026-12-30/`).

| Flow | Why it has no line |
|---|---|
| The timed re-read behind an open view | the first read for a set of filters has its line; the rest say the same every few seconds |
| Sorting, folding and filtering rows already in hand | the result is on the screen, and the read behind it has its line |
| Hover tips, and the tooltip block being drawn | a line for each hover; the report counts them, and hovers without a block have a line |
| Each nameplate and each player under the mouse | dozens a second in a city; a reason for leaving them out has a line, and the report counts the rest |
| Dragging and sizing a window | the result is on the screen, and the stored place is a setting |
| The look of the bar on a player's card, once a second | the bar says on the card what was not scanned and why there is no Rescan, and pressing Rescan has its line |

## The diagnostics report

`/bwho diagnostics` and `/bwho debug diagnostics` are the same report (debug-logging-§14). Each run
**appends** to the console, between a start and an end marker carrying the full brand, and turns debug
logging on for the session so the lines after it are caught too. The console opens on the report.

The sections, in order:

- **identity**: the stored and code schema versions, the profile, `enabled`, the stood-down state and
  the holds, then what building the history's key list took at login (`history load`: its time, the memory it
  added and how many people it holds, performance-§14).
- **settings**: every setting that differs from its default, plus `enabled` and the skin always.
- **state**: the window (shown, locked, folded) and test mode; what the capture recorded and left out; how big the history is (its people now; its
  sightings and about how many of the constants its file may hold it takes, as the last prune since the login counted them); how many notes and
  tags are typed and not saved (`typed and not saved`, counts alone); the group and
  its party run; the unit tooltip's block (`unknown`: hovers of a player the history does not know); the `/who` search in hand,
  whether the typed `/who` is taken and the client's own list held; whether a fight holds the reads, and what the History
  tab last read; the inspects (requested, sent, stored, timed out,
  waiting), the nearby ones, the statistics (`asked`, `stored`, `timeouts`, `lost` to someone else's comparison,
  `queued`, and the `people` who have some), how many boss kill figures the last read got of those it asked for (`boss kills in
  the last statistics`) and the talents (`ranks` read this session, `layouts` kept); your own character (`reading`, `waiting` for a fight,
  its turn or the end of test mode, `forgotten` until the next login, a Rescan, or its card is opened again); while stood down, one line saying the
  runtime state was released and nothing else read.
- **integrations**: the client, whether this install holds `/bw`, the simulator (active, panel) and
  the launcher (registered, shown).
- **skin**: the skin engine's version and the stored and applied choice.
- **rejected**: any event the client refused to register.

The library caps the report's lines and wraps each section in a `pcall`, so a section that raises
says so and the rest still print.

## What it does not read or call

The report reads state only. It registers nothing, arms no timer, takes no hold, starts no load and
never prints a secret value.
