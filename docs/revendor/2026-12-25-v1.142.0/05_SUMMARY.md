# Summary: LibKa0s v1.141.0 -> v1.142.0

- **Tag:** v1.141.0 -> v1.142.0, base from the CLAUDE.md provenance line (checked against the bytes). 8 files
  moved a minor (Toast, Feed, FeedModel, FeedInput, Callout, CalloutSettings, WaypointArrow,
  WaypointArrowSettings). Kit revision stays at 81.
- **Span bundle:** none (first bundle in the store).
- **For free:** nothing BetterWho draws.
- **Blockers:** none. No consumed major moved.
- **Icons:** the 20-name line is kept. The prune removed again the undeclared icons the whole copy brought back,
  and 362 sound files, since there is no `LibKa0s sounds:` line.
- **Forever:** `no.` kept. The prune removed ForeverDB.lua, ForeverDBCreatures.lua, ForeverDBLoad.lua,
  ForeverDBSpots.lua, GatherNodes.lua, LibKa0sForever.xml, Recipes.lua and RecipesForever.lua again after the
  whole copy. The TOC is unchanged (it never names the Forever XML).
- **README:** no provenance line to remove, and the credits are unchanged (the icon sets did not change).
- **Adopted / declined / unreached:** none / none / none.
- **Gate:** `ka0s-bounded luacheck .` 0/0 in 100 files; `ka0s-bounded lua tests/run.lua` 383/0/1 on Retail, and
  383/0/1 with `KA0S_KIT_CLIENT=forever`, including `tests/test_vendor_sync.lua`.
