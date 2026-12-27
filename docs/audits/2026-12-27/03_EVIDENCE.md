# Evidence: Ka0s Better Who, 2026-12-27

Lines are at `a8852d0`. "Scratch clone" is a `git clone` of that commit outside the repo. `B` stands for `~/.claude/dev-copilot/bin/ka0s-bounded`.

## Mechanical checks

| Check | Command and scope | Result |
|---|---|---|
| Suite, Retail | `B lua tests/run.lua`, scratch clone | 912 passed, 0 failed, 2 skipped, 914 total, exit 0 |
| Suite, WoW Forever | `KA0S_KIT_CLIENT=forever B lua tests/run.lua`, scratch clone | 912 passed, 0 failed, 1 skipped, 913 total, exit 0 |
| Lint | `B luacheck .`, scratch clone; excludes `libs/`, `tests/_kit/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/` | 0 warnings, 0 errors in 158 files |
| Frame budgets | `B lua tests/perf.lua`, both profiles | 26 checks, 0 over, exit 0 on each |
| Library payload | `diff -r LibKa0s@v1.143.0/LibKa0s libs/LibKa0s` | Only upstream-only lines: undeclared icons, voice packs and the Forever data files. No differing file, nothing extra |
| Test kit | `diff -r LibKa0s@v1.143.0/testkit tests/_kit` | Empty |
| Provenance | `grep -n 'Bundles \[LibKa0s\]' CLAUDE.md README.md` | One hit in `CLAUDE.md`, none in `README.md` |
| Line endings | The playbook's byte count over `git ls-files -z`, whole tracked set, real working tree | 0 strays |
| `.gitattributes` | `diff` against `line-endings`' client-bound body | Empty |
| Quirks blocks | `diff` of each block against `client-quirks.md` and `forever-quirks.md` at v2.144.0 | 319 and 307 lines, both identical |
| Complexity | `B bash tests/_kit/run-automated-tests.sh --suite complexity`, scratch clone | fail: 7 warnings, max CCN 27, 41146 NLOC in 5120 functions, 2 blind files |
| LOC | `git ls-files '*.lua' \| grep -vE '^(libs/\|tests/_kit/)' \| xargs wc -l` | None over 1500; 6 from 1006 to 1460 |

## BW-001 and BW-002: own steppers, own waiting note

- `grep -rnE 'Stepper|LoadingState|WhenIdle' core modules settings` in the scratch clone: no hit.
- `libs/LibKa0s/Stepper.lua:54`: `local MAJOR, MINOR = "LibKa0s-Stepper-1.0", 3`
- `libs/LibKa0s/WidgetsLoading.lua:74`: `function lib.LoadingState(parent, opts)`
- `modules/Store.lua:743`: `C_Timer.After(0, fn)`
- `modules/Guilds.lua:181`: `if C_Timer and C_Timer.After then return C_Timer.After(0, fn) end`
- `modules/HistoryTab.lua:118`: `if C_Timer and C_Timer.After then C_Timer.After(0, fn) else fn() end`
- `modules/InsightsTab.lua:120`: `if C_Timer and C_Timer.After then C_Timer.After(0, function() size(r) end) else size(r) end`
- `modules/GuildsTab.lua:294`: `C_Timer.After(0, function() pump(false, g) end)`
- No combat check: `grep -n InCombat` over `core modules settings` has no hit in these five files.
- Notes: `modules/GuildsTab.lua:667`, `modules/HistoryTab.lua:427` and `modules/InsightsTab.lua:244` each show `L["Reading your sightings..."]`.

## BW-003: timers that survive a disable

`git ls-files 'core/*.lua' 'modules/*.lua' 'settings/*.lua' | xargs grep -nE 'C_Timer\.After\('` gives 11 call sites: `GuildsTab.lua` 129 and 294, `Guilds.lua` 181, `HistoryTab.lua` 118 and 796, `InsightsTab.lua` 110, 120, 127 and 584, `SearchStart.lua` 297, `Store.lua` 743.

- `modules/GuildsTab.lua:129`: `C_Timer.After(GT.RELOAD_S, function()`
- `modules/HistoryTab.lua:796` and `modules/InsightsTab.lua:584`: `C_Timer.After(wait, function()`

Probe (scratch clone, the kit's recording mocks): open a tab, let its read land, send `PERSON_UPDATED`, write `enabled = false` through the seam, read `M.__timers()`:

```
PROBE history: bare one-shots before=0 () after disable=0 () live set after=0
PROBE insights: bare one-shots before=1 (2) after disable=1 (2) live set after=1
PROBE guilds: bare one-shots before=1 (2) after disable=1 (2) live set after=1
```

The History tab armed nothing in this probe; its timer at line 796 has the same shape.

## BW-004: the chat filter

- `modules/WhoHook.lua:41`: `-- THE HOOKS (HookScript on the list, the chat filter) cannot be removed: each body returns at once`
- `modules/WhoHook.lua:355`: `filterOn = NS.Compat.AddChatFilter("CHAT_MSG_SYSTEM", function(...) return Hook.ChatFilter(...) end)`
- `core/Compat.lua:499`: `function Compat.AddChatFilter(event, fn)`. There is no remove beside it.
- `wow-ui-source@1b7e710:Interface/AddOns/Blizzard_ChatFrameBase/Shared/ChatFrameFilters.lua:207`: `function ChatFrameUtil.RemoveMessageEventFilter(event, callback)`. The same line at `@2b3f093` (WoW Forever).

## BW-005: the prune in combat

- `modules/Capture.lua:286-292`: `pruneStep` checks `NS.IsStoodDown()` only, then calls `NS.Store.Prune(Capture.now(), Capture.PRUNE_MS)`.
- `modules/Capture.lua:299`: `pruneTimer = addon:ScheduleTimer(pruneStep, delay or Capture.PRUNE_DELAY)`
- For contrast, `modules/StoreSides.lua:52`: `return NS.Compat.InCombatLockdown() or NS.IsTestMode() or (NS.Sim and NS.Sim:IsActive()) or false`
- Probe: with `InCombatLockdown` answering true and the login timers fired: `PROBE prune calls while in combat 1`

## BW-006: the disabled-state suite

- `tests/test_disabled.lua:41-43`: `showEverything` calls `NS.Window.Show()` and nothing else.
- `tests/test_disabled.lua:59`: the timer queue is emptied before the baseline.
- `tests/test_disabled.lua:88`: `NS.addon:ScheduleTimer(function() end, 5)`, the only timer step 4 sees.
- `tests/test_disabled.lua:134-166`: step 6 fires registered events; no hook callback is called.
- `tests/test_disabled.lua:187-190`: a live verb is only checked for the absence of the refusal.
- What works: steps 2 to 3 read the mock's registry (lines 76 to 83), step 6 proves each fire reached a handler (157 to 161), and the `red under` comments are at 77, 146 and 351.

What the stand-down does right, in `core/BetterWho.lua` `NS.StandDown`: it runs the module steps, hides the windows, stops the simulator, closes the picker, then `UnregisterAllEvents`, `CancelAllTimers` and `NS.BusStandDown`.

## BW-007: budget scenarios

`grep -c` over `tests/perf.lua` and `tests/perf_bigdata.lua` for `Popup.Show`, `Interactions`, `Whereabouts`, `TalentWindow`, `StatsWindow`, `PartySummary`, `SearchBuilder` and `Sim`: 0 each. The host-built page bodies are `PR.ZonesTab` and `PR.HistoryTail` in `settings/Pages.lua`.

## BW-008: complexity

| CCN | Function |
|---|---|
| 27 | `B.Open`, `modules/SearchBuilder.lua:661-684` |
| 19 | anonymous, `tests/test_testdata.lua:148-184` |
| 17 | `P.InspectTalentSource`, `modules/SimScenario.lua:255-273` |
| 17 | `countMember`, `modules/Guilds.lua:220-229` |
| 17 | `nameOf`, `tests/test_tips.lua:82-94` |
| 17 | anonymous, `tests/test_testdata.lua:213-261` |
| 16 | `tallySample`, `tests/test_testdata.lua:35-46` |

Most of these are guards and defaults rather than tangled flow; `B.Open` holds real branching as well. Blind files: `tests/test_modal.lua` (46 of 47 functions listed), `tests/test_unittip.lua` (79 of 81). The newest committed bundle, `20261225-041403`, measured `de33fdb`, 210 commits behind, with max CCN 15 and no warning. `docs/automated-tests/RESULTS.md` lists `modules/Store.lua` at 1287 with "split the walkers out to their own file before it passes 1400".

## BW-009 to BW-012

- `tests/run.lua:110`: `surfaces = {`, with three entries: "the Better Who window", "the Better Who window in test mode", "the debug console".
- `modules/TalentWindow.lua:168`: `b:SetFrameLevel(t:GetFrameLevel() + 2)`
- `core/Constants.lua:49`: `STRATA = { WINDOW = "MEDIUM", POPUP = "HIGH", MODAL = "DIALOG" },`
- `DEPENDENCIES.md:20`: `- **Large data: none** (performance-§14). Better Who reads no ForeverDB data; its CLAUDE.md declares`
- `docs/performance.md:155-156`: "Its own large data is the history store (spec §6.5): the 150k scenarios above."
- `CLAUDE.md:36`: ``**Retail and WoW Forever** (roster Clients `Retail · Forever`, clients-§2).``
- `grep -rn 'BetterWho\|Better Who'` over the fetched standard: no roster row in `ADDONS.md`.

## BW-013 and BW-014: docs

- `docs/ARCHITECTURE.md:121`: ``- the typed `/who`'s `SlashCmdList.WHO` entry wrapped, passing straight to Blizzard's handler when``. Against `modules/WhoHook.lua:14`, "NEVER calls Blizzard's handler", and `docs/taint.md:86`, "The wrapper **never calls Blizzard's handler**".
- `docs/ARCHITECTURE.md:209-210`: ``Only `docs/automated-tests/<run>/` exists today.`` `docs/reviews/2026-12-25/`, two `docs/revendor/` bundles and `docs/superpowers/` are in the tree.
- `docs/ARCHITECTURE.md:221-222`: "Four files are on notice", Store "at 1453". `wc -l` gives Store 1460, SearchTab 1246, `tests/test_card.lua` 1175, GuildsTab 1140, `core/Compat.lua` 1076, `tests/test_partyrun.lua` 1006.
- `docs/ARCHITECTURE.md:91`: "Thirty-one events in fifty-three". Probe on Retail: `PROBE events 31 rows 55 verbs 22`.
- `docs/settings-panel.md:7`: "the three Record switches". `settings/PageRows.lua` registers `capture.who` and `capture.world`.
- `DEPENDENCIES.md:21`: ``no `LibKa0s forever:` line, which means no.`` `CLAUDE.md:47`: `LibKa0s forever: no.`

## BW-015 to BW-017

- `grep -rn 'glyph' tests/*.lua`: two hits in `tests/test_card.lua`, neither a guard call. `Kit.scanDisplayGlyphs()` run in the scratch clone: 4 hits, `modules/InspectStats.lua:167` twice (a space character) and `modules/Statistics.lua:91` twice (full-width brackets).
- `docs/superpowers/plans/` holds four plans; `specs/` holds one design file, `2026-12-26-ux-redesign-design.md`.
- `settings/Slash.lua:114`: `PerfHeldLine    = function() return "Not available during a performance capture." end,`. The live path, `core/LifecycleSetup.lua:20`, returns it through `NS.L`.
