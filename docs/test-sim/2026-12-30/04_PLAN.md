# Better Who: test and sim data, plan, 2026-12-30

Run with `release`: the owner's ruling of 2026-12-28 is the approval.

| Id | Status |
|---|---|
| TS-1 | done |
| TS-2 | done |
| TS-3 | done |
| TS-4 | done |
| TS-5 | done |

All in one commit, since they touch the same files.

Decided on the way:

- The two new people of `scan` come after its old steps, so CARD-69 still says what happens and keeps its result. SIM-12 covers the rest.
- TS-5 is in `scan` and not in `world`: SIM-4 looks for the invite on the card of the one person `world` inspects.

After: 1344 passed, 0 failed, 1 skipped; luacheck 0 / 0.
