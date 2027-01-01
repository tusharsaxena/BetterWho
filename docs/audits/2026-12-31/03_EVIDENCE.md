# Evidence: Ka0s Better Who, 2026-12-31

All commands ran from the repo root at `913533c`. "Authored Lua" is `git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)'`: 202 files. The "load list" is the 114 authored `.lua` lines of `BetterWho.toc`; it leaves out `libs/` and `tests/`.

## Cited lines, read again

| Citation | Text |
|---|---|
| `libs/LibKa0s/WidgetsSaveBox.lua:69` | `local JUST = 2                          -- seconds "justSaved" lasts` |
| `libs/LibKa0s/WidgetsSaveBox.lua:221` | `timers.After(JUST, function()` |
| `libs/LibKa0s/WidgetsSearchBox.lua:151` | `local DEBOUNCE = 0.15` |
| `libs/LibKa0s/WidgetsSearchBox.lua:324` | `timers.After(delay, function()` |
| `modules/CardView.lua:1396` | `local box = NS.MakeSaveBox(sec, { hint = L["Add a note"], maxLetters = 200, drafts = Drafts.notes,` |
| `modules/Card.lua:396` | `local box = NS.MakeSaveBox(line, { add = true, hint = L["New tag"], maxLetters = 32, tail = line.toneButton,` |
| `modules/FilterBar.lua:204` | `local box = NS.MakeSearchBox(row, nil, { hint = L["Search names, guilds, zones..."], clear = true,` |
| `modules/GuildsTab.lua:422` | `local box = NS.MakeSearchBox(parent, nil, { hint = hint, clear = true, onChange = onChange })` |
| `core/BetterWho.lua:168` | `addon:CancelAllTimers()` |
| `README.md:115` | `### Player cards` |
| `modules/UnitTip.lua:237` | `words[i] = r.icon and ("\|T%s:%d:%d:0:0:64:64:5:59:5:59\|t %s"):format(r.icon, ICON_SIZE, ICON_SIZE, r.text)` |
| `libs/LibKa0s/Widgets.lua:892` | `function lib.IconText(icon, size, width, z)` |
| `modules/GuildsTab.lua:871` | `v.back = barButton(top, 74, L["‹ Guilds"], function() GT.Back() end, L["Go back to the guild list."])` |
| `modules/GuildsTab.lua:1187` | `host.who.text:SetText(L["/who all of %s ›"]:format(d.name))` |
| `CLAUDE.md:58` | `LibKa0s icons: chevron-down, chevron-right, chevron-up, clear, ...` (no `chevron-left`) |
| `BetterWho.toc:145` | `modules\StoreKeep.lua`, directly under `modules\StoreContacts.lua` with no comment |
| `modules/StoreKeep.lua:34` | `local parts = Store.__parts` |
| `.pkgmeta:14` | `- tools            # authored generators (layout-§1): never loaded, never shipped` |

The rule behind BW-023, `slash-commands-§7`: "A feature-path callback that can fire after a stand-down **MUST** be armed on a cancelable timer [...] and that timer **MUST** be canceled at stand-down."

## Suites and measures

| Command (through `ka0s-bounded`) | Output |
|---|---|
| `luacheck .` | 0 warnings / 0 errors in 202 files |
| `lua tests/run.lua --jobs 4` with `KA0S_KIT_CLIENT=forever` | 1368 passed, 0 failed, 1 skipped, 1369 total |
| `lua tests/perf.lua` | 45 budget checks, 0 over. Nearest to its frame budget: `nameplate_burst_capital_new`, 21.5 of 32 ms |
| `bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | pass; 0 warnings, 7264 functions, highest CCN 15, average 2.8 |

Drift from the last bundle (`20261228-010019`, `5fe51c6`, 81 commits behind): 6677 to 7264 functions, still 0 warned. Files at 1000 lines or more: 10 to 11, the new one `tests/test_history.lua` at 1141.

## Libraries

- `diff -r` of LibKa0s at tag v1.151.0 (a `git archive` of the sibling's local tag) against `libs/LibKa0s`: only files missing on the addon side, all allowed: undeclared icons, the sound art, and the Forever data that `LibKa0s forever: no.` prunes. No differing file, no extra file.
- `diff -r` of the tag's `testkit` against `tests/_kit`: empty.
- `grep -n 'Bundles \[LibKa0s\]' CLAUDE.md README.md`: one hit, `CLAUDE.md:57`.
- Icons: 23 declared, 23 `.tga` files present. `minimise`, `expand`, `move` and `volume-high` are drawn by the library for the fold, the drag lists and the sound rows.

## The disabled state, measured for this audit

Not taken from an earlier bundle. Extra cases, not kept, ran in a scratch copy of HEAD on a fresh addon with three people in its history. They opened all 16 windows of `tests/test_disabled.lua`'s own list and the four tabs, typed a note and a tag without saving them, marked a tag as new, and fired five events to arm timers. Then `enabled` was written false through the one write seam. Then every baseline event was fired, and each registered handler was called directly. It ran once out of combat and once in it, with the same result.

| Moment | Registrations | Timers | Saved writes | Chat lines | Addon windows on screen |
|---|---|---|---|---|---|
| Up | 68 | 5 | not compared | not compared | 8 |
| Disabled | 1 | 0 | 1, the switch itself | 0 | 0 |
| After every event, 44 handlers reached, 30 timer rounds | 1 | 0 | 0 | 0 | 0 |
| Logged in already disabled, then 30 timer rounds | 1 | 0 | 0 | 0 | 0 |

The registration left is `WHO_LIST_UPDATE` on the mock of Blizzard's own Who list, which Better Who holds off while it runs and gives back when it stops. The unsaved note and tag were not stored by the stand-down.

**BW-023.** The same probe, with a text box used just before the switch:

| Act | Timers before | After the act | After the disable | When it then ran |
|---|---|---|---|---|
| A note saved on the full card | 1 | 2 | **1** | 0 writes, 0 lines, 0 windows, 0 timers |
| Text typed in the Guilds tab's search boxes | 0 | 2 | **2** | the same |
| Text typed in the History tab's search boxes | 0 | 3 | **3** | the same |

The probe typed into every search box it found on screen, so 2 and 3 are boxes used at once; a player leaves one. The addon's own timer for the note's card (the 1 before) was canceled.

While disabled, `version`, `get`, `list`, `perf`, `help`, `debug` and `diagnostics` gave their normal output, `config` and the bare slash opened the panel (or gave the usual combat line in combat), and `show` refused on one line.

The ten steps in `tests/test_disabled.lua` were read against `slash-commands-§7`: each has its case, steps 2 to 3, 4, 6, 8, 9 and 10 carry `red under` comments, and each fired event is shown to reach a handler through `__fireUnconditional`.

## Censuses

- **Registrations and timers:** every `RegisterEvent` of the load list goes through `NS.SafeRegisterEvent` in `NS.RegisterRuntime`; the messages are on `NS.NewBusTarget`; every timer is `ScheduleTimer`, with no `C_Timer` call. The one new timer, `modules/Drafts.lua:109`, is one of them.
- **README words (BW-024):** `sed -n '/^### Player cards/,/^### After/p' README.md | grep -v '^#' | wc -w`: 304. The same on the last audit's commit `b676f95`: 290. The other eight parts: 81 to 196. The whole section by the rule's command: 1308.
- **Icon crops (BW-018):** `grep -rnE 'SetTexCoord\(|:64:64:|ICON_ZOOM|ICON_CROP|iconZoom|[Zz]oom' --include='*.lua' core modules settings`: 10 hits. Two write markup, `core/Stars.lua:86` (a Ka0s mark) and `modules/UnitTip.lua:237`; the rest are the model's zoom.
- **Typed arrows (BW-019):** non-ASCII text in `locales/enUS.lua`: 28 keys, two of them with an arrow (`:181`, `:1381`).
- **TOC notes (BW-020):** 10 files read `Store.__parts` at file scope; all but `modules/StoreKeep.lua` have a comment.
- **Documentation:** each page outside the frozen stores has one row in the map. Every `tests/test_*.lua` is in `docs/testing.md`, and every file under `core/`, `modules/`, `settings/`, `defaults/` and `locales/` is in `docs/module-map.md`.
- **BW-021's places:** no `v1.1xx` number is left in `docs/ARCHITECTURE.md` or `docs/testing.md`, and no page names `settings-coverage`.
- **Re-vendor record:** AUDIT.md's two lists: 10 tags vendored, 10 recorded, none missing.
- **Line endings:** AUDIT.md's byte count over all 808 tracked files: 0 stray. `.gitattributes` equals the canonical 85 lines.
- **`.pkgmeta`:** checks (a) and (b) print nothing. Check (c) prints `FALSE CLAIM` for `tools`.
- **Messages, chat, clients, settings window:** no literal message name at a call site, no `SendChatMessage`, no `WOW_PROJECT_*` read outside `core/Compat.lua`, no host call that opens or closes Blizzard's settings window, no `ForeverDB` read.
