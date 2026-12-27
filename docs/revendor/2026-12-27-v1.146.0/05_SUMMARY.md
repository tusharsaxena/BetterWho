# Summary: LibKa0s v1.145.0 -> v1.146.0

- **Moved:** TooltipBlockRoles 3. The kit stays at revision 82.
- **Adopted:** `block:Header`, by the block in the player's tooltip (`modules/UnitTip.lua`), on this branch.
- **Declined:** nothing.
- **Gate:** `lua tests/run.lua` 1116,0,2 (passed, failed, skipped) on Retail, 1116,0,1 on WoW Forever; luacheck 0/0.
