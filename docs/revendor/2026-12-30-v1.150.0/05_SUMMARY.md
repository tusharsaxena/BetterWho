# Summary: LibKa0s v1.149.0 -> v1.150.0

- **Base:** v1.149.0, from the provenance line. No shipped file's minor moved. Test kit 83 to 84.
- **Delivered:** the kit revision. `libs/LibKa0s/` is unchanged, so the addon plays as before.
- **Blockers:** none.
- **Declarations:** the icons and forever lines are kept. The TOC, the README and its credits did not change.
- **Adopted:** nothing. **Declined:** nothing.
- **Open:** `LIB:icons`, a spare icon name.
- **Owed in game:** nothing.
- **Gate:** `lua tests/run.lua --jobs 3` (WoW Forever, the addon's one client) 1340 passed, 0 failed, 1 skipped.
  `luacheck .` 0/0 in 199 files.
