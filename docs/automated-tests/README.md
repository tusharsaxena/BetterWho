# Automated tests — Ka0s Better Who

The consolidated out-of-game test record (automated-tests). The vendored runner
`tests/_kit/run-automated-tests.sh` runs four suites (lint, tests, perf, complexity) and writes a
frozen bundle `docs/automated-tests/<YYYYMMDD-HHMMSS>/` (one file per suite plus `manifest.json`),
then rolls the run into `RESULTS.md`, one file overwritten in place whose git history is the trend.

```sh
~/.claude/dev-copilot/bin/ka0s-bounded bash tests/_kit/run-automated-tests.sh --release X.Y.Z   # at release, before the tag
~/.claude/dev-copilot/bin/ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite lint --suite tests --no-bundle
```

Better Who ships on WoW Forever only, so the runner's tests suite runs the Forever kit profile (`tests/client_pin.lua`). The second form
is the commit gate's shape and writes nothing.

## What gates, and what only records

- **The commit**: `lint` and `tests` gate it; `perf` and `complexity` are recorded and never fail a
  run, and never gate a commit (automated-tests-§3, testing-§4).
- **The release (the tag)**: all four suites passing, zero functions above CCN 15, `blindFiles` at 0
  and a run on which `lizard` did not raise (automated-tests-§3), evaluated by
  `/dev-copilot:wow-automated-tests release=X.Y.Z` from the run's `manifest.json`;
  `/dev-copilot:bump-version` refuses without that ready result.

A missing tool is a recorded skip with its reason, never a pass, and a skip is not a pass for the
release gate. Each release bundle gets a hand-written `ANALYSIS.md`; `/dev-copilot:wow-automated-tests`
runs the whole procedure.
