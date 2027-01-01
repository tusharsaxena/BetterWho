# Better Who: debug coverage, plan, 2026-12-31, second pass

Status: building

## The rulings

**2027-01-01, the owner:** DC-1 as recommended. The question and the answer are in `docs/pre-release-checklist/attempt.json`,
under the step `debug`.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:missing:modules/Self.lua:overlaySkills` | build | `debugtrace_self_skills` | DIAG-17 | |

## The session measured again

| | Before | After |
|---|---|---|
| Lines in a normal session, the added steps included | 217 | |
| Lines in a steady state of 100 passes | 0 | |
| Lines in the diagnostics report | 57 | |
