# Deviations: Ka0s Better Who, 2026-12-27

Measured against standard v2.144.0. Grades are impact, not rule strength; each entry says whether the rule is a MUST.

## Tally

| Basis | High | Medium | Low | Info | Total | MUST failures |
|---|---|---|---|---|---|---|
| Headline: roots only | 0 | 4 | 8 | 3 | **15** | **12** |
| Including `derived from` dependents | 0 | 4 | 9 | 4 | **17** | **13** |

No High: nothing found loses saved data, raises an error or prints or writes while the addon is off.

## Medium

**BW-001. Stepped reads use the addon's own steppers, not the library's.** `performance-§13` (MUST), anti-pattern #47.
The History, Insights and Guilds reads and the store's walk step themselves with `C_Timer.After(0, ...)`. `LibKa0s-Stepper-1.0` is vendored and nothing calls it. These steppers do not pause in combat, so an open tab keeps reading at about 4 ms a frame during a fight.
Fix: run the reads through `Stepper:New`, canceled at the stand-down.

**BW-003. One-shot timers survive a disable.** `slash-commands-§7` (MUST), anti-pattern #85.
Eleven bare `C_Timer.After` calls sit on feature paths. Turning the addon off with the Insights or Guilds tab open left one 2-second timer armed in a headless probe. Each callback checks first and does nothing, so nothing is painted or written; the rule applies whatever the body checks.
Fix: use AceTimer or `C_Timer.NewTimer`, and cancel at the stand-down.
Not a dependent of BW-001: the re-read timers are not steppers and would survive its fix.

**BW-004. The chat filter stays registered while disabled.** `slash-commands-§7` (MUST).
The `CHAT_MSG_SYSTEM` filter is added once and never removed. The code says it cannot be, but both clients ship `ChatFrameUtil.RemoveMessageEventFilter`. The body lets every line pass while disabled, so the only cost is a call per system line.
Fix: add `Compat.RemoveChatFilter`, and call it at the stand-down.

**BW-005. The history prune can run in combat.** `performance-§14` (MUST), anti-pattern #138.
The prune armed 10 seconds after login rewrites the saved history in 4 ms slices and never checks combat. A probe with combat on reached `Store.Prune`. A `/reload` in a fight is enough to meet it. The two other clean-ups do check.
Fix: hold in `pruneStep` while in combat, as `modules/StoreSides.lua` does.

## Low

**BW-002. Waiting views show a hand-written note.** `performance-§13` (MUST). *Derived from BW-001.*
The three tabs show "Reading your sightings..." instead of the library's `W.LoadingState`.
Fix: use `LoadingState` when the reads move to the stepper.

**BW-006. The disabled-state suite misses what BW-003 and BW-004 left behind.** `slash-commands-§7` (MUST), `testing-§12`.
- Step 4 arms its own AceTimer and never the addon's timers.
- Step 5 opens the main window only, not the popup, the party summary, the search builder or the windows over the cards.
- Step 6 fires events but none of the one-way hooks, and does not check that the stand-up applies what they skipped.
- Step 7 checks that `config` and the schema CLI do not refuse, not that they give their normal output.

Fix: extend the four steps, each shown to fail first.

**BW-007. Several windows and transitions have no budget scenario.** `performance-§13` (MUST).
Missing: the popup card, the four windows over the cards, the party summary, the search builder, opening a person's card, starting a simulation, and the settings pages the addon builds itself (Capture's zone list, Data's history tools). `docs/performance.md` gives no reason for leaving them out.
Fix: add a scenario for each, or name the ones that cannot be driven headless.

**BW-008. The complexity record is behind and the release gate would fail.** `performance-§10`, `automated-tests-§3`. Not a MUST failure today, because the checkpoint is the release.
Seven functions are over CCN 15, the highest `B.Open` in `modules/SearchBuilder.lua` at 27. `lizard` misses functions in two test files. The committed record is 210 commits old and shows none. `modules/Store.lua` is at 1460 lines; its accepted note said to split it before 1400.
Fix: split the seven functions, repair the two test files, split the store's walkers, then record a new run.

**BW-009. The skin-switch test covers three surfaces.** `skinning-§9` (MUST), anti-pattern #110.
`Kit.skinSwitch.surfaces` lists the main window, the same window in test mode and the debug console. The popup, party summary and its notice, search builder and the four windows over the cards are missing.
Fix: declare each one.

**BW-010. The layers table is not used everywhere and one key is misnamed.** `frame-layering-§5` (MUST).
`modules/TalentWindow.lua` sets a frame level with a bare `+ 2`. The table names its two window layers `WINDOW` (MEDIUM) and `POPUP` (HIGH), where `frame-layering-§1` publishes `WINDOW_PERSISTENT` and `WINDOW`. Its comment leaves out the four windows over the cards.
Fix: use `LEVEL.CONTENT`, rename the keys, complete the comment. Nothing moves on screen.

**BW-011. The history is not declared as large data.** `performance-§14` (MUST).
`DEPENDENCIES.md` says "Large data: none", while `docs/performance.md` calls the history store the addon's own large data and steps it because it passes the budget. The diagnostics report has no line for its build time.
Fix: add the `Large data` row and the report line.

**BW-012. The addon is not in the roster.** `clients-§2` (MUST).
`CLAUDE.md` cites "roster Clients `Retail · Forever`", but `standards/ADDONS.md` has no Better Who row, so its clients, launcher entries, picker preview and sim checkbox are not declared.
Fix: add the row in WowAddonStandards. This is upstream work, not a change here.

**BW-013. Live docs disagree with the code.** `documentation-§5` (MUST). One finding, six places:
- `docs/ARCHITECTURE.md` says a typed `/who` passes to Blizzard's handler when the setting is off. The code and `docs/taint.md` say it never does.
- It says only `docs/automated-tests/<run>/` exists; reviews, re-vendor bundles and `docs/superpowers/` exist too.
- It says four files are on notice and Store is at 1453. It is six files, and 1460.
- It says fifty-three event rows. There are 55.
- `docs/settings-panel.md` says three Record switches. There are two.
- `DEPENDENCIES.md` says `CLAUDE.md` has no `LibKa0s forever:` line. It has one.

Fix: one docs pass.

## Info

**BW-014. Undated counts in the hub.** `documentation-§6` (SHOULD). *Derived from BW-013.*
"Thirty-one events in fifty-three rows", "Twenty-two verbs" and "Four files" go stale on each change. Fix: name the members, or date the count.

**BW-015. The suite never calls the glyph guard.** `localization-§7` (SHOULD for the call).
Run by hand, the guard found no unsafe display text: its four hits are lookup data in two files. Fix: add the one-case suite, with those lines marked as data.

**BW-016. Three plans have no matching design file.** `documentation-§3` (SHOULD).
`2026-12-26-feedback-2`, `-feedback-3` and `-party-summary` have no `-design.md`. They are history and are not renamed. Fix: the next plan follows the shape.

**BW-017. One stub string skips the locale table.** `slash-commands-§7` (MUST, the line is a locale key).
Without the library, `PerfHeldLine` returns the English text directly. The key already exists. Fix: return `L[...]`.
