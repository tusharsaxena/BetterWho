# Evidence: Ka0s Better Who, 2026-12-31, second run

All commands ran from the repo root at `1208ad4`. "Authored Lua" is `git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)'`: 203 files, `tests/` included, vendored code left out.

## Cited lines, read again

| Citation | Text |
|---|---|
| `BetterWho.toc:107` | `# Conventional: builds the launcher object at load; Register() runs from OnEnable.` |
| `BetterWho.toc:176-177` | `modules\InspectStats.lua`, then `modules\Self.lua` with no comment |
| `BetterWho.toc:178` | `# Conventional: NS.Statistics, what is drawn of someone's statistics, read by the cards at CALL time.` |
| `BetterWho.toc:241` | `# LOAD-BEARING: after modules\CardData.lua and modules\CardView.lua, its file-scope upvalues; NS.CardSections, the` (no word of Statistics) |
| `BetterWho.toc:292-293` | `# Conventional: NS.HistoryView, the History tab's model [...] read by modules\HistoryTab.lua` / `# and the Insights tab at CALL time; [...]` |
| `BetterWho.toc:297` | `# Conventional: NS.FilterBar, the History and Insights tabs' filter bar, built and painted by both at CALL time.` |
| `BetterWho.toc:317` | `# Conventional: NS.Saved, the saved searches; it calls modules\SearchTab.lua's AddMenuSource at FILE SCOPE (the` |
| `core/LauncherSetup.lua:6` | `-- LOAD-BEARING: reads NS.Constants (the brand and the 128 px logo) at file load.` |
| `core/LauncherSetup.lua:48` | `label   = NS.Constants.BRAND,` |
| `modules/CardSections.lua:55` | `local NONE_TIP = { pve = NS.Statistics.NONE_TIP }` |
| `modules/HistoryTab.lua:56` | `local HV = NS.HistoryView` |
| `modules/HistoryTab.lua:60` | `HT.BAR_H, HT.HEADER_H, HT.ROW_H = NS.FilterBar.BAR_H, 20, 22` |
| `modules/InsightsTab.lua:46` | `local HV = NS.HistoryView` |
| `modules/Saved.lua:758` | `NS.SearchTab.AddMenuSource(S.MenuRows)` |
| `modules/Self.lua:306` | `local EV = NS.FEATURE_EVENTS` |
| `libs/LibKa0s/WidgetsSaveBox.lua:75` | `local JUST = 2                          -- seconds "justSaved" lasts` |
| `libs/LibKa0s/WidgetsSaveBox.lua:158` | `timers.After(JUST, function() expire(slot, mark) end)` |
| `libs/LibKa0s/WidgetsSearchBox.lua:151` | `local DEBOUNCE = 0.15` |
| `libs/LibKa0s/WidgetsSearchBox.lua:324` | `timers.After(delay, function()` |

## Suites and measures

| Command (through `ka0s-bounded`) | Output |
|---|---|
| `luacheck .` | 0 warnings / 0 errors in 203 files |
| `lua tests/run.lua --jobs 4` with `KA0S_KIT_CLIENT=forever` | 1390 passed, 0 failed, 1 skipped, 1391 total |
| `lua tests/perf.lua` | 45 budget checks, 0 over. `history_render_150k` 4.8 of 10 ms |
| `bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | pass; 0 warnings, 7359 functions, highest CCN 15, average 2.8 |

Drift from the last bundle (`20261228-010019`, `5fe51c6`, 115 commits behind): 6677 to 7359 functions, still 0 warned. Files at 1000 lines or more: 10 to 11, the new one `tests/test_history.lua` at 1141.

## BW-025: how the load order was measured

The audit did not trust the notes. In a scratch copy it loaded the addon with an `NS` table that records which file first published each member and which file read it while loading. It then kept the reads between two files of the same TOC section, 50 files of them, and compared each with the notes on both lines. A note on either line counted, as in the standard's own example. It then moved lines in the copy:

| Move | Result |
|---|---|
| `modules/Statistics.lua` below `modules/CardSections.lua` | `modules/CardSections.lua:55: attempt to index field 'Statistics' (a nil value)` |
| `modules/HistoryView.lua` below `modules/HistoryTab.lua` | `modules/HistoryTab.lua:61: attempt to index local 'HV' (a nil value)` |
| `modules/FilterBar.lua` below `modules/HistoryTab.lua` | `modules/HistoryTab.lua:60: attempt to index field 'FilterBar' (a nil value)` |
| `modules/SearchTab.lua` below `modules/Saved.lua` | `modules/Saved.lua:758: attempt to index field 'SearchTab' (a nil value)` |
| `modules/LetterMenu.lua`, a truly conventional line, below `modules/HistoryTab.lua` | loads |

`core\LauncherSetup.lua` is covered by the note on `core\Constants.lua` ("read at FILE SCOPE by the setup files below"); its own line contradicts that note.

## The save-box rule, new in v2.154.0

`grep -rnE '"EditBox"|InputBoxTemplate|OnEditFocusLost|OnEnterPressed|SaveBox|SearchBox\(' --include='*.lua' core modules settings`, each hit read:

| Box | Where | Kind |
|---|---|---|
| The note | `modules/CardView.lua:1396`, on both cards and each party summary row | `W.SaveBox`, bound by person and history |
| "+ tag" line | `modules/Card.lua:396`, the same places | `W.SaveBox` add box, bound the same way |
| Search tab, filter bar, Guilds, Build window | `modules/SearchTab.lua:793`, `modules/FilterBar.lua:204`, `modules/GuildsTab.lua:422`, `modules/SearchBuilder.lua:486` | Exempt: search boxes, and a form with its own Save |
| *Add a zone*, the recruit message | `settings/Pages.lua:44`, `settings/PageRows.lua:651` | Settings pages: AceGUI's own box, as `options-ui-§36` asks |

- Nothing stores or wipes on losing the keys, hiding or repainting: `OnEditFocusLost` has no hit.
- The unsaved text is session memory (`modules/Drafts.lua`), not a saved variable.
- `tests/test_drafts.lua` types, leaves, repaints, closes, opens, saves by Enter and by the button, takes back with Escape, moves to another person and has a refused save, for the note in three places and the tag in two.
- Smoke rows CARD-70 to CARD-74 and the party summary's cover it in the game; CARD-70 is the owner's pass.
- With no library, `core/WidgetsSetup.lua:97` builds a plain box that Enter alone stores: the stub.

## Libraries

- `diff -r` of LibKa0s at tag v1.152.0 (`c437aac`, the same on the remote) against `libs/LibKa0s`: only files missing on the addon side, all allowed: undeclared icons, the sound art, and the Forever data that `LibKa0s forever: no.` prunes. No differing file, no extra file.
- `diff -r` of the tag's `testkit` against `tests/_kit`: empty.
- Icons: 24 declared, 24 files present, with the attribution files beside them. Every name passed to `NS.Icon` is declared.

## The disabled state, measured for this audit

Not taken from an earlier bundle. The probe took a fresh addon with three people in its history, ran all 16 window openers of `tests/test_disabled.lua`'s own list, none of which failed, and opened the four tabs (some windows replace one another or sit inside one, so 7 were on screen at the switch), asked for a read of the player's own character, marked a tag as new and fired five events to arm timers. Then `enabled` was written false through the one write seam. Then every baseline event was fired, each registered handler was called directly, and each permanent hook was run. It ran once out of combat and once in it, with the same result.

| Moment | Registrations | Timers | Saved writes | Chat lines | Addon windows on screen |
|---|---|---|---|---|---|
| Up | 68 | 5 | not compared | not compared | 7 |
| Disabled | 1 | 0 | 1, the switch itself | 0 | 0 |
| After every event, 44 handlers reached, 30 timer rounds | 1 | 0 | 0 | 0 | 0 |
| A separate login with `enabled` already false, before its first `OnEnable`, 30 timer rounds | 0 | 0 | 0 | 0 | the main window is not up |

The one registration left after the switch is `WHO_LIST_UPDATE` on the mock of Blizzard's own Who list, which Better Who holds off while it runs and gives back when it stops.

While disabled, `version`, `get`, `set`, `reset`, `list`, `perf`, `help`, `debug`, `diagnostics` and `debug diagnostics` gave their normal output, `config` and the bare slash opened the panel, and `show`, `sim`, `skin` and `party` each refused on one line.

**BW-023.** The same probe, with a text box used just before the switch:

| Act | Timers after the act | After the disable | When it then ran |
|---|---|---|---|
| A note saved on the full card | 2 | **1** | 0 writes, 0 lines, 0 timers |
| Text typed in the History tab's search box | 1 | **1** | the same |

The ten steps of `slash-commands-§7` in `tests/test_disabled.lua`: 1 at `:63`, 2 and 3 at `:76`, 4 at `:85`, 5 at `:115`, 6 at `:134` (the combat-entry event by name, each fire shown to reach a handler), 7 at `:168`, 8 at `:272`, 9 at `:332`, 10 at `:350`. Steps 3, 6 and 10 carry `red under` comments.

## Censuses

- **README words:** `sed -n '/^### Player cards/,/^### After/p' README.md | grep -v '^#' | wc -w`: 298 (304 at the last audit). The other eight parts are under 200, and the whole section by the rule's command is 1368.
- **Icon crops:** `grep -rnE 'SetTexCoord\(|:64:64:|ICON_ZOOM|ICON_CROP|iconZoom' --include='*.lua' core modules settings`: one hit, `core/Stars.lua:86`, a Ka0s mark.
- **Typed marks and atlases:** a grep for typed arrows, checks and crosses in `core modules locales` finds none on a control. `SetAtlas` has two hits, `modules/CardView.lua:694` (the player's class picture) and `modules/ModelView.lua:37` (the register's row).
- **Close buttons:** `grep -rn 'MakeCloseButton(' --include='*.lua' core modules settings`: the one wrapper (`core/CoreSetup.lua:111`) and three calls to it.
- **Documentation:** each page outside the frozen stores has one row in the map. Every `tests/test_*.lua` is in `docs/testing.md`, and every file under `core/`, `modules/`, `settings/`, `defaults/` and `locales/` is in `docs/module-map.md`. The quirks block has no difference from the fetched `forever-quirks.md`.
- **Re-vendor record:** AUDIT.md's two lists: 11 tags vendored, 11 recorded, none missing.
- **Line endings:** AUDIT.md's byte count over all 829 tracked files: 0 stray.
- **Messages, chat, clients, settings window:** no literal message name at a call site, no `SendChatMessage`, no `WOW_PROJECT_*` read outside `core/Compat.lua`, no host call that opens or closes Blizzard's settings window, no `ForeverDB` read, no `C_Timer` call.
