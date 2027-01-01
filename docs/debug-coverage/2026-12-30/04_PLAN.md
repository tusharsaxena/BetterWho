# Better Who: debug coverage, plan, 2026-12-30

Status: closed

## The rulings

**2026-12-31, the owner:** all ten rows as recommended. DC-1 to DC-9 are built; DC-10 stays untraced and is listed in
`docs/debug.md`. The questions and answers are in `docs/pre-release-checklist/attempt.json`, under the step `debug`. The
library's row (*For LibKa0s*) was answered yes as well, and is the main session's to report.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:unsafe:modules/Self.lua:step` | build | `debugtrace_self_costs` | none: nothing to see in the game | 95d8ecf |
| DC-2 | `DEBUG:noise:modules/Self.lua:step` | build | `debugtrace_self_quiet` | DIAG-13 | 95d8ecf |
| DC-3 | `DEBUG:missing:modules/Self.lua:held` | build | `debugtrace_self_held`, `debugtrace_report` | DIAG-13 | 95d8ecf |
| DC-4 | `DEBUG:missing:modules/Inspect.lua:traceRead` | build | `debugtrace_inspect_talents` | DIAG-14 | ea8f8c2 |
| DC-5 | `DEBUG:missing:modules/Capture.lua:FromWho` | build | `debugtrace_seen_self` | DIAG-14 | ea8f8c2 |
| DC-6 | `DEBUG:missing:modules/API.lua:OpenCard` | build | `debugtrace_api` | DIAG-14 | ea8f8c2 |
| DC-7 | `DEBUG:missing:modules/Store.lua:Prune` | build | `debugtrace_prune`, `debugtrace_prune_room` | DIAG-15 | 0071545 |
| DC-8 | `DEBUG:missing:diagnostics:history size` | build | `debugtrace_size` | DIAG-15 | 0071545 |
| DC-9 | `DEBUG:missing:modules/Reads.lua:SameWorld` | build | `debugtrace_export` | none: the test plays it, and the export window shows its words | ea8f8c2 |
| DC-10 | `DEBUG:missing:modules/ScanBar.lua:Look` | untraced on purpose, listed in `docs/debug.md` | none | none | 186f1e5 |

## The session measured again

| | Before | After |
|---|---|---|
| Lines in a normal session, the added steps included | 183 | 190 |
| Lines in a steady state of 100 passes | 100 | 0 |
| Lines in the diagnostics report | 51 | 54 |

The same script and the same session as in [02_COVERAGE.md](02_COVERAGE.md). **What raised the session:** a read of your own character
says what it waits for or why it is not made (5 lines), and a card refused to another addon says so (2). **What raised the report:** the history's size, your own character, and one line of the library's for the modules of
v1.151.0. With logging off, 5 calls are made beside a debug call where there were 112, all of them the paths' own conditions.

**What the log can now explain:** why you are not in your own history, why a card says that the talents were not scanned, why a history
shrinks that is set to keep 90 days and how full its file is, and why another addon's button opened nothing.

**A side effect.** The two new lines of the addon took `reportDiagnostics` in `tests/perf.lua` over its byte ceiling, so it moved from 81,700 to 83,000
bytes, measured 82,163 (`docs/performance.md`).
