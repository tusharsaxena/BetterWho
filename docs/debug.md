# Debug — Ka0s Better Who

## The console

LibKa0s-DebugLog-1.0's console (`core/DebugLogSetup.lua`). `/bwho debug` toggles the window;
`/bwho debug on` and `/bwho debug off` turn logging on and off. The flag is session-only
(`NS.State.debug`, off at every login and `/reload`, never saved) and independent of the window.
Lines are tag-first: `[Set]` (the write seam), `[Test]` (test mode), `[Init]` (start-up, including
whether `/bw` was claimed), `[Migrate]`, `[Bus]`, plus the library's own `[Cmd]`, `[Cfg]`,
`[Launcher]` and `[Lifecycle]` lines.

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
