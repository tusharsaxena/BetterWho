# Better Who: debug coverage, plan, 2026-12-31, second pass

Status: closed

## The rulings

**2027-01-01, the owner:** DC-1 as recommended. The question and the answer are in `docs/pre-release-checklist/attempt.json`,
under the step `debug`.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:missing:modules/Self.lua:overlaySkills` | build | `debugtrace_self_skills` | DIAG-17 | 5e86386 |

## The session measured again

| | Before | After |
|---|---|---|
| Lines in a normal session, the added steps included | 217 | 218 |
| Lines in a steady state of 100 passes | 0 | 0 |
| Lines in the diagnostics report | 57 | 57 |

The same script and the same session as in [02_COVERAGE.md](02_COVERAGE.md). **What raised them:** a read of your own character after
the skill list first answered is now another line than the read before. With logging off, 5 calls are made beside a debug call, as before.

**What the log can now explain:** a profession behind on your own card, by whether the game's skill list answered and how many
professions it raised.
