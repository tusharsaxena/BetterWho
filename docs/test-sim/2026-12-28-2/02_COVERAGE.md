# Better Who: test and sim data, second look at the coverage, 2026-12-28

The same probe as in the first look, run again at 98da027 with the default Tooltip settings.

| State | Covered by |
|---|---|
| A block with lines and "Hold Shift for N more" | S:world, S:group |
| A block with nothing but "Hold Shift for N more" | S:world, its last step |
| A block with stars alone | K (`tests/test_unittip.lua`), M: UNITTIP-25 |

The probe reads the lines, not the height of a gap; UNITTIP-25 is the check of that, and the owner passed it on 2026-12-28.
Everything else is as [the first look](../2026-12-28/02_COVERAGE.md) left it, TS-4 included.
