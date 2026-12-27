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
get a viewport 400 px tall, since the mock lays nothing out. Measured 2026-12-27 headless, Retail / WoW Forever;
each ceiling is the larger figure plus about 2%, in the file.

| Check | Kind (budget) | Largest ms | Bytes | API calls | What it is |
|---|---|---|---|---|---|
| `popupOpen` | open (50) | 17 to 23 | 2,232,114 / 2,153,812 | 1,099 / 1,074 | the popup card's first open, on the fullest person |
| `interactionsOpen` | open (50) | 5 to 8 | 939,774 / 935,203 | 1,167 | Interactions' first open, 100 lines |
| `whereaboutsOpen` | open (50) | 6 to 9 | 1,403,138 / 1,398,247 | 1,244 | Whereabouts' first open, 500 sightings |
| `talentsOpen` | open (50) | 5 to 15 | 2,983,398 / 1,722,353 | 1,639 / 951 | the talents' first open, every tree drawn |
| `statisticsOpen` | open (50) | 2 to 4 | 576,405 / 733,600 | 369 / 457 | the statistics' first open |
| `popupPerson` | transition (16) | 4 to 5 | 636,547 / 596,351 | 246 / 249 | another person in the open popup card |
| `partySummaryOpen` | open (50) | 7 to 11 | 1,784,876 / 1,741,011 | 705 | the party summary's first open after a raid of forty |
| `searchBuilderOpen` | open (50) | 3 to 6 | 735,407 / 710,009 | 319 | the search builder's first open |
| `cardFirst` | frame (16) | 8 to 12 | 2,109,124 / 2,056,131 | 1,122 / 1,097 | the first card in the main window, which builds it |
| `cardPerson` | transition (16) | 3 to 5 | 685,935 / 645,702 | 288 / 291 | another person's card, from the fullest to a sparse one and back |
| `simStart` | transition (16) | 3 to 4 | 918,455 / 866,337 | 217 / 225 | a simulation's start, the dearest of the four scenarios |
| `settingsCaptureOpen` | open (50) | 1 to 2 | 188,707 | 7 | the Capture page's first draw, 10 widgets |
| `settingsZonesTab` | transition (16) | 2 | 1,156,336 / 1,197,296 | 1 | the click onto Never record with forty zones, 126 widgets |
| `settingsZonesRedraw` | transition (16) | 2 | 1,226,512 / 1,283,216 | 1 | the same list drawn again, as adding or removing a zone does |
| `settingsDataOpen` | open (50) | 1 | 238,373 | 5 | the Data page's first draw with its history tools, 19 widgets |
| `settingsDataRedraw` | transition (16) | 1 | 177,867 | 2 | the same body drawn again (the page has one tab) |

Not timed here, because the library draws them: the export window, the debug console, the perf and sim panels and the
skin picker. The party summary's small notice is one button and two lines on the library's toast.

## The 150k scenarios (BW-PERF)

`tests/perf_bigdata.lua` builds its databases through `NS.Store.Attach` (never the player's
`BetterWhoDB`), deterministically, with the store's own packed strings: **full** (30,000 people, five
sightings each, all inside Keep sightings for: the steady state at the global cap), **aged** (the
first login after a long break, Review Focus 5: 24,000 people with sightings over the last 60 days and
6,000 last seen 370 to 500 days ago, 150,000 in all) and **over** (160,000 inside the window). Every
check settles the heap first (`P.Settle`: headless, the first large allocation after a collect that
freed millions of objects pays glibc's free-list consolidation, 65 ms once, which the client's
allocator does not).

Measured 2026-12-25 on both client profiles (headless, Lua 5.1; the largest step or iteration):

| Check | Kind (budget) | Retail / WoW Forever | What it is |
|---|---|---|---|
| `nameplate_burst_capital_new` | frame (16) | 10.2-11.5 / 13.4-13.9 ms | 300 new players' nameplates in one frame in a capital |
| `nameplate_burst_capital_deduped` | frame (16) | 10.0-11.2 / 8.5-14.5 ms | the same 300 again, every one inside the cooldown |
| `nameplate_burst_nearby` | frame (16) | 2.0-2.2 ms (2026-12-26) | the inspect's row for 300 nameplates: each noted for a nearby inspect, the oldest note pushed out |
| `nameplate_event` | step (5) | 0.2 ms | one nameplate (the event budget) |
| `walker_snapshot`, `peoplewalker_snapshot`, `statswalker_snapshot` | step (5) | under 0.03 ms | making a walk: the roster, no copy (below) |
| `history_render_150k_open` | open (50) | 12.6 ms (2026-12-26) | the History tab's first paint, the read's first step in it (walked to its count bound, below) |
| `history_render_150k` | step (5) | 6.6 ms, 353 steps (2026-12-26) | the read a step a frame, one row a player: gather, order, items, size |
| `history_render_150k_repaint` | repaint (16) | 1.4-1.7 ms | a paint once it landed |
| `insights_compute_150k_open` | open (50) | 16.6-18.5 ms | the Insights tab's first paint (walked to its count bound, below) |
| `insights_compute_150k` | step (5) | 7.1 / 8.5 ms (2026-12-26) | the tally a step a frame, then the size |
| `insights_layout_150k` | frame (16) | 14.6-22.2 ms | the tiles, bars and heatmap laid out (the mock frames' cost; 6.7 ms at 50 people, 8 ms at 30,000) |
| `guilds_read_150k_open` | open (50) | 7.6-8.8 ms | the Guilds tab's first paint (walked to its count bound, below) |
| `guilds_read_150k` | step (5) | 4.5-6.1 ms, 82-87 steps | the tally of the people, then the guild list, a step a frame |
| `guilds_noguild_150k` | step (5) | 8.4-8.7 ms, 31-37 steps | No guild clicked: the recruiting view (8,969 unguilded) and No guild's detail, one read a frame (BetterWho#2); the worst step is the click's own paint and its first step |
| `prune_150k_chunked` | step (5) | 4.5-5.7 ms, 33-43 slices | the aged database pruned at `Capture.PRUNE_MS` (4) a slice, the first slice included: 60,089 sightings and 24,066 people left |
| `prune_160k_global_cap` | step (5) | 5.1-7.5 ms, 97-102 slices | the over database trimmed to the people cap (32,000 people to 29,888), then, in a fresh pass, to the global cap, whole hours, oldest first |
| `load_150k` | frame (50, the load budget) | 30.5-38.1 ms | a fresh instance's `OnInitialize` and `OnEnable` over the full database, the roster's build and the first record included |

The three opens are checked with the walk's clock held still, so the first step walks to its count
bound (`Store.CHUNK_PEOPLE` people, `Store.STATS_ENTRIES` entries) on every run (BW-VFY-M6). A
time-budgeted step spends bytes and calls in proportion to how far the machine gets inside the budget,
so the Insights open read 1.25 to 1.91 MB across runs and went over a ceiling pinned from a slower run;
held still, its figures are the step's worst case and the same on any machine. In the client the step
still stops at its time budget first, so it spends no more than this.

**Encounters (BetterWho#5, 2026-12-26)** moved two ceilings. A new player near you starts one, a table of four and its
places in three maps (`modules/StoreEncounter.lua`): `nameplate_burst_capital_new` went from 1,445,000 bytes to 1,504,000
(measured 1,474,577 for 300 new players, no call more). A player already met makes nothing new. `load_150k` went from
6,289,200 to 6,433,000 (measured 6,307,389). A repeat hover asks for none of it.

**The party summary, the stars and the unit tooltip (2026-12-26)** moved two ceilings. History's open went from
2,602,000 bytes and 208 calls to 2,633,000 and 220 (measured 2,551,541 and 214 on Retail) for the Rating menu and
column. `reportDiagnostics` went from 69,600 bytes to 72,900 (measured 70,457) for the report's two new lines. Both
prune rows kept their ceilings: the prune asks of every person whether the player's own words keep them
(`keeps`, `modules/Store.lua`), and that makes no table for someone with no tags. All 26 checks are under on both
clients.

**Contacts with you (feedback 3, 2026-12-26)** moved one ceiling, test mode's own: `testModeToggle` went from
2,193,100 bytes to 2,289,400 (measured 2,244,505 on Retail, no call more), for the sample people's whispers, invites,
trades and duels and the one more person known by a whisper alone.

**The prune's step ceiling (2026-12-27).** A slice ends on the clock, so `prune_160k_global_cap` takes more of them on a
busy machine: 96 to 117 on a quiet one, up to 214 beside thirteen copies of the scenario, with the same bytes. Its step ceiling is 350, three
times the slowest quiet run, and only catches a pass that never gets on.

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
they fit, never one the player rated, noted or tagged. When both caps are over in one pass, that pass drops people
and a fresh pass trims the sightings, so the sightings of the people dropped are not counted twice. The
over database (32,000 people) exercises it: 29,888 people are left.

## What BW-PERF changed to get there

- **The roster** (`modules/Store.lua`): a runtime-only, append-only key list per root, kept by every
  write that makes a person or a sighting list and built on the loading screen (`NS.Store.Warm` from
  `OnInitialize`). A walk or a prune pass takes its first n keys as the snapshot without a copy: the
  copy was a 30,000-key pass in one frame (3 ms warm, past 20 ms after a collect). The prune compacts
  it as its last phase, a resumable walk over the array, when a quarter of it is gone.
- **The prune** reads a sighting's time digit by digit (no substring per read: 4.2 MB of garbage a
  pass before, 42 KB after), and its slice clock starts before the pass's setup.
- **`Store.Walker.Process`**: the walk and the caller's work on its chunk share the step's budget (the
  walk gets the share it took last step), so History's gather and Insights' tally stopped running
  10 to 70 ms steps. Insights' walk reuses its rows (`Store.Walker(filter, true)`, the tally keeps
  counters only): 137 MB a tally before, 25 MB after.
- **Insights** counts its class, level and guild sections and the most seen player as the tally goes;
  the layout walked every player in one frame (29 ms for the level section alone). The sections feedback 2 added
  (groups, race, talents, new players, seen by) are counted the same way. The size starts a
  frame after the tally's last step, the layout paints a frame after the landing, and the export, before
  the first tally lands, tallies a step at a time (`prepare`) instead of `Insights.Compute`.
- **History's one row a player** (feedback 2) keeps a row for each person instead of each sighting: 34.9 MB a read
  at 150k where it was 163.5 MB.
- **The Guilds list** is read a step at a time (`NS.Guilds.NewList`) after the tally lands; reading
  every member of every guild in that frame was 30 to 58 ms.
- **The recruiting view and a guild's detail** (BetterWho#2) are read the same way (`NS.Guilds.NewRecruits`,
  `NS.Guilds.NewDetail`: the members walked, sorted with the History tab's stepped merge sort, and the
  detail's sightings sampled, each a step at a time). In one call they were 40 to 67 ms and 56 to 109 ms at
  30,000 people. The tab's reads share one step a frame (the list, then the recruiting view, then the
  detail), so No guild's click, which opens two of them, never doubles a frame's work.
  A store change while one is in flight (a capital's nameplates) is held, not put in their cache key, and
  read at the next timed re-read once they land, so a busy store never restarts them before they land.
- **The stale re-read** on the History and Insights tabs waits `RELOAD_SCALE` (3) times as long as the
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
