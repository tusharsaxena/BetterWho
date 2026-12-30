Delta: LibKa0s v1.149.0 -> v1.150.0

The `libka0s` step of `/dev-copilot:wow-pre-release`, 2026-12-30. The payload is `git -C ../LibKa0s archive v1.150.0
LibKa0s testkit tools`.

## Base

`grep -n '[Bb]undles' CLAUDE.md` named v1.149.0, and so did the line at the last commit that touched either payload
(`git log -1 -- libs/LibKa0s tests/_kit`: `19c1371`). The newest bundle, `2026-12-29-v1.149.0`, states base v1.148.0,
which is what `CLAUDE.md` said before `19c1371`, so there is nothing to correct.

Every tag vendored since the store began (v1.142.0 to v1.149.0) has its bundle, so no span bundle is owed.

## Payload before the copy

`diff -rq` of the v1.149.0 extract against `libs/LibKa0s/` and `tests/_kit/`: only the undeclared icons and sounds and the
ten Forever files were missing here. Nothing had forked.

## Per-file minors

Read from each file `LibKa0s.xml` lists, old against new: none moved. The release changes one library file,
`ForeverDBCreatures.lua` (minor 5 to 6, `git -C ../LibKa0s diff --stat v1.149.0 v1.150.0 -- LibKa0s`), and
`LibKa0s forever: no.` prunes it. So `libs/LibKa0s/` is the same bytes before and after.

## Test kit

Revision 83 to 84. `testkit/degradation.lua` adds `RecipeTaught` to the members a ForeverDB stub must answer with nil, and
`testkit/framework.lua` carries the number. Both payloads were copied in one commit, as the pairing rule asks.

## Contract changes under the majors this addon looks up

None. The one major that moved is `LibKa0s-ForeverDB-1.0`, and nothing here looks it up
(`grep -rnE 'ForeverDB|Recipes|GatherNodes' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit`: no hit).

## Blockers

None. No suite pins `KIT_VERSION` 83 or `ForeverDBCreatures` 5, none calls `assertDegradation`, and none opens the whole
icon catalog.

## Declarations

- **Forever:** `no.` kept, on the grep above. `BetterWho.toc` does not name `LibKa0sForever.xml`.
- **Icons:** the line is kept for this copy, 24 names. No name is missing: it holds every one of the tag's
  `VendorSync.LIBRARY_MARKS`, the debug console's `clear`, `copy`, `minimise` and `expand`, and every name the addon draws.
  One name is spare. `export` is drawn by nothing: no `NS.Icon` call, no `icon =` field and no library file asks for it.
  The two places that look like it are the key of a tool window (`settings/General.lua:132`) and a text button
  (`modules/FilterBar.lua:223`). Asked as `LIB:icons`.

## After the copy

`diff -r` in both forms, before the prune: empty for both payloads. The tag's `tools/prune-icons.lua` then removed 5816
undeclared icon files, 362 sound files and the ten Forever files: `ForeverDB.lua`, `ForeverDBCreatures.lua`,
`ForeverDBLoad.lua`, `ForeverDBSources.lua`, `ForeverDBSpots.lua`, `ForeverDBStore.lua`, `GatherNodes.lua`,
`LibKa0sForever.xml`, `Recipes.lua` and `RecipesForever.lua`.
