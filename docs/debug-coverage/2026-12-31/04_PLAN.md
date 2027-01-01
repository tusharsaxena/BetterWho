# Better Who: debug coverage, plan, 2026-12-31

Status: closed

## The rulings

**2026-12-31, the owner:** both rows as recommended. The questions and answers are in
`docs/pre-release-checklist/attempt.json`, under the step `debug`.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:missing:modules/CardView.lua:saveNote` | build | `debugtrace_unsaved` | none: the test plays it, and the text stays in its box | 3862707 |
| DC-2 | `DEBUG:missing:diagnostics:unsaved text` | build | `debugtrace_unsaved` | DIAG-16 | 3862707 |

## The session measured again

| | Before | After |
|---|---|---|
| Lines in a normal session, the added steps included | 205 | 206 |
| Lines in a steady state of 100 passes | 0 | 0 |
| Lines in the diagnostics report | 56 | 57 |

The same script and the same session as in [02_COVERAGE.md](02_COVERAGE.md). **What raised them:** the refused save's own line, and the
report's line on text not saved. With logging off, 5 calls are made beside a debug call, as before.

**What the log can now explain:** why a note or a tag was not stored when Enter was pressed, and that text still waits in a card.
