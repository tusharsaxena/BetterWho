# Summary: LibKa0s v1.146.0 -> v1.147.0

- **Moved:** TooltipBlockRoles 4. The kit stays at revision 82.
- **Adopted:** `block:Header`'s gap, left out under a title with only stars; `block:Hint` for *Hold Shift for N more*; `block:Gap` where a late line comes under the stars alone (`modules/UnitTip.lua`).
- **Declined:** nothing.
- **Owed in game:** smoke row UNITTIP-25.
- **Gate:** `lua tests/run.lua` 1238,0,1 (passed, failed, skipped) on both client profiles; luacheck 0/0. `tests/perf.lua`: 44 checks, 0 over.
