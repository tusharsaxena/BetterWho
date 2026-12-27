# BetterWho: owed before the release, 2026-12-28

## The owner, a decision


- **W2.** Three open enhancements, all Retail: #11, #8, #7. None holds up a WoW Forever release.

## The bump

- B4's battery, B12 and B15: `/dev-copilot:bump-version 2.2.0`.

## After the bump is merged and pushed

- B14: `/dev-copilot:wow-update-curseforge-project apply`, which also seeds docs/curseforge.json. The live summary has a
  typo, "Bettwer Who". Then run this check again.

## Later, waived or deferred for this release

- B11 waived for this release (owner, 2026-12-27): the unit tooltip's fill (modules/UnitTip.lua:588) has no in-game
  capture. Take one and record it with `/dev-copilot:wow-perf-analysis` when convenient.
- The Screenshots gallery (owner, 2026-12-27): `/dev-copilot:wow-screenshot-showcase`.
