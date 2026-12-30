# Better Who: debug coverage, plan, 2026-12-30

Status: awaiting rulings

## The rulings

None yet. The questions are in `docs/pre-release-checklist/attempt.json`, under the step `debug`.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:unsafe:modules/Self.lua:step` | | | | |
| DC-2 | `DEBUG:noise:modules/Self.lua:step` | | | | |
| DC-3 | `DEBUG:missing:modules/Self.lua:held` | | | | |
| DC-4 | `DEBUG:missing:modules/Inspect.lua:traceRead` | | | | |
| DC-5 | `DEBUG:missing:modules/Capture.lua:FromWho` | | | | |
| DC-6 | `DEBUG:missing:modules/API.lua:OpenCard` | | | | |
| DC-7 | `DEBUG:missing:modules/Store.lua:Prune` | | | | |
| DC-8 | `DEBUG:missing:diagnostics:history size` | | | | |
| DC-9 | `DEBUG:missing:modules/Reads.lua:SameWorld` | | | | |
| DC-10 | `DEBUG:missing:modules/ScanBar.lua:Look` | | | | |

## The session measured again

| | Before | After |
|---|---|---|
| Lines in a normal session, the added steps included | 183 | |
| Lines in a steady state of 100 passes | 100 | |
| Lines in the diagnostics report | 51 | |
