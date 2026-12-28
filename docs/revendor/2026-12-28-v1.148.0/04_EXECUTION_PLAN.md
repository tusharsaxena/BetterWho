# Execution plan

One commit, RV-BW.

1. The payload whole, the provenance line, the prunes by `tools/prune-icons.lua`. The payload alone left the suite green.
2. Tests first, red without the row: two cases in `tests/test_schema.lua` (the fourth row, its default, a write through the
   schema seam, `W.ToolScale`, and an open console resized at once).
3. `toolScale = true` in `settings/General.lua`, `toolScale = 1` in `defaults/Profile.lua`. An added key, so no schema step.
4. Docs, and smoke rows PANEL-4 and PANEL-5.
