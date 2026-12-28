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
| `[Hooks]` | a player looked up from the target or a menu; a shift-click on a name taken, or left to the game and why; its reply in chat |
| `[Capture]` | a target or an inspected player recorded, seen here lately, or left out and why, by name; a group in one line a pass; for nameplates, the mouse and `/who` rows only a reason they are left out, when it is another than last time |
| `[Store]` | a prune over, with what it removed; a sighting deleted, a player forgotten, the history purged, the clean-up of capital nameplates counted, run or refused; the other faction's players removed |
| `[UI]` | the window shown or closed, a tab changed, a card, a full card, a window over them or the search builder opened, or not and why; a card's button and whether it did anything; an export |
| `[State]` | something asked for while the addon is off, and what holds it off |
| `[Reads]` | what a tab's read of the history found, once for each set of filters; one that a fight holds |
| `[Combat]` | both edges of a fight, and whether large reads wait for its end |
| `[Inspect]` | an inspect asked for by hand or not, sent and for whom, held by the client's own inspect window, dropped, unanswered, and one line once its read is over; a target not inspected by itself; the statistics behind an inspect, stored, lost, dropped or unanswered |
| `[Groups]` | who is with you, as a count with how many joined and left; the place after a loading screen; a pass that could not tell |
| `[Party]` | a run started, entered, left and complete, its bosses, and its summary: due, held by what, asked for, shown, or not and why |
| `[Contact]` | a whisper, an invite, a trade or a duel kept, or not and why. Never with whom, nor a word of it |

The library writes `[Cmd]`, `[Cfg]`, `[Launcher]`, `[Lifecycle]`, `[Perf]` and `[TIMING]` (how long a read of a large
history took) itself.

## The diagnostics report

`/bwho diagnostics` and `/bwho debug diagnostics` are the same report (debug-logging-§14). Each run
**appends** to the console, between a start and an end marker carrying the full brand, and turns debug
logging on for the session so the lines after it are caught too. The console opens on the report.

The sections, in order:

- **identity**: the stored and code schema versions, the profile, `enabled`, the stood-down state and
  the holds, then what building the history's key list took at login (`history load`: its time, the memory it
  added and how many people it holds, performance-§14).
- **settings**: every setting that differs from its default, plus `enabled` and the skin always.
- **state**: the window (shown, locked, folded) and test mode; the inspects (requested, sent, stored, timed out,
  waiting), the nearby ones, the statistics (`asked`, `stored`, `timeouts`, `lost` to someone else's comparison,
  `queued`, and the `people` who have some), how many boss kill figures the last read got of those it asked for (`boss kills in
  the last statistics`) and the talents (`ranks` read this session, `layouts` kept); while stood down, one line saying the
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
