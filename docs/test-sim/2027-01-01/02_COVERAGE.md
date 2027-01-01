# Better Who: test and sim data, coverage, 2027-01-01

K: a suite alone. M: a smoke row. What is not here is as [the last look](../2026-12-31-2/02_COVERAGE.md) left it.

| What changed | Before | After |
|---|---|---|
| The log line of a read of your own character, with the skill list | K:`tests/test_debugtrace.lua`:`debugtrace_self_skills`, M:DIAG-17 | same |

**In neither mode, and why.** The line draws nothing on a window, and the read it ends waits until test mode or a simulation is over
(`modules/Self.lua`, `held`). The sample "you" is somebody else on purpose (preview-mode, *Sample characters*).

## The three counts (preview-mode, *Kept current at every release*)

- **Coverage:** nothing a player sees was added or changed. No gap.
- **Currency:** no sample id was added or changed, and the TOC still says 16001, the client they were checked against.
- **Fidelity:** all six scenarios play to their end (`testsim_scenarios` and a case for each), every Compat member is behind the
  simulator's seam (`testsim_unwrapped`), and no file that draws the data changed but for a comment. No break.

preview-mode's rules hold, each by its case: the strips, the refusals, nothing sent, nothing saved, sample names from the library alone.
