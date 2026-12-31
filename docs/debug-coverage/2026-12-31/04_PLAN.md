# Better Who: debug coverage, plan, 2026-12-31

Status: building

## The rulings

**2026-12-31, the owner:** both rows as recommended. The questions and answers are in
`docs/pre-release-checklist/attempt.json`, under the step `debug`.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:missing:modules/CardView.lua:saveNote` | build | `debugtrace_unsaved` | none: the test plays it, and the text stays in its box | |
| DC-2 | `DEBUG:missing:diagnostics:unsaved text` | build | `debugtrace_unsaved` | DIAG-16 | |

## The session measured again

| | Before | After |
|---|---|---|
| Lines in a normal session, the added steps included | 205 | |
| Lines in a steady state of 100 passes | 0 | |
| Lines in the diagnostics report | 56 | |
