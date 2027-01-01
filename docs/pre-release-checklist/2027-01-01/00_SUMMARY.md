# BetterWho: release checklist, 2027-01-01

- Moment: check
- Standard: v2.154.0
- HEAD: ff7a975 on feat/2026-12-30-pre-release
- Last release: 2.2.0-release (2026-12-28), 124 commits since (115 without merges)
- Verdict: blocked by B4, whose commit gate was not run at this HEAD because this run was told to run no suite. B11 is waived by the owner. No question is open
- Proposed version: 2.3.0 (minor); the owner confirms it
- Next: run the commit gate CLAUDE.md names and this checklist again, through `/dev-copilot:wow-pre-release BetterWho`
- Blockers: 13 passed, 1 blocking but waived (B11), 2 owed (B12, B14), 1 n/a (B7), 1 not evaluated, which blocks (B4). Warnings raised: 4 (W1, W2, W3, W6).
