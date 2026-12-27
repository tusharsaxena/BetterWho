# Technical design: Ka0s Better Who, 2026-12-27

How to close each gap. IDs are those of `02_DEVIATIONS.md`.

## The stand-down (BW-003, BW-004, BW-006)

**BW-003.** Keep the handle of each re-read timer and cancel it in the file's existing `NS.STAND_DOWN` step.
- `GuildsTab.timeReload`, and `onPersonUpdated` in `HistoryTab` and `InsightsTab`: use `NS.addon:ScheduleTimer`, which `CancelAllTimers` already takes. Reset `timerPending` and `pendingUntil` in the same step, or the first change after a re-enable is not timed.
- `SearchStart.onSize`: the same, and clear `host.relayDue`.
- The next-frame steps go away with BW-001. If BW-001 is declined, move them to the same timer. AceTimer floors at 0.01 s, which can skip a frame at high frame rates.

**BW-004.** Add `Compat.RemoveChatFilter(event, fn)` beside `AddChatFilter`, with the older `ChatFrame_RemoveMessageEventFilter` as its second choice. Keep one function reference, since removal is by reference and today's is an inline closure. Remove at the stand-down, clear `filterOn`, and let `Hook.Install` add it again. Where the client has no remove call, keep the gate in the body. Correct the header comment and `docs/taint.md`.

**BW-006.** Write these first, so they fail before the two fixes above:
- Step 4 opens each tab, sends `PERSON_UPDATED`, disables, and expects `M.__timers()` to be empty.
- Step 5 opens every window the addon owns.
- Step 6 calls each one-way hook body and expects no write, print or show; after the re-enable it checks the stand-up caught up.
- Step 7 checks each live verb's normal output.

## Stepped work (BW-001, BW-002, BW-005)

**BW-001.** Four drivers move to `LibKa0s-Stepper-1.0`: `HistoryTab.step`, `Guilds.Run`, `GuildsTab.pump`, and `Store.AllSightings` with the Insights size step. The jobs already take a budget and answer whether they are done, so only the drivers change. Three points to settle:
- The first step runs inside the paint today. The library never steps in the caller's frame, so the first paint shows the loading state for a frame more.
- The default pauses in combat. A tab opened in a fight would wait for its end, so the loading text should say so.
- Budget ceilings in `tests/perf_bigdata.lua` will move and need re-measuring.

If the owner prefers reads to continue in combat, that is a `## Documented deviations` row or the stepper's own combat option, decided before the work.

**BW-002.** Each tab's empty line becomes `Widgets.LoadingState`, hidden in the repaint that has the rows.

**BW-005.** In `pruneStep`, re-arm after a few seconds while `NS.Compat.InCombatLockdown()` is true. The pass is resumable, so a hold between slices is safe. Test: with combat on, `Store.Prune` is not called; with it off, the pass goes on.

## Measurement and coverage (BW-007, BW-008, BW-009, BW-011, BW-015)

- **BW-007.** One `open` check per window, one `transition` for a person's card and a simulation's start, and first-draw and tab-switch checks for Capture and Data. Each needs a count besides bytes.
- **BW-008.** Split `B.Open` into choosing the search, filling the fields and showing the window. Pull defaults out of the other three shipped functions. Rename or restructure what `lizard` misses in the two test files. Move the walkers from `modules/Store.lua` to their own file, with characterization tests already in `tests/test_store.lua` kept green.
- **BW-009.** Add each window to `Kit.skinSwitch.surfaces` with a build and a reset. Expect real misses to show up; fix those rather than excusing them.
- **BW-011.** Declare the history in `DEPENDENCIES.md`: its size at the cap, when it is built, and its combat rule. Time `NS.Store.Warm` and print one line in the diagnostics report.
- **BW-015.** One case calling `T.assertDisplayGlyphs`, with the four data hits marked `glyph: data`.

## Small corrections (BW-010, BW-013, BW-014, BW-016, BW-017)

- **BW-010.** Rename `WINDOW` to `WINDOW_PERSISTENT` and `POPUP` to `WINDOW` in one commit, since the old name takes a new meaning. Readers: `Window.lua`, `PartySummary.lua`, `Popup.lua`.
- **BW-013, BW-014.** One docs pass over the six places. Replace counts with names or a date.
- **BW-016.** Nothing to change now.
- **BW-017.** Return the existing locale key.

## Upstream (BW-012)

Add the Better Who row to `standards/ADDONS.md` in WowAddonStandards: clients `Retail · Forever`; launcher entries Enabled, Locked, Test mode, Sim mode, Show window; picker preview `test`; sim checkbox next to Test mode. The owner confirms the values.
