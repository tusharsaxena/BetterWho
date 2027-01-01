# Better Who: test and sim data, coverage, 2027-01-02

K: a suite alone. M: a smoke row. What is not here is as [the last look](../2027-01-01/02_COVERAGE.md) left it.

| What changed | Before | After |
|---|---|---|
| An alchemist's First Aid, through the simulator's read | the simulated client gave it without the Alchemy | K:`tests/test_sim.lua`:`testsim_first_aid` and `testsim_inspect`, M:CARD-75 |
| An alchemist's First Aid in test mode | the sample figures are written as the card shows them | same |
| The tabs' names | every mode draws the real tabs | same, M:WINDOW-20 |

## The three counts (preview-mode, *Kept current at every release*)

- **Coverage:** nothing new to show. No gap.
- **Currency:** no sample id was added or changed, and the TOC still says 16001.
- **Fidelity:** one break, closed in the same commit as the fix (25e9835): the simulated client answered First Aid as the real one does not.
