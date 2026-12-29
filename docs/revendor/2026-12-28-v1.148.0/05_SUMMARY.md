# Summary: LibKa0s v1.147.0 -> v1.148.0

- **Base:** v1.147.0, from the provenance line. Per-file minors are in `01_DELTA.md`. Test kit 82 -> 83.
- **For free:** composed rows say their default at the hover.
- **Blockers:** none.
- **Declarations:** icons and forever lines kept. The prune removed the undeclared icons, 362 sound files and the ten
  Forever files. No TOC line and no README credit changed.
- **Adopted:** Tool window scale (`general.toolScale`), in the re-vendor's own commit.
- **Later items:** BW-169 (heatmap) and BW-171 (export marker). Nothing declined, so no issue was filed.
- **Owed in game:** PANEL-4 and PANEL-5, not run yet.
- **Gate:** `lua tests/run.lua` 1271 passed, 0 failed, 1 skipped (WoW Forever only); the same with `--jobs`. `luacheck`
  0/0. Complexity: none over CCN 15.
- **Offline perf:** `reportDiagnostics`' byte ceiling 77,400 to 81,700: the report's header names the library's six new
  files. Every other check is within its ceiling.
