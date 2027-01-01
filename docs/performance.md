# Performance — Ka0s Better Who

The harness is LibKa0s-Perf-1.0 (`core/PerfSetup.lua`), with captures in `BetterWhoPerfDB`.

## Buckets

| Bucket | Bracketed in | `within` | Measures |
|---|---|---|---|
| `windowRender` | `modules/Window.lua` `W.Render` | — | one repaint of the window |
| `unitTip` | `modules/UnitTip.lua`'s block, by LibKa0s-TooltipBlock-1.0's `Guard` | — | one fill of a unit tooltip, whether a block was added or not |

Both brackets have the gated shape (performance-§2; the second is the library's), and `tests/test_perf.lua` and
`tests/test_unittip.lua` hold each bucket to being reached and to noting nothing while capture is off:

```lua
local t0 = Perf.on and debugprofilestop()
-- ... work ...
if t0 then Perf.Note("windowRender", debugprofilestop() - t0) end
```

## Offline scenarios and frame budgets

`tests/perf.lua` (outside the gate, performance-§9) runs the frame-budget checks through
`tests/_kit/perf_budget.lua` first (performance-§13): the window's first open, a repaint, the fold,
test mode's start and end, the diagnostics report, and `unitTipHover`, a repeat fill of a player's
tooltip (640 bytes and 13 calls on both clients, 2026-12-26, held to 700 and 15: the client asks for one several times a second, so no line
is made again). Each prints one `budget:` line, held to the
owner's budgets (50 ms first open, 16 ms a repaint or transition or frame, 5 ms a step) times the
kit's machine factor (2), and to the deterministic ceilings in the file. Then the 150k scenarios
(`tests/perf_bigdata.lua`, below), then the other windows (`tests/perf_windows.lua`, below), then the orientation table: `windowRenderOff` (the zero-overhead
evidence), `windowRenderOn` and `settingsRead`. Run it on both client profiles; it exits 1 on any
breach.

## The other windows, a person's card, a simulation and the settings bodies

`tests/perf_windows.lua` runs on an addon instance of its own, over test mode's sample world attached as the
history, with one sample person filled to the most a history holds (500 sightings, 50 groups, 50 contacts). The lists
get a viewport 400 px tall, since the mock lays nothing out. Measured 2026-12-27 headless, Retail / WoW Forever (Retail is no longer run, clients-§9);
each ceiling is the larger figure plus about 2%, in the file.

| Check | Kind (budget) | Largest ms | Bytes | API calls | What it is |
|---|---|---|---|---|---|
| `popupOpen` | open (50) | 17 to 23 | - / 2,607,893 | - / 1,419 | the full card's first open, on the fullest person |
| `interactionsOpen` | open (50) | 5 to 8 | 990,684 / 988,694 | 1,172 | Interactions' first open, 100 lines |
| `whereaboutsOpen` | open (50) | 6 to 9 | 1,469,617 / 1,467,451 | 1,250 | Whereabouts' first open, 500 sightings |
| `gearOpen` | open (50) | 3 to 8 | - / 1,805,465 | - / 1,092 | the gear window's first open: the header, every slot with its enchant and rank, and the picture with its buttons |
| `talentsOpen` | open (50) | 5 to 15 | 3,017,811 / 1,805,374 | 1,643 / 955 | the talents' first open, every tree drawn |
| `statisticsOpen` | open (50) | 2 to 5 | 614,453 / 1,178,147 | 341 / 921 | the statistics' first open; WoW Forever's has five sections more (reputation, gear, collection, duels, battlegrounds) and its bars |
| `popupPerson` | transition (16) | 4 to 5 | 689,941 / 665,234 | 412 / 494 | another person in the open full card |
| `partySummaryOpen` | open (50) | 7 to 11 | - / 2,542,792 | - / 914 | the party summary's first open after a raid of forty, two save boxes a row |
| `searchBuilderOpen` | open (50) | 3 to 6 | 735,407 / 710,009 | 319 | the search builder's first open |
| `cardFirst` | frame (16) | 8 to 12 | - / 2,637,056 | - / 1,490 | the first card in the main window, which builds it |
| `cardPerson` | transition (16) | 3 to 5 | 791,359 / 766,260 | 488 / 573 | another person's card, from the fullest to a sparse one and back |
| `simStart` | transition (16) | 3 to 4 | - / 951,201 | - / 306 | a simulation's start, the dearest of the six scenarios |
| `settingsCaptureOpen` | open (50) | 1 to 2 | 188,707 | 7 | the Capture page's first draw, 10 widgets |
| `settingsZonesTab` | transition (16) | 2 | 1,156,336 / 1,197,296 | 1 | the click onto Never record with forty zones, 126 widgets |
| `settingsZonesRedraw` | transition (16) | 2 | 1,226,512 / 1,283,216 | 1 | the same list drawn again, as adding or removing a zone does |
| `settingsDataOpen` | open (50) | 1 | 488,300 | 72 | the Data page's first draw with its history tools and Never delete, 46 widgets, and the first slice of the count of who is kept, whose clock the api calls are |
| `settingsDataRedraw` | transition (16) | 1 | 426,609 | 2 | the same body drawn again, 44 widgets (the page has one tab) |

Not timed here, because the library draws them: the export window, the debug console, the perf and sim panels and the
skin picker. The party summary's small notice is one button and two lines on the library's toast.

## The 150k scenarios (BW-PERF)

`tests/perf_bigdata.lua` builds its databases through `NS.Store.Attach` (never the player's
`BetterWhoDB`), deterministically, with the store's own packed strings: **full** (30,000 people, five
sightings each, all inside Keep sightings for: the steady state at the global cap), **aged** (the
first login after a long break, Review Focus 5: 24,000 people with sightings over the last 180 days and
6,000 last seen 370 to 500 days ago, 150,000 in all) and **over** (160,000 inside the window). Every
check settles the heap first (`P.Settle`: headless, the first large allocation after a collect that
freed millions of objects pays glibc's free-list consolidation, 65 ms once, which the client's
allocator does not).

Measured 2026-12-25 on both client profiles (headless, Lua 5.1; the largest step or iteration):

| Check | Kind (budget) | Retail / WoW Forever | What it is |
|---|---|---|---|
| `nameplate_burst_capital_new` | frame (16) | 10.2-11.5 / 13.4-13.9 ms | 300 new players' nameplates in one frame in a capital |
| `nameplate_burst_capital_deduped` | frame (16) | 10.0-11.2 / 8.5-14.5 ms | the same 300 again in the same second, every one inside the cooldown |
| `nameplate_burst_capital_later` | frame (16) | WoW Forever 9.9-10.8 ms (2026-12-29) | the same 300 a second later: none stored, each last seen moved and told |
| `nameplate_burst_nearby` | frame (16) | 2.0-2.2 ms (2026-12-26) | the inspect's row for 300 nameplates: each noted for a nearby inspect, the oldest note pushed out |
| `nameplate_event` | step (5) | 0.2 ms | one nameplate (the event budget) |
| `walker_snapshot`, `peoplewalker_snapshot`, `statswalker_snapshot` | step (5) | under 0.03 ms | making a walk: the roster, no copy (below) |
| `history_render_150k_open` | open (50) | 2.8-3.7 / 3.1-4.5 ms (2026-12-27) | The Search tab's first paint; the read starts in the next frame |
| `history_render_150k` | step (5) | 5.0-5.5 / 5.2-5.7 ms, 334-366 steps (2026-12-27) | the read a step a frame, one row a player: gather, order, items, size |
| `history_render_150k_repaint` | repaint (16) | 1.4-1.7 ms | a paint once it landed |
| `insights_compute_150k_open` | open (50) | 3.3-3.5 / 3.3-3.7 ms (2026-12-27) | the Insights tab's first paint; the tally starts in the next frame |
| `insights_compute_150k` | step (5) | 6.6-7.4 / 6.1-6.4 ms, 349-392 steps (2026-12-27) | the tally a step a frame, then the size |
| `insights_layout_150k` | frame (16) | 14.6-22.2 ms | the tiles, bars and heatmap laid out (the mock frames' cost; 6.7 ms at 50 people, 8 ms at 30,000) |
| `guilds_read_150k_open` | open (50) | 5.6-6.1 / 5.3-6.7 ms (2026-12-27) | the Guilds tab's first paint; the tally starts in the next frame |
| `guilds_read_150k` | step (5) | 4.3-4.8 / 4.1-7.1 ms, 86-90 steps (2026-12-27) | the tally of the people, then the guild list, a step a frame |
| `guilds_read_150k_repaint` | repaint (16) | - | a paint once it landed |
| `guilds_noguild_150k` | step (5) | 4.4 / 4.4-4.5 ms, 34-35 steps (2026-12-27) | No guild clicked: the recruiting view (8,969 unguilded) and No guild's detail, one read a frame (BetterWho#2) |
| `prune_150k_chunked` | step (5) | 4.5-5.7 ms, 33-43 slices | the aged database pruned at `Capture.PRUNE_MS` (4) a slice, the first slice included: 59,965 sightings and 24,066 people left; up to 9.7 ms in the slice where the hour table grows, since sightings are kept for 90 days (2026-12-30) |
| `prune_160k_global_cap` | step (5) | 5.1-7.5 ms, 97-102 slices; about 160 since the budget of constants (2026-12-30) | the over database trimmed to the people cap (32,000 people to about 29,850), then, in a fresh pass, the sightings to what the budget of constants leaves (160,000 to about 78,600), whole hours, oldest first |
| `load_150k` | frame (50, the load budget) | 30.5-38.1 ms | a fresh instance's `OnInitialize` and `OnEnable` over the full database, the roster's build and the first record included |

**The reads through the library's stepper (2026-12-27)** moved the three tabs' ceilings (`modules/Reads.lua`,
LibKa0s-Stepper-1.0). An open no longer takes the read's first step, so the opens fell, and No guild's worst step, which was
the click's paint and its first step in one frame, went from 8.5 to 4.4 ms. That first step now counts in the read, and a
frame of a read makes three client calls (`InCombatLockdown`, `GetTime`, `C_Timer.NewTimer`) where it made one:

| Check | Bytes before, now (Retail) | Calls before, now | Ceilings before, now |
|---|---|---|---|
| `history_render_150k_open` | 2,551,541, 695,650 | 214, 219 (the loading state's frame) | 2,633,000 and 220, 709,600 and 224 |
| `history_render_150k` | 36,857,661, 38,183,243 | 380, 1,005 | 43,700,000 (kept) and 480, 1,745 |
| `insights_compute_150k_open` | 3,729,556, 640,902 | 1,695, 248 | 3,808,200 and 1,727, 654,900 and 253 |
| `insights_compute_150k` | 25,922,506, 28,323,354 | 1,723, 3,890 | 26,000,000 and 3,400, 28,967,000 and 4,710 |
| `guilds_read_150k_open` | 1,106,092, 985,037 | 342, 350 (the loading state's frame) | 1,121,000 and 349, 1,004,800 and 357 |
| `guilds_read_150k` | 4,450,457, 4,673,481 | 85, 259 | 4,600,000 and 120, 4,767,000 and 400 |
| `guilds_noguild_150k` | 24,310,283, 24,341,000 | 78, 155 | 30,200,000 (kept) and 100, 284 |

A read's calls are pinned at three for each step its steps ceiling allows, plus its own. No steps ceiling moved. In a fight
none of these reads runs at all.

**Encounters (BetterWho#5, 2026-12-26)** moved two ceilings. A new player near you starts one, a table of four and its
places in three maps (`modules/StoreEncounter.lua`): `nameplate_burst_capital_new` went from 1,445,000 bytes to 1,504,000
(measured 1,474,577 for 300 new players, no call more). A player already met makes nothing new. `load_150k` went from
6,289,200 to 6,433,000 (measured 6,307,389). A repeat hover asks for none of it.

**The party summary, the stars and the unit tooltip (2026-12-26)** moved two ceilings. The Search tab's open went from
2,602,000 bytes and 208 calls to 2,633,000 and 220 (measured 2,551,541 and 214 on Retail) for the Rating menu and
column. `reportDiagnostics` went from 69,600 bytes to 72,900 (measured 70,457) for the report's two new lines. Both
prune rows kept their ceilings: the prune asks of every person whether the player's own words keep them
(`keeps`, `modules/Store.lua`), and that makes no table for someone with no tags. All 26 checks are under on both
clients.

**Contacts with you (feedback 3, 2026-12-26)** moved one ceiling, test mode's own: `testModeToggle` went from
2,193,100 bytes to 2,289,400 (measured 2,244,505 on Retail, no call more), for the sample people's whispers, invites,
trades and duels and the one more person known by a whisper alone.

**The report's three new lines (debug coverage, 2026-12-28)** moved one ceiling. `reportDiagnostics` went from 72,900 bytes
and 6 calls to 77,400 and 8 (measured 75,815 and 7) for the `/who` search, the typed `/who` and the reads. It runs only when
the report is asked for.

**Two lines more in the report (debug coverage, 2026-12-31)** moved it again, from 81,700 bytes to 83,000 (measured 82,163, no
call more): where the reads of your own character stand, and how big the history is. The figures of the second are what the last
prune counted anyway, so neither prune ceiling moved.

**The prune's step ceiling (2026-12-27).** A slice ends on the clock, so `prune_160k_global_cap` takes more of them on a
busy machine: 96 to 117 on a quiet one, up to 214 beside thirteen copies of the scenario, with the same bytes. Its step ceiling is 350, three
times the slowest quiet run, and only catches a pass that never gets on.

**Sightings kept for 90 days (2026-12-30)** moved the prune's two byte ceilings. The three databases now spread over the
90-day window (full and over) and twice it (aged), and the prune counts sightings by the hour, so its hour table holds 2,160 hours
where it held 720 and grows twice more: `prune_150k_chunked` went from 45,304 bytes to 175,864 and `prune_160k_global_cap` from 88,376
to 341,432. Its longest slice rose too, from 4.4-6.9 ms to 6.8-9.7 ms on the same busy machine, inside the budget times the factor (10 ms) unless the machine is loaded (10.1 ms once beside other suites).
The Insights read moved as well: it asks `date` once per quarter hour the history holds, 8,544 of them over 89 days and 2,784 over 29,
so `insights_compute_150k` makes 5,760 more calls (9,809 measured, ceiling 10,580) and 33,490,588 bytes (ceiling 34,200,000), spread over
the same steps of at most 5 ms. The global cap (150,000 sightings) did not move, so a longer window never reads more sightings than before.

**The budget of constants (2026-12-30)** moved one of them again: the over database's second pass now has 70,000 sightings to
trim, so it sorts its 2,136 hours, which it did not need to while the people cap alone brought it under 150,000 (341,432 bytes to
407,032, ceiling 415,200, and about 160 slices where it took 120). `prune_150k_chunked` kept its ceiling (175,864 to 176,504).
No slice got longer. The longest was always the pass's first, over people whose memory nothing has touched yet, so a slice now
looks at the clock after every 8 people instead of 32: side by side the longest went from 5.1-6.7 to 4.9-5.6 ms
(`prune_150k_chunked`) and from 6.5-7.4 to 4.6-5.4 ms (`prune_160k_global_cap`). The cutoffs have a slice of their own.

**The tooltip's lines in the player's order (2026-12-27).** `unitTipHover` kept its ceilings (700 bytes, 15 calls; it measures 640 and 13). The new
`unitTipHoverFull` draws every line there is, 20 of them, for the same 640 bytes and 69 calls: the library reads each
line's colors at every fill. What the lines say is read once and kept; the counts over everybody, for the item level's
color and the guild's members met, are made in slices outside a hover (`modules/PersonFacts.lua` through `modules/Reads.lua`).

Recorded, not gated: `NS.Insights.Compute` in one call (about 1 s at 150k; the suites' path, never a
frame's, and no longer the export's).

The wall clock is headless Lua on a developer machine, judged against the budget times the factor; on
a machine under load the steps' largest figures rise (the same scenarios read 10 to 18 ms under a load
average of 20). Compare within a run.

Test mode's first start in a session makes the sample people's talent layouts, ranks and statistics and costs about
2.2 MB; later starts take those as they are (`modules/TestData.lua`), write the people, their sightings, groups and contacts
again, and cost about 1.3 MB. `testModeToggle` holds the first, the dearest. `load_150k` includes it: a fresh
install's login shows the skin picker over the sample world.

## The global cap

`Store.GLOBAL_CAP` stays at **150,000 sightings** (builder's call, from the scenarios above): at that
size the database loads, prunes and renders inside the budgets on both clients. The cap bounds the
sightings only. The person summaries have their own: `Store.PEOPLE_CAP`, **30,000 people** (BetterWho#3,
builder's call: the count every scenario above measures). Keep people for (365 days) bounds them by time;
in a people-heavy year the prune also drops the people last met longest ago, whole days at a time, until
they fit, never one who is kept (`modules/StoreKeep.lua`). When both caps are over in one pass, that pass drops people
and a fresh pass trims the sightings, so the sightings of the people dropped are not counted twice. The
over database (32,000 people) exercises it: about 29,850 people are left.

**The file is the tighter limit (2026-12-30).** Both caps at once make a file of about 270,000 constants, and Lua 5.1 does not
load more than 262,143 in one chunk. `Store.CONSTANT_BUDGET`, 200,000 by the prune's estimate ([schema.md](schema.md), *The
budget of constants*), lowers the caps when the history needs it:

| The Search tab after a prune | Sightings kept |
|---|---|
| 10,000 people, none inspected | 150,000 (the global cap) |
| 10,000 people, inspected as often as the owner's (28 in 100) | about 96,000 |
| 20,000 people, 3,000 of them inspected (`tests/test_storebudget.lua`) | 53,274 of 120,000 (263,654 constants before, 196,928 after) |
| 30,000 people, none inspected (the over database) | about 78,600 of 160,000 |

The other 62,000 are for the rest of the file (settings, talent layouts and searches, about 2,000; a perf capture) and for
what one session adds, since the prune runs after a login and after every 250 nearby inspects. A new player with a
sighting is 5 constants, so it takes about 12,000 new players in one session without a `/reload` to use them up; the
owner's busiest day so far had 591 new players and 794 sightings. The full database of the scenarios above (30,000 people and 150,000
sightings) is therefore more than a history can hold after a prune: it stays as the size to measure the reads at.

## What BW-PERF changed to get there

- **The roster** (`modules/Store.lua`): a runtime-only, append-only key list per root, kept by every
  write that makes a person or a sighting list and built on the loading screen (`NS.Store.Warm` from
  `OnInitialize`). A walk or a prune pass takes its first n keys as the snapshot without a copy: the
  copy was a 30,000-key pass in one frame (3 ms warm, past 20 ms after a collect). The prune compacts
  it as its last phase, a resumable walk over the array, when a quarter of it is gone.
- **The prune** reads a sighting's time digit by digit (no substring per read: 4.2 MB of garbage a
  pass before, 42 KB after), and its slice clock starts before the pass's setup.
- **`Store.Walker.Process`**: the walk and the caller's work on its chunk share the step's budget (the
  walk gets the share it took last step), so the Search tab's gather and Insights' tally stopped running
  10 to 70 ms steps. Insights' walk reuses its rows (`Store.Walker(filter, true)`, the tally keeps
  counters only): 137 MB a tally before, 25 MB after.
- **Insights** counts its class, level and guild sections and the most seen player as the tally goes;
  the layout walked every player in one frame (29 ms for the level section alone). The sections feedback 2 added
  (groups, race, talents, new players, seen by) are counted the same way. The size starts a
  frame after the tally's last step, the layout paints a frame after the landing, and the export, before
  the first tally lands, tallies a step at a time (`prepare`) instead of `Insights.Compute`.
- **The Search tab's one row a player** (feedback 2) keeps a row for each person instead of each sighting: 34.9 MB a read
  at 150k where it was 163.5 MB.
- **The Guilds list** is read a step at a time (`NS.Guilds.NewList`) after the tally lands; reading
  every member of every guild in that frame was 30 to 58 ms.
- **The recruiting view and a guild's detail** (BetterWho#2) are read the same way (`NS.Guilds.NewRecruits`,
  `NS.Guilds.NewDetail`: the members walked, sorted with the Search tab's stepped merge sort, and the
  detail's sightings sampled, each a step at a time). In one call they were 40 to 67 ms and 56 to 109 ms at
  30,000 people. The tab's reads share one step a frame (the list, then the recruiting view, then the
  detail), so No guild's click, which opens two of them, never doubles a frame's work.
  A store change while one is in flight (a capital's nameplates) is held, not put in their cache key, and
  read at the next timed re-read once they land, so a busy store never restarts them before they land.
- **The stale re-read** on the Search and Insights tabs waits `RELOAD_SCALE` (3) times as long as the
  last read took when that is longer than `RELOAD_S` (builder's call): at 150k a read is seconds of
  4 ms frames, and in a busy city it re-ran every 2 seconds, so the tab read about all of the time; now
  at most a quarter of it.
- `Store.Unpack` makes its table at its final size, `HistoryView.Enrich` makes a filter label only for
  a value not yet noted, and every read of the store's root skips its table checks once made.

## Open follow-ups

- None.

## Large data

Better Who reads no ForeverDB data and declares `LibKa0s forever: no`. Its own large data is the
history store (spec §6.5): the 150k scenarios above. At its caps (30,000 people, 150,000 sightings) it is about
19 MB on disk and 55 MB in memory. The client loads it with the addon. The one build over it at login is the roster
(`NS.Store.Warm`, from `OnInitialize`, on the loading screen): 6.8 to 7.8 ms and 1.8 MB at the caps, measured headless on
2026-12-27. The diagnostics report has its line on the player's own machine: `history load: moment=loading screen; 7.5 ms
+1.8 MB (Store.Warm, 30000 people)`.

## Taking an in-game capture

`/bwho perf` shows the steps. See [perf-analysis/README.md](perf-analysis/README.md).
