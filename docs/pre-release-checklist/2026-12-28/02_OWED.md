# BetterWho: owed before the release, 2026-12-28

## The owner, a decision

- **W2.** Three open enhancements, all Retail: #11, #8, #7. None holds up a WoW Forever release.

## The owner, on the release

- Push master (this record), then tag `2.2.0-release`. The GitHub webhook to CurseForge is in place (push events; its first
  delivery answered 200), so the tag starts the build.
- The README dates 2.2.0 at 2026-12-28. If the tag comes on a later day, move that date and the CurseForge description first.
- CurseForge shows the project to nobody until a moderator approves it.

## Later, waived or deferred for this release

- B11 waived for this release (owner, 2026-12-27): the unit tooltip's fill (modules/UnitTip.lua:588) has no in-game
  capture. Take one and record it with `/dev-copilot:wow-perf-analysis` when convenient.
