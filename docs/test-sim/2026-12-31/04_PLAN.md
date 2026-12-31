# Better Who: test and sim data, plan, 2026-12-31

Run with `release`: the owner's ruling of 2026-12-28 is the approval.

| Id | Status |
|---|---|
| TS-1 | done |
| TS-2 | done |
| TS-3 | done |

All in one commit, since they touch the same files.

Decided on the way:

- The overflow is in test mode and not in a new scenario: the summary's rows, tags and notes can be tried there, and `party` has the usual group.
- TEST-17 said four sample players, so its result is blank until the owner runs it again.
- The cards the perf checks measure are sample people, so more chips raised five ceilings in `tests/perf_windows.lua`. The code they measure
  did not change.

After: 1387 passed, 0 failed, 1 skipped; luacheck 0 / 0; 45 perf budgets, 0 over.
