Delta: LibKa0s v1.141.0 -> v1.142.0

## Base (3a, 3b)

- `grep -n '[Bb]undles' CLAUDE.md`: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.141.0 (MIT).` (line 45).
- The payload was checked against the tag before the copy: `git -C ../LibKa0s archive v1.141.0 LibKa0s | tar -x`, then
  `diff -r --strip-trailing-cr <extract>/LibKa0s libs/LibKa0s`. The only lines printed are `Only in <extract>` for
  the pruned icons, sounds and Forever files. The claim matches the bytes.
- Step 0's roster check was skipped: BetterWho is not in `WowAddonStandards/standards/ADDONS.md` yet (the
  owner deferred the roster row on 2026-12-24). It has no `docs/revendor/` store either, so 3h has no horizon
  and there is no span bundle to write. This is the store's first bundle.

## Range

`git -C ../LibKa0s log --oneline v1.141.0..v1.142.0`: 19 commits, all from the library's settings-coverage pass
(LibKa0s#164, `PIL-BLD-LK`).
`git -C ../LibKa0s diff --stat v1.141.0 v1.142.0 -- LibKa0s testkit`: 8 files, +177 −26, all in `LibKa0s/`.

## Per-file minors (3c), files whose minor moved

| File | v1.141.0 | v1.142.0 |
|---|---|---|
| Toast.lua | `local MAJOR, MINOR = "LibKa0s-Toast-1.0", 5` | `local MAJOR, MINOR = "LibKa0s-Toast-1.0", 6` |
| Feed.lua | `local MAJOR, MINOR = "LibKa0s-Feed-1.0", 5` | `local MAJOR, MINOR = "LibKa0s-Feed-1.0", 6` |
| FeedModel.lua | `local MODEL_MINOR = 9` | `local MODEL_MINOR = 10` |
| FeedInput.lua | `local INPUT_MINOR = 3` | `local INPUT_MINOR = 4` |
| Callout.lua | `local MAJOR, MINOR = "LibKa0s-Callout-1.0", 8` | `local MAJOR, MINOR = "LibKa0s-Callout-1.0", 9` |
| CalloutSettings.lua | `local SETTINGS_MINOR = 7` | `local SETTINGS_MINOR = 8` |
| WaypointArrow.lua | `local MAJOR, MINOR = "LibKa0s-WaypointArrow-1.0", 5` | `local MAJOR, MINOR = "LibKa0s-WaypointArrow-1.0", 6` |
| WaypointArrowSettings.lua | `local SETTINGS_MINOR = 3` | `local SETTINGS_MINOR = 4` |

Every other file in the tag's `LibKa0s.xml` keeps its minor. The consumer is not behind on any file: no cross-major skew.

## Diffs (3d)

After the copy, before the prune: content diffs for `libs/LibKa0s` and `tests/_kit` are empty, apart from the
expected `Only in <extract>` lines for undeclared icons, sounds and the Forever list. Nothing is `Only in
libs/LibKa0s`, so no upstream deletion was owed.

## Consumption (3e) and contract delta (3g)

`grep -rnE 'LibKa0s-(Callout|Feed|WaypointArrow|Toast)-1\.0' --include='*.lua' .`, outside `libs/` and `tests/`,
returns nothing. None of the four majors that moved is looked up by BetterWho, so the delta's consumed set is
empty and there is no contract to re-read. **Blockers: none.**

## Kit (3f)

`Kit.VERSION = 81` in both the tag's `testkit/framework.lua` and `tests/_kit/framework.lua`. The kit was copied
whole anyway; the bytes are unchanged.

## Icons (3i), tests (3j), Forever (3k)

- `LibKa0s icons:` (CLAUDE.md:46) is kept as it was: 20 names, all Open Iconic. No new library-drawn name in this range.
- 3j: no suite opens the whole icon catalog (`grep -rn "media/icons\|lib.ICONS" tests | grep -v _kit` hits
  only a comment in `tests/prose_waivers.lua`).
- `LibKa0s forever: no.` (CLAUDE.md:47) is kept. `grep -rnE 'ForeverDB|Recipes|GatherNodes'` over the addon's own
  code finds nothing. The TOC names only `libs\LibKa0s\LibKa0s.xml` (line 28), with no Forever XML line.
