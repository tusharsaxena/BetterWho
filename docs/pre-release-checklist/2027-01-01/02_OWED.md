# BetterWho: owed before the release, 2027-01-01

## The owner, a decision

Confirm version 2.3.0 and its notes (03_VERSION.md). No question is open in the attempt file.

Warnings to read; none of them holds the release:

- W1: 12 older smoke rows are blank. If your word of 2027-01-01 covers them too, their results still have to be written:
  - CARD-2, `docs/smoke-tests.md:516`: write and remove a note and tags
  - SETTINGS-1, `docs/smoke-tests.md:1630`: the settings sidebar
  - TEST-10, `docs/smoke-tests.md:1984`: a note typed before test mode
  - TEST-17, `docs/smoke-tests.md:2033`: the sample party summary
  - PARTY-10, `docs/smoke-tests.md:2468`: rate, tag and note in a summary
  - PARTY-11, `docs/smoke-tests.md:2475`: a note kept while you scroll
  - PARTY-23, `docs/smoke-tests.md:2559`: a half-typed tag kept while you scroll
  - PARTY-24, `docs/smoke-tests.md:2566`: a tag typed in a summary of two, and Escape
  - PARTY-26, `docs/smoke-tests.md:2580`: the notice and test mode
  - POPUP-7, `docs/smoke-tests.md:2971`: a note in the full card, and another player
  - TIP-4, `docs/smoke-tests.md:3157`: every tooltip on the cards
  - TIP-6, `docs/smoke-tests.md:3171`: every tooltip in the party summary
- W2: four open enhancements: #7, #8 and #11 for Retail, and #12 (a /who when another addon opens a card, and from Rescan).
- W3: the screenshots are older than the look.
- W6: BW-023 waits for a change in LibKa0s, which has no issue for it yet.

## A command

- B4: the commit gate in CLAUDE.md has to run green at this HEAD: `KA0S_KIT_CLIENT=forever lua tests/run.lua` and
  `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`. This checklist runs both when it is not told to leave them out, so
  `/dev-copilot:wow-pre-release BetterWho` clears it. The release battery itself still holds.
- W3: `/dev-copilot:wow-screenshot-showcase`, if you want new screenshots

## Waived

- B11, the in-game capture of the unit tooltip: waived by the owner for this release on 2027-01-01 ("skip perf"). The next release asks
  again.

## The bump

- B12: `/dev-copilot:bump-version 2.3.0`

## After the bump is merged and pushed

- B14: `/dev-copilot:wow-update-curseforge-project apply`, then `/dev-copilot:wow-release-checklist after-bump`
