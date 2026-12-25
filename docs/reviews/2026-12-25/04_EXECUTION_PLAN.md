# Execution plan — review 2026-12-25

The plan ran in one pass (BW-REVIEW, milestone M7 of the Better Who run). Each task is one commit on
`feat/2026-12-24-better-who`.

| Task | Role | Findings / change | Files | Commit |
|---|---|---|---|---|
| T1 | lua-fixer + test-author | F-001, F-003, F-004 / C-01 | `modules/Store.lua`, `tests/test_testdata.lua`, `docs/test-cases.md`, `README.md` | `BW-RVW-01: …` |
| T2 | lua-fixer + test-author | F-002 / C-02 | `modules/Saved.lua`, `tests/test_saved.lua`, `docs/test-cases.md`, `README.md` | `BW-RVW-02: …` |
| T3 | docs | C-03, this bundle | `docs/smoke-tests.md`, `docs/reviews/2026-12-25/*` | `BW-RVW-03: …` |

**Concurrency:** T1 and T2 both regenerate `docs/test-cases.md` and the README badge, so they must run in
series (T1, then T2). T3 is disjoint from both.

**Checkpoints:** before each commit, the green gate on both clients plus luacheck. After T3, the
`refs/notes/ka0s-review` note on the branch head, then the owner's smoke run (TEST-6, SAVED-7).

**Deferred:** F-005 waits for its probe on both clients. Then it gets its own item.
