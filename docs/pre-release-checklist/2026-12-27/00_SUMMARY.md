# BetterWho: pre-release check, 2026-12-27

- Standard: v2.146.1
- HEAD: dee007c on chore/2026-12-27-release-prep (two commits over master 2da9843, not merged)
- Last release: none; this would be the first
- Verdict: blocked by B1 alone (the release-prep branch is not on master yet)
- Proposed version: 2.2.0, named by the owner on 2026-12-27; the owner confirms it, see 03_VERSION.md for the rule it meets
- Next: merge chore/2026-12-27-release-prep into master and push, on the owner's ask; then `/dev-copilot:bump-version 2.2.0`
- Blockers: 8 passed (B4 for its commit gate; its battery is owed at the bump; B8 and B16 rest on owner rulings), 1 blocking, 3 owed, 3 n/a (B11 waived by the owner), 0 not evaluated. Warnings raised: 1.
- This is the day's second run. The first, on 2da9843, was blocked by B3, B6, B8, B11, B13 and B16.
