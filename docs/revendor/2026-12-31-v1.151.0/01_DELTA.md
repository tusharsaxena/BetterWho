Delta: LibKa0s v1.150.0 -> v1.151.0

The first step of the save-box adoption (Ka0sAddonsCommonTasks `docs/2026-12-31-SAVE_BOXES/`), 2026-12-31. The payload
is `git -C ../LibKa0s archive v1.151.0 LibKa0s testkit tools`. The tag is local, at `ac03634a`; it is not pushed yet
(`git -C ../LibKa0s ls-remote --tags origin v1.151.0`: nothing).

## Base

`grep -n '[Bb]undles' CLAUDE.md` named v1.150.0, and so did the line at the last commit that touched either payload
(`git log -1 -- libs/LibKa0s tests/_kit`: `cca5714`). The newest bundle, `2026-12-30-v1.150.0`, records that tag, so no
correction and no span bundle is owed.

## Payload before the copy

`diff -rq` of the v1.150.0 extract against `libs/LibKa0s/` and `tests/_kit/`: only the undeclared icons and sounds and the
ten Forever files were missing here. Nothing had forked.

## Per-file minors

| File | Old | New |
|---|---|---|
| `Options.lua` | 43 | 44 |
| `OptionsWidgets.lua` | 49 | 50 |
| `OptionsSaveBox.lua` | none | 1 |
| `WidgetsSaveBox.lua` | none | 1 |

`LibKa0s.xml` lists the two new files. Every other file is the same bytes (`diff -rq` of the two extracts).

## Test kit

Revision 84 in both. `diff -rq` of the two `testkit` extracts: empty.

## Contract changes under the majors this addon looks up

`LibKa0s-Options-1.0`, a `dialogControl = "EditBox"` row. It is a save box now: a refresh keeps unsaved text, Enter on
unchanged text writes nothing, and the row's `set` may refuse by answering false. One row here is one, `recruit.message`
(`settings/PageRows.lua`). Its write goes through the schema's `set`, which answers true or false as the new contract asks,
and its path has a parent table, so its unsaved text belongs to the profile it was typed for.

## Blockers

One. `tests/test_surface_parity.lua` holds the library-absent stub to the live surface, which gained `SaveBox`,
`SaveBoxState` and `DropSaveDrafts`. The stub in `settings/OptionsSetup.lua` has them in this commit.

No suite pins `Options` 43 or `OptionsWidgets` 49. The harness reads its load list out of `LibKa0s.xml`, so it needs no
new line.

## Declarations

- **Forever:** `no.` kept. `BetterWho.toc` does not name `LibKa0sForever.xml`.
- **Icons:** the line is kept, 24 names. The save box draws `confirm`, which it holds already.

## After the copy

`diff -r` before the prune: empty for both payloads. The tag's `tools/prune-icons.lua` then removed 5816 undeclared icon
files, 362 sound files and the ten Forever files: `ForeverDB.lua`, `ForeverDBCreatures.lua`, `ForeverDBLoad.lua`,
`ForeverDBSources.lua`, `ForeverDBSpots.lua`, `ForeverDBStore.lua`, `GatherNodes.lua`, `LibKa0sForever.xml`, `Recipes.lua`
and `RecipesForever.lua`.
