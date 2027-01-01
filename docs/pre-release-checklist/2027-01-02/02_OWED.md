# BetterWho: owed before the release, 2027-01-02

Carried from the record of 2027-01-01: nothing but documents changed since.

## The owner, a decision

Confirm version 2.3.0 and its notes (03_VERSION.md). No question is open in the attempt file.

Warnings to read; none of them holds the release:

- W1: 12 smoke rows older than 2.2.0 are still blank.
- W2: four open enhancements: #7, #8 and #11 for Retail, and #12 (a /who when another addon opens a card, and from Rescan).
- W3: the screenshots are older than the look.
- W6: BW-023 waits for a change in LibKa0s, which has no issue for it yet.

## A command

- W3: `/dev-copilot:wow-screenshot-showcase`, if you want new screenshots

## Waived

- B11, the in-game capture of the unit tooltip: waived by the owner for this release on 2027-01-01 ("skip perf"). The next release asks
  again.

## The bump

- B12: `/dev-copilot:bump-version 2.3.0`

## After the bump is merged and pushed

- B14: `/dev-copilot:wow-update-curseforge-project apply`, then `/dev-copilot:wow-release-checklist after-bump`
