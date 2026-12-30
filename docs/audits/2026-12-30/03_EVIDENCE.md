# Evidence: Ka0s Better Who, 2026-12-30

All commands ran from the repo root at `54a16d8`. "Authored Lua" is `git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)'`. The "load list" is the 113 authored `.lua` lines of `BetterWho.toc`; it leaves out `libs/` and `tests/`.

## Cited lines, read again

| Citation | Text |
|---|---|
| `modules/UnitTip.lua:237` | `words[i] = r.icon and ("\|T%s:%d:%d:0:0:64:64:5:59:5:59\|t %s"):format(r.icon, ICON_SIZE, ICON_SIZE, r.text)` |
| `modules/UnitTip.lua:57` | `local STAR_SIZE, ICON_SIZE = 12, 14` |
| `libs/LibKa0s/Widgets.lua:892` | `function lib.IconText(icon, size, width, z)` |
| `modules/GuildsTab.lua:871` | `v.back = barButton(top, 74, L["‹ Guilds"], function() GT.Back() end, L["Go back to the guild list."])` |
| `modules/GuildsTab.lua:1187` | `host.who.text:SetText(L["/who all of %s ›"]:format(d.name))` |
| `locales/enUS.lua:181`, `:1368` | `L["/who all of %s ›"] = true`, `L["‹ Guilds"] = true` |
| `CLAUDE.md:58` | `LibKa0s icons: chevron-down, chevron-right, chevron-up, clear, ...` (no `chevron-left`) |
| `BetterWho.toc:145` | `modules\StoreKeep.lua`, directly under `modules\StoreContacts.lua` with no comment |
| `modules/StoreKeep.lua:34` | `local parts = Store.__parts` |
| `docs/ARCHITECTURE.md:16` | `It is an Ace3 addon (AceAddon, AceDB, AceConsole, AceEvent, AceTimer) on LibKa0s v1.147.0, vendored` |
| `docs/testing.md:14` | ``The harness is the vendored LibKa0s testkit in `tests/_kit/` (from LibKa0s v1.147.0; never edited: a`` |
| `CLAUDE.md:57` | `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.150.0 (MIT).` |
| `docs/ARCHITECTURE.md:250-252` | ``Today: `docs/automated-tests/<run>/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `docs/perf-analysis/`, `docs/debug-coverage/` and `docs/superpowers/`.`` |
| `docs/settings-panel.md:154` | ``No settings coverage pass (`docs/settings-coverage/`) has run yet, so this register is the builder's`` |
| `.pkgmeta:14` | `- tools            # authored generators (layout-§1): never loaded, never shipped` |

## Suites and measures

| Command (through `ka0s-bounded`) | Output |
|---|---|
| `luacheck .` | 0 warnings / 0 errors in 199 files |
| `lua tests/run.lua` with `KA0S_KIT_CLIENT=forever` | 1340 passed, 0 failed, 1 skipped, 1341 total |
| `lua tests/perf.lua` | 45 budget checks, 0 over. Nearest to its budget: `insights_layout` 28.4 of 32 ms |
| `bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | pass; 0 warnings, 7164 functions, highest CCN 15, average 2.8 |

Drift from the last bundle (`20261228-010019`, `5fe51c6`): 6677 to 7164 functions, still 0 warned. Files at 1000 lines or more: 10 to 11, the new one `tests/test_history.lua` at 1141.

## Libraries

- `diff -r` of LibKa0s at tag v1.150.0 (a `git archive` of the sibling's tag) against `libs/LibKa0s`: only files missing on the addon side, all allowed: undeclared icons, `media/sounds/callout`, and the Forever data that `LibKa0s forever: no.` prunes. No differing file, no extra file.
- `diff -r` of the tag's `testkit` against `tests/_kit`: empty.
- `grep -n 'Bundles \[LibKa0s\]' CLAUDE.md`: one hit, line 57. The same grep on `README.md`: none.

## The disabled state, measured for this audit

Not taken from the 2026-12-27 bundle. An extra suite, not kept, ran in a scratch clone of HEAD. It opened all 16 windows of `tests/test_disabled.lua`'s own list one after another (8 stay up together), loaded each of the four tabs, fired five events to arm timers, then wrote `enabled = false` through the one write seam. It then fired every baseline event, and called each registered handler directly. It ran once out of combat and once in it.

| Moment | Registrations | Timers | Saved writes | Chat lines | Addon windows on screen |
|---|---|---|---|---|---|
| Up | 68 | 13 | counted from 0 after the disable | same | 8 |
| Disabled | 1 | 0 | 0 | 0 | 0 |
| After every event, 44 handlers reached | 1 | 0 | 0 | 0 | 0 |
| Logged in already disabled, then 30 timer rounds | 1 | 0 | 0 | 0 | not counted |

The one registration left is `WHO_LIST_UPDATE` on the mock of Blizzard's own Who list. That is the event Better Who holds off while it runs and gives back when it stops (`tests/test_disabled.lua`, case 6c).

Code read beside it: `NS.StandDown` in `core/BetterWho.lua` runs each module's step, then `addon:UnregisterAllEvents()` (`:167`), `addon:CancelAllTimers()` (`:168`) and `NS.BusStandDown()`. Every timer in the load list is made with `ScheduleTimer`; there is no `C_Timer` call. The only `OnUpdate` is the model drag in `modules/ModelView.lua`, cleared on release and on hide.

The ten steps in `tests/test_disabled.lua`: 1 and 2-3 as named cases; 4 with 4b to 4f; 5 with 5b; 6 with 6b to 6d, each fire counted through `__fireUnconditional`; 7 with 7b and 7c; 8, 9 and 10 as named cases, 10 through the kit's `assertLatchHoldOrder`. Steps 3, 6 and 10 carry `red under` comments.

## Censuses

- **Icon crops (BW-018):** `grep -rnE '0\.0[78]|0\.9[23]|5:59|:64:64' core modules settings defaults`: 3 hits, a skin color in `core/SkinSetup.lua:45`, the star mark in `core/Stars.lua:86`, and `modules/UnitTip.lua:237`.
- **Typed arrows (BW-019):** `grep -rn '‹\|›' core modules settings`: 5 hits, 3 of them comments in `modules/GuildsTab.lua`, and the two lines filed.
- **TOC notes (BW-020):** `grep -nE '__parts'` on file-scope `local` lines of the load list: 10 files read `Store.__parts`. All but `modules/StoreKeep.lua` have a comment in the TOC. Other lines with no comment were read: `core\State.lua`, `core\EnvSetup.lua`, `core\Database.lua` and `settings\Profiles.lua` read nothing that a later move could break, `modules\Self.lua` needs only `core\BetterWho.lua`, which the header order guarantees, and the four windows after `modules\Interactions.lua` share its comment.
- **Suites in `docs/testing.md` (BW-021):** 76 tracked `tests/test_*.lua`, 74 rows. Missing: `test_api` (4 cases) and `test_reads` (34).
- **Documentation map:** each of the 23 `.md` pages outside the frozen stores has exactly one row in `docs/ARCHITECTURE.md`.
- **Line endings:** AUDIT.md's byte count over all 776 tracked files: 0 stray.
- **`.pkgmeta`:** check (a) and (b) print nothing. Check (c) prints `FALSE CLAIM` for `tools`.
- **Plans (BW-016):** `git ls-tree -r a94ee41 docs/superpowers` (the last audit's commit) has no `feedback-4`, `-5` or `-6` file; HEAD has a plan and mockups for each, and no `-design.md`.
