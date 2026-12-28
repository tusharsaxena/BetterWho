# Better Who: debug coverage, plan, 2026-12-28

Status: closed

## The rulings

**2026-12-28. These rulings are Claude's, not the owner's own.** The owner asked for this run and told the lead to take the
calls. The lead's instruction was to take every missing and unsafe row that is recommended, and the noise rows whose removal
loses no information, and to leave the rest. The owner can overrule any row.

- **Built:** DC-1 to DC-24.
- **Left as it is:** DC-25. Without its line, how long a read of a large history took is in no log.
- **Not traced on purpose:** the five flows under *Better left untraced* in [03_FIX_LIST.md](03_FIX_LIST.md), listed in
  `docs/debug.md`.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:unsafe:modules/WhoRunner.lua:onTimeout` | build | `debugtrace_who_*` | DIAG-4 | 82374b1 |
| DC-2 | `DEBUG:unsafe:modules/Inspect.lua:store` | build | `debugtrace_inspect`, `debugtrace_costs` | DIAG-9 | b4da54d |
| DC-3 | `DEBUG:unsafe:core/BetterWho.lua:OnSharedFeatureEvent` | build | `debugtrace_costs`, `debugtrace_secret` | none: nothing to see in the game | 7ec95b1, 61356ce, 7dd65b9 |
| DC-4 | `DEBUG:missing:modules/WhoRunner.lua:Start` | build | `debugtrace_who_*` | DIAG-4 | 82374b1 |
| DC-5 | `DEBUG:missing:modules/Capture.lua:FromUnit` | build | `debugtrace_seen_*` | DIAG-5 | c3266a8 |
| DC-6 | `DEBUG:missing:modules/Store.lua:Prune` | build | `debugtrace_prune` | DIAG-6 | 89e96bd |
| DC-7 | `DEBUG:missing:modules/Store.lua:Forget` | build | `debugtrace_deleted` | DIAG-6 | 89e96bd |
| DC-8 | `DEBUG:missing:modules/Window.lua:Show` | build | `debugtrace_views` | DIAG-7 | b31e975 |
| DC-9 | `DEBUG:missing:modules/HistoryTab.lua:landRead` | build | `debugtrace_reads` | DIAG-8 | 57ef7fe |
| DC-10 | `DEBUG:missing:settings/Schema.lua:format:capture.zones` | build | `debugtrace_settings` | none: the test shows the whole line | 7ec95b1 |
| DC-11 | `DEBUG:missing:modules/StoreNotes.lua:SetRating` | build | `debugtrace_words` | DIAG-12 | 7ec95b1, 61356ce |
| DC-12 | `DEBUG:missing:modules/Saved.lua:Run` | build | `debugtrace_saved` | DIAG-12 | 7ec95b1, 61356ce |
| DC-13 | `DEBUG:missing:modules/Inspect.lua:Request` | build | `debugtrace_inspect`, `debugtrace_inspect_refused` | DIAG-9 | b4da54d, 95d7c0e, a47f29c |
| DC-14 | `DEBUG:missing:modules/InspectStats.lua:pump` | build | `debugtrace_statistics` | DIAG-9 | b4da54d |
| DC-15 | `DEBUG:missing:modules/PartyRun.lua:ask` | build | `debugtrace_party`, `debugtrace_party_waits` | DIAG-10 | 3615c60 |
| DC-16 | `DEBUG:missing:modules/Groups.lua:Sync` | build | `debugtrace_party` | DIAG-10 | 3615c60 |
| DC-17 | `DEBUG:missing:modules/Contacts.lua:keep` | build | `debugtrace_contacts` | DIAG-10 | 3615c60, 61356ce |
| DC-18 | `DEBUG:missing:modules/WhoHook.lua:OnSlashWho` | build | `debugtrace_slash_who`, `debugtrace_who_list` | DIAG-11 | d80e713 |
| DC-19 | `DEBUG:missing:modules/Reads.lua:setFight` | build | `debugtrace_fight` | DIAG-8 | 57ef7fe |
| DC-20 | `DEBUG:missing:modules/Hooks.lua:LookUpTarget` | build | `debugtrace_ways_in` | DIAG-11 | d80e713 |
| DC-21 | `DEBUG:missing:diagnostics:who` | build | `debugtrace_report` | DIAG-12 | 7ec95b1, a47f29c |
| DC-22 | `DEBUG:missing:core/LifecycleSetup.lua:StoodDownRefusal` | build | `debugtrace_down` | DIAG-7 | b31e975 |
| DC-23 | `DEBUG:missing:modules/UnitTip.lua:OnUnit` | build | `debugtrace_tooltip` | DIAG-12 | 7ec95b1 |
| DC-24 | `DEBUG:noise:modules/Inspect.lua:store` | build | `debugtrace_inspect` | DIAG-9 | b4da54d |
| DC-25 | `DEBUG:noise:modules/Reads.lua:New` | left as it is | none | none | none |

## The session measured again

The same script and the same session as in [02_COVERAGE.md](02_COVERAGE.md), under `KA0S_KIT_CLIENT=forever`.

| | Before | After |
|---|---|---|
| Lines in a normal session | 36 | 152 |
| Lines in a steady state of 100 passes | 0 | 0 |
| Lines in the diagnostics report, running | 48 | 51 |
| Lines in the diagnostics report, stood down | 38 | 38 |
| Lines written with logging off | 0 | 0 |

**What raised the session.** It plays 47 flows once each, most of them a refusal or a way out, so nearly every one gained its
line or two. The largest: the `/who` searches (31 lines against 5: started, sent, each reply with its split, the end), a
group with its run and its summary (28 against 4), and a saved search made, run and deleted (9 against 0).

**What a first count showed.** The first measure after the last row gave 172 lines and 100 in the steady state: a talk wrote one
line a whisper, and test mode wrote 18 lines for the notes and stars its sample world is made of. Commit 61356ce put both
right.

**With logging off** the script still counts five calls beside a debug call. All five are the path's own conditions, which
decide what happens whether anyone logs or not.

**What the log can now explain.** Why a search found nobody, did not start or stopped; why a player who was met is not in the
history; why an inspect or its statistics did not come; why no party summary opened; what a filter left over; what the
prune took away; and why the window, a card or a tooltip block did not come.

**Not measured:** the player menus, a history of more than 400 people and one's own guild list. DIAG-4 to DIAG-12 in
`docs/smoke-tests.md` ask for what only the game can show.

**Two side effects.** `reportDiagnostics` in `tests/perf.lua` went over its ceiling with the three new lines of the report, so
its ceiling moved (`docs/performance.md`); the commits from 7ec95b1 to the one before that change were over it. A search of
one's own guild with no guild list said "after 5 s" even when the client could not be asked at all; DC-4's line now says which.
