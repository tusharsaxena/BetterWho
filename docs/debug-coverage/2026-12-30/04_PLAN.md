# Better Who: debug coverage, plan, 2026-12-30

Status: building

## The rulings

**2026-12-31, the owner:** all ten rows as recommended. DC-1 to DC-9 are built; DC-10 stays untraced and is listed in
`docs/debug.md`. The questions and answers are in `docs/pre-release-checklist/attempt.json`, under the step `debug`. The
library's row (*For LibKa0s*) was answered yes as well, and is the main session's to report.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:unsafe:modules/Self.lua:step` | build | `debugtrace_self_costs` | none: nothing to see in the game | |
| DC-2 | `DEBUG:noise:modules/Self.lua:step` | build | `debugtrace_self_quiet` | DIAG-13 | |
| DC-3 | `DEBUG:missing:modules/Self.lua:held` | build | `debugtrace_self_held`, `debugtrace_report` | DIAG-13 | |
| DC-4 | `DEBUG:missing:modules/Inspect.lua:traceRead` | build | `debugtrace_inspect_talents` | DIAG-14 | |
| DC-5 | `DEBUG:missing:modules/Capture.lua:FromWho` | build | `debugtrace_seen_self` | DIAG-14 | |
| DC-6 | `DEBUG:missing:modules/API.lua:OpenCard` | build | `debugtrace_api` | DIAG-14 | |
| DC-7 | `DEBUG:missing:modules/Store.lua:Prune` | build | `debugtrace_prune`, `debugtrace_prune_room` | DIAG-15 | |
| DC-8 | `DEBUG:missing:diagnostics:history size` | build | `debugtrace_size` | DIAG-15 | |
| DC-9 | `DEBUG:missing:modules/Reads.lua:SameWorld` | build | `debugtrace_export` | none: the test plays it, and the export window shows its words | |
| DC-10 | `DEBUG:missing:modules/ScanBar.lua:Look` | untraced on purpose, listed in `docs/debug.md` | none | none | |

## The session measured again

| | Before | After |
|---|---|---|
| Lines in a normal session, the added steps included | 183 | |
| Lines in a steady state of 100 passes | 100 | |
| Lines in the diagnostics report | 51 | |
