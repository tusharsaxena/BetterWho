# Architecture — Ka0s Better Who

The engineer brief and the hub of the doc set (documentation-§3). Topic detail lives in the pages the
Documentation map lists; this file keeps a summary and one link per topic.

## Overview

Ka0s Better Who is a better `/who` for Retail and WoW Forever: a search window over the game's `/who`,
a history of every player sighting (from `/who` and the open world, one per player per zone per hour,
pruned after 30 days by default), a character card and an insights view. This first release (BW-SCAF)
is the shell those features land in: the window, the settings, the slash commands, the launcher, test
mode, the simulator's host and the diagnostics report.

It is an Ace3 addon (AceAddon, AceDB, AceConsole, AceEvent, AceTimer) on LibKa0s v1.141.0, vendored
whole into `libs/LibKa0s/`, each major reached through a `core/*Setup.lua` descriptor with a
degradation stub (library-stack-§7). One codebase and one TOC serve both clients
(`## Interface: 120107, 16001`); every client difference goes through `core/Compat.lua` (clients-§3,
[compat-layer.md](compat-layer.md)).

Templates: the infrastructure files come from Ka0s Item Search, the dual-client Compat and the
simulator host from Ka0s Bank Ledger, each adapted rather than copied.

## Module Map

`core/` holds the setup files, the addon object, the AceDB setup and Compat; `modules/` the history
store (`modules/Store.lua`), the sighting sources (`modules/Capture.lua`), groups with you (`modules/Groups.lua`), the inspect cache (`modules/Inspect.lua`), the `/who` query, planner and runner (`modules/WhoQuery.lua`, `modules/WhoRunner.lua`), the `/who` hooks (`modules/WhoHook.lua`), the popup card's ways in (`modules/Hooks.lua`: shift-click, the player menus, Retail's applicants), the popup card itself (`modules/Popup.lua`), the window (`modules/Window.lua`, the shell; `modules/MainWindow.lua`, its tabs and two panes; `modules/SplitPane.lua`, the panes' widths; `modules/SearchTab.lua`, the Search tab; `modules/HistoryTab.lua`, the History tab, over `modules/HistoryView.lua`, its views, filters and gather; `modules/FilterBar.lua`, the filter bar both History and Insights draw; `modules/InsightsTab.lua`, the Insights tab, over `modules/Insights.lua`, its tally and figures, and `modules/Heatmap.lua`, its weekday by hour grid; `modules/GuildsTab.lua`, the Guilds tab and its recruiting view, over `modules/Guilds.lua`, its tally, list, detail and recruits; `modules/SavedTab.lua`, the Saved tab, over `modules/Saved.lua`, the saved searches, their runs, deltas, login reminder and pin), the simulator and the diagnostics sections; `settings/` the schema, the slash dispatcher and the pages;
`defaults/` the one defaults tree and the per-client capital cities; `locales/` the enUS strings. Load order and every file's job:
[module-map.md](module-map.md).

## Settings Schema

`BetterWhoDB` (AceDB) holds the profile (enabled, scale, alpha, locked, the fade, the window's fold,
the skin, the capture switches (*Inspect automatically* among them), cooldown, re-inspect delay and never-record zones, the search's reply timeout, the recruit message, the retention rules and the hook switches (*Replace /who output*, *Open beside the Who list*); the six feature pages that set them are in [settings-panel.md](settings-panel.md)) and a global part (`schemaVersion`, the
minimap table and the account-wide history store `modules/Store.lua` owns: people, packed
sightings, the GUID index, the interned names and the open-group index; each person carries their groups with you and their last inspect; and the saved searches, `saved`, written by `modules/Saved.lua` alone through `NS.Store.SavedSearches`). Every write goes through
`NS.SetByPath`. The window's drop point and size are named non-setting state written by
`modules/Window.lua` alone, and its active tab (`window.tab`) by `modules/MainWindow.lua` alone; the Search tab's sort and grouping (`search.sort`, `search.desc`, `search.groupBy`) by `modules/SearchTab.lua` alone; each History and Insights tab's saved view (`savedViews[tab]`) by `modules/HistoryView.lua` alone; a person's contacted mark by `modules/Store.lua` (`MarkContacted`, from the Guilds tab's Whisper and Guild invite). Every key, writer and migration: [schema.md](schema.md).

## Message Bus

Five messages. `NS.MSG.TEST_MODE_CHANGED` = `Ka0s_BetterWho_TestModeChanged`, sent by
`NS.ToggleTestMode` and heard by the window's own bus target. `NS.MSG.PERSON_UPDATED` =
`Ka0s_BetterWho_PersonUpdated` (the execution plan's `BW_PERSON_UPDATED`, architecture-§4), sent by
`modules/Store.lua` on any change to a person with the key, or with nil after a prune or a purge
that changed many; `modules/MainWindow.lua`'s own bus target hears it and repaints the card it shows when
the key is that card's person or nil, and so does `modules/Popup.lua`'s for an open popup card; `modules/HistoryTab.lua`'s marks its rows stale and, while the History tab is on show, times one re-read `NS.HistoryTab.RELOAD_S` (2) seconds on, and `modules/InsightsTab.lua`'s does the same for its figures (`NS.InsightsTab.RELOAD_S`), and `modules/GuildsTab.lua`'s for its tally (`NS.GuildsTab.RELOAD_S`), repainting its views at once (a contacted mark, a note). `NS.MSG.WHO_PROGRESS` (`Ka0s_BetterWho_WhoProgress`; payload i, n, found),
`NS.MSG.WHO_RESULTS` (`Ka0s_BetterWho_WhoResults`) and `NS.MSG.WHO_DONE` (`Ka0s_BetterWho_WhoDone`;
payload floorHit) are the plan's `BW_WHO_PROGRESS`, `BW_WHO_RESULTS` and `BW_WHO_DONE`, sent by
`modules/WhoRunner.lua` and heard by `modules/SearchTab.lua`'s own bus target, which repaints an open window
on the Search tab; `WHO_PROGRESS` is also heard by `modules/WhoHook.lua`'s own bus target (the chat's quiet window), and `WHO_DONE` by `modules/Saved.lua`'s, which stamps a saved search's finished run. `NS.MSG` is strict, so a misspelled constant raises.

## Slash Commands

`/bwho` and `/betterwho` on every install, and `/bw` when nothing else holds it at login
(`NS.ClaimBW`, `settings/Slash.lua`). Twenty-one verbs over one LibKa0s-Slash-1.0 dispatcher; every
printed example names `/bwho`. Verbs and the claim: [slash-dispatch.md](slash-dispatch.md).

## Event Subscriptions

Twelve, through `NS.FEATURE_EVENTS`: `PLAYER_REGEN_DISABLED` (combat stops a simulation and ends test
mode), the five sighting sources `modules/Capture.lua` declares (`NAME_PLATE_UNIT_ADDED`,
`PLAYER_TARGET_CHANGED`, `UPDATE_MOUSEOVER_UNIT`, `GROUP_ROSTER_UPDATE`, `INSPECT_READY`) and the
group record's `GROUP_ROSTER_UPDATE` (shared through the dispatcher), `PLAYER_ENTERING_WORLD`,
`CHAT_MSG_LOOT` and `PLAYER_LOGOUT` (`modules/Groups.lua`), and the inspect cache's
`INSPECT_READY`, `PLAYER_TARGET_CHANGED` and `GROUP_ROSTER_UPDATE` (shared) and
`PLAYER_REGEN_ENABLED` (`modules/Inspect.lua`), the `/who` runner's `WHO_LIST_UPDATE`
(`modules/WhoRunner.lua`) and the `/who` hooks' `ADDON_LOADED` (`modules/WhoHook.lua`: Blizzard's Who
list loaded after login) and the popup hooks' `ADDON_LOADED` (`modules/Hooks.lua`: the Group Finder's
applicant painter, shared through the dispatcher). The stand-down drops them and the
stand-up re-registers them (slash-commands-§7); every stand-up also arms the chunked retention prune
and a group pass. The lifecycle, capture and the prune: [data-flow.md](data-flow.md).

## Taint Notes

Nothing secure: the window, the key binding's button and the settings pages are insecure frames. Three
touches of Blizzard's interface, each a post-hook or a registration, never a call into Blizzard code
that writes Blizzard state (events-frames-taint-§10): `hooksecurefunc("NotifyInspect")` (the inspect
cache's spacing); the typed `/who`'s `SlashCmdList.WHO` entry wrapped, passing straight to Blizzard's
handler when *Replace /who output* is off; and Blizzard's Who list taken off `WHO_LIST_UPDATE` while it
is shut (so a Better Who reply cannot pop it), with `HookScript` on its OnShow and OnHide and one
`CHAT_MSG_SYSTEM` filter active only around a Better Who search; and the popup card's ways in
(`modules/Hooks.lua`): `hooksecurefunc("SetItemRef")` (a shift-clicked player name), one
`Menu.ModifyMenu` callback per player menu tag (the **Better Who** entry, Blizzard's documented
extension point), and on Retail `hooksecurefunc("LFGListApplicationViewer_UpdateApplicantMember")`
with one Better Who button made as a child of each applicant row (nothing written on Blizzard's
frame). Each hook does nothing while stood
down. The reasoning, with the Blizzard source each step was checked against: [taint.md](taint.md).

## Known Limitations

- The `/who` runner (builder's calls, BW-WHO): it asks for every reply on the Who list
  (`SetWhoToUi(true)`, probe P-WHO4) before each send. A reply carries no tag naming its query, so one that arrives while a search waits is
  judged against it: a row outside the query's levels, or of another class when the query names one
  the client knows, makes it someone else's reply (recorded as sightings, never merged; the query keeps
  waiting). Another `/who` whose reply happens to fit the waiting query (a narrower one) is still
  merged into the results. A lost reply is retried by
  Continue after five seconds. A single level, class and race still at the cap is the floor: the
  search ends with `floorHit` and lists the first fifty. The planner's parts run depth first.
  There is no Search tab yet (BW-SEARCH): a typed `/who` is the runner's only caller.
- The `/who` hooks (builder's calls, BW-WHOHOOK, [taint.md](taint.md)): with *Replace /who output*
  off, Blizzard's list is untouched, so a Better Who search (the Search tab, BW-SEARCH) pops it as a
  typed `/who` would. While the setting is on, a search made in Blizzard's list with that list shut
  (another addon calling `SendWho`) does not pop it either. The chat filter drops a `/who` line
  printed by anyone inside a Better Who search's quiet window. The setting has no row until
  BW-SETTINGS, whose row calls `NS.WhoHook.Sync`; a typed `/who` opens the window on the Search tab
  (`NS.MainWindow.Open("search")`). On WoW Forever the hand-opened Who tab does not fill
  from the last reply as it opens (Blizzard's `LFGWhoListFrame` refreshes only on a reply).
- The capture switches and the never-record list have no settings rows yet (BW-SETTINGS); they hold
  their defaults (everything on, no zone listed).
- Zone names are compared as the client reports them, enUS in `defaults/Capitals.lua`: on a client in
  another language *Record in capital cities* off excludes nothing until the list carries that
  language's names.
- Groups with you are recorded whatever the sighting exclusions say (capitals, the never-record
  list, *Record in the open world*): those gate sightings, not groups (builder's call, BW-GROUPS).
  A loot line is matched with the client's own `LOOT_ITEM*` strings, so a chat addon that rewrites
  them into a shape the strings no longer describe stops the loot list until it puts them back.
  A member's group entry names the first instance the group entered; a second dungeon in the same
  group is not a second entry.
- The inspect cache (builder's calls, BW-INSPECT): an automatic inspect runs only out of combat,
  with *Inspect automatically* (`capture.inspect`, no settings row until BW-SETTINGS) and *Record
  in the open world* on, and not again within an hour of the person's last inspect; a job whose
  player has left, cannot be inspected or is out of range is dropped rather than retried (the next
  target change or roster pass asks again). It is stored whatever the sighting exclusions say, and
  an inspect keeps the person for *Keep people for* as a sighting does. Talents are a Retail loadout
  string; WoW Forever stores none (probe P-TALENTS).
- The popup card's ways in (builder's calls, BW-HOOKS, [taint.md](taint.md)): a shift-click opens the
  card and lets the game's own exact-name `/who` (sent by Blizzard's link handler on that click, probe
  P-SHIFT) refresh it; Better Who sends no second one. That reply refreshes the card through
  `WHO_LIST_UPDATE` when it goes to the list, or from its result line when it prints in chat (read
  with the client's own `WHO_LIST_FORMAT` and `WHO_LIST_GUILD_FORMAT`; race and class are left
  unknown when the line's class is not one of the client's male class names, as a female form in
  some locales is not). Every hook opens
  the popup card (`NS.Popup.Show`); only an install without it falls back to the main window on the
  person's card (`NS.MainWindow.ShowCard`).
- The popup card (builder's calls, BW-POPUP, spec §5): one popup, reused, so a second look takes over
  the open one where it stands; a closed popup opens beside the cursor (`NS.Compat.CursorPosition`,
  clamped to the screen), else at the screen's center, and nothing about its place is saved (a drag
  lasts while it stays open). It opens from Blizzard's chat and unit menus rather than from a control
  on a Better Who window, so it is not a companion window (standalone-windows, *Title-bar controls*):
  it carries settings and close, no lock (it keeps no place to lock) and no minimize (the popup
  carve-out); its strata is `LAYERS.STRATA.POPUP` (`HIGH`, an on-demand window). The note is one
  read-only line; the full card edits it. A stranger's popup reads "No /who result; never seen" (RF1)
  and repaints when the shift-click's `/who` reply is recorded. The four switches (`hooks.shiftClick`,
  `hooks.chatMenu`, `hooks.unitMenu`, `hooks.applicant`) have no settings rows until BW-SETTINGS, whose
  applicant row calls `NS.Hooks.Sync`. The player's own menu carries no entry; WoW Forever's applicant
  rows get no button (owner). The menu tags are Blizzard's `MENU_UNIT_<which>` names read in its
  source (probe P-MENU2 confirms them in game).
- The window has its tabs (Search · Saved · Guilds · History · Insights) and its two panes (BW-WIN).
  Every tab has its body: Search (BW-SEARCH), Saved (BW-SAVED), Guilds (BW-GUILDS), History (BW-HIST)
  and Insights (BW-INS); BW-CARD's card is registered
  (`NS.MainWindow.RegisterTab`, `NS.MainWindow.RegisterCard`). A tab body may answer the footer's
  status line (`footer`), and a second string for its right line; a tab without one leaves both empty.
- The History tab (builder's calls, BW-HIST): the model is its own file, `modules/HistoryView.lua`, so
  the Insights tab reads the same views and matcher. Save / Reset / Clear are Loot History's: Save keeps
  the live view (grouping, sort, the filters and the search) in `savedViews.history`, Reset deletes it and
  puts the stock view (every sighting, newest first) live, Clear goes back to the saved view or the stock
  one; only a saved view outlives the session, and test mode refuses Save. Each filter is one pick (Any
  or a value), as on the Search tab, and every menu offers what the store holds, not what the other
  filters left. Date offers Any time, Today, Last 7 days and Last 30 days; the search box matches the
  name, the guild, the zone and the sub-zone; "No guild" also takes a sighting whose guild was not read.
  The rows are gathered a step a frame (`NS.Store.Walker`, `NS.Store.CHUNK_MS` each) and only the rows
  the filters keep are held, so a filter change is a new gather and a sort or grouping change re-orders
  the rows in hand; the rows on show stay until a new gather lands. A store change is read again at most
  once every `RELOAD_S` (2) seconds while the tab is on show. The level-up mark (a green chevron, the
  safe-glyph set has no triangle) is a known level above the person's previous sighting with one, read
  before the filters. Group heads fold on a click (session-only); a player's head reads their first seen
  and their level span from the summary ("41 to 60"; the arrow glyph is outside the safe set), every other
  head its player count. The footer reads "Showing n of N sightings · P players" (P among the rows) and
  "Database ~size · kept D days" (`NS.Store.StatsWalker`, read once per gather). Export is LibKa0s-Export-1.0's
  modal (`NS.ExportWindow`): All data (every sighting, gathered and sorted a step a frame) or Current view, CSV or
  TSV, with a Level up column and the date as year-month-day. Delete sighting has no confirm (it drops
  one row; the summary stays); Forget player asks first. Every stage of a read runs in steps
  (BW-VFY-M5): the gather, the order (`NS.HistoryView.NewOrder`, a stable merge sort over sort values
  read once each), the items (`NewItems`: buckets, the groups' own sort, heads and rows) and the size
  (`NS.Store.StatsWalker`); each step stops at `NS.Store.CHUNK_MS` or `NS.HistoryView.STEP_OPS`
  operations and the read lands in O(1). A sort, grouping or fold change re-orders the rows in hand the
  same way, the items on show staying until it lands. The next stale re-read waits `HT.Interval()` from
  the last landing, not its start: `RELOAD_S`, or `RELOAD_SCALE` (3) times as long as the last read took
  when that is longer (BW-PERF). The day grouping formats each quarter hour's date once. The walks take
  the store's roster as their snapshot, with no copy; the 150k figures are in
  [performance.md](performance.md) (BW-PERF).
- The Insights tab (builder's calls, BW-INS): the filter bar is the History tab's
  (`modules/FilterBar.lua`, shared, not copied) on its own view (`savedViews.insights`; Save / Reset /
  Clear as on History) without Group by, which orders rows and Insights has none (the mockup's Group menu
  is left out on purpose). The figures (`modules/Insights.lua`) are a tally driven through
  `NS.Store.AllSightings`, a step a frame: it marks the level-up and reads the person fields as the
  History gather does, then keeps counters only, never the rows. Caching: only the last result is kept,
  keyed by the view's filter version; a store change is read again at most once every `IT.Interval()`
  seconds while the tab is on show (`RELOAD_S`, 2, or three times the last tally's length, BW-PERF); nothing is computed off screen; the layout is redrawn only when the
  result or the width moves. Players by class counts each player once by their class; Players by level by
  the band of their newest kept sighting (`NS.HistoryView.Band`, highest band first); Top zones and By
  source count sightings (By source as a share); Top guilds counts the players seen in each guild; each
  section shows `TOP_N` (8) bars at most. New this week is a player first seen in the 7 days before now;
  dinged while you watched is a player with a kept level-up sighting (the mark read before the filters).
  A tie goes to the name first in order. The heatmap is weekday (Monday first) by local hour, shaded in
  five steps of the busiest cell over the skin's bar color; it is `modules/Heatmap.lua`, written against
  the LibKa0s-Charts-1.0 context alone so it can move into the library (a LibKa0s issue proposes it,
  spec §13). The tiles, bars and heatmap draw through `NS.Charts` (`core/ChartsSetup.lua`); without the
  library the tab keeps its bar and footer and says the charts are unavailable. The most seen tile opens
  that person's card. Export writes the figures on show (Section, Label, Value); before the first tally
  lands it tallies its own a step at a time. The class, level and guild sections and the most seen tile
  are counted as the tally goes, so the layout walks no player; the tally's walk reuses its rows
  (BW-PERF, [performance.md](performance.md)).
- The Guilds tab (builder's calls, BW-GUILDS, spec §8): the model is its own file, `modules/Guilds.lua`.
  The tally walks the person summaries a step a frame (`NS.Store.PeopleWalker`, `NS.Store.CHUNK_MS` each)
  and keeps each guild's member keys, its first seen and who joined and left; the counts, the detail and
  the recruits are read from the members' live summaries at paint time, so the Seen window, the filters
  and a contacted mark need no new tally. A person is in the guild their newest known guild says ("" is
  No guild); a person whose guild was never read is in no list. Left (spec §8) is last seen in the guild,
  later seen in another or in none; an unread guild is no change, and someone seen back in it has not left.
  Joined is a member whose newest guild entry follows a different known one; someone first seen already in
  the guild is not counted. Joined and left count the last 30 days ("this month" in the mockup). The
  level-cap count and the level line use `NS.Compat.MaxLevel` (the cap, the ten below it, under that).
  The usual zones and the online-most hours read each member's newest 10 sightings taken in the guild,
  3000 at most in all; the hours are the busiest three-hour window, with "weekends" when Saturday and
  Sunday hold more than 40% of them. The list's Seen window (Any time, Today, Last 7, 30 or 90 days;
  stock: Last 30 days, the mockup's) narrows every count and drops a guild with no one left in it; the
  sort is a header click (stock: Seen, most first) where the mockup has a Sort menu; No guild stays on
  top whatever the filter. The recruiting view's Class menu takes several classes at once; its Level
  menu offers the cap, the cap less 5 to the cap, the cap less 10 to the cap and under that; its rows are
  most recently seen first and not sortable; contacted players hide until Contacted: Show. Whisper opens
  the chat box as a whisper to the player's whole name with the recruit message typed in
  (`recruit.message`, `{name}` substituted; `NS.Compat.OpenWhisper`) and never sends; Guild invite shows
  only when `CanGuildInvite` says yes (probe P-GUILD); either marks the person contacted with the date.
  The message has no settings row until BW-SETTINGS (its Recruit page). **/who all of <guild> ›** opens
  the Search tab and starts the guild search there from the click (split past the cap like any search).
  Everything but the message is session-only. The guild list is read a step at a time after the tally
  lands (`NS.Guilds.NewList`, BW-PERF); the recruiting view and No guild's detail are still read in one
  call on the click that opens them (an open follow-up in [performance.md](performance.md)).
- The Saved tab (builder's calls, BW-SAVED): saved searches live in the history store's root
  (`global.saved`, account-wide; a scratch root has its own), never pruned or purged. Terms are typed
  joined by " + " (the runner's own way of writing a search of several); a blank name is the search
  itself. A run is always a click (the Saved tab's Run buttons, a pinned row, the login reminder's link):
  it starts the terms in the `/who` runner, puts the saved filters on the Search tab and opens it, where
  Continue is. The delta is stamped when the runner says `WHO_DONE` for that run (same runner serial);
  a stopped run, or a search started over it, stamps nothing. Only results that pass the saved filters
  count, but the filters never decide who is online: a person in the reply whom they now leave out (moved
  zone, dinged out of the band) is not "not online now", and a ding still counts as a level-up. A run that
  ends on the planner's floor (`floorHit`) is partial: stamped `partial` with when and how many, compared
  with nothing, the last full run's people kept (Found reads "50+"). An unread level is never a level-up. Editing the terms or the filters forgets the last run.
  The login reminder is one chat line per search with the option on, once a session at the first
  stand-up, its link `|Haddon:BetterWho:saved:<id>|h` handed to `NS.Saved.OnItemRef` by
  `modules/Hooks.lua`'s one `SetItemRef` post-hook (probe P-LINK; the shift-click setting does not
  gate it). The pin puts the search at the top of the Search tab's Filter menu (the dropdown the spec
  names), with **Save this search** under it; **+ Save current search** on the Saved tab does the same
  and opens the edit form on the new search's name. Delete asks first. Edit and Rename share one form
  (name, terms) in the detail. Selection and the form are session-only.
- The Search tab (builder's calls, BW-SEARCH): the Search button and Enter in the box continue the
  search in hand when it can go on and the box holds its own text (spec §4.2's "the Search key and
  Enter"), and start a new search otherwise. The Filter menu narrows the results without a new `/who`,
  each dimension offering only the values the results hold (level bands of ten and the level cap on
  its own, the classes, races, zones and guilds found, and "No guild"); the filters are session-only,
  the sort and grouping remembered (`search.*`). A result is *known* when the person was first seen
  before today or carries a note, a tag or a group with you: every result is recorded the moment it
  arrives, so "has history" cannot mean "is in the store", and the day line is the card's *New to
  you* one. A floor hit is said on the progress line in every state ("50+ (could not split
  further)"). Saved searches pin their rows to the top of the Filter menu through
  `NS.SearchTab.AddMenuSource` (BW-SAVED). The list draws through LibKa0s's VirtualList. In test mode
  it shows a sample search (`NS.WhoRunner.Preview`) until test mode ends or a real search starts.
- The two panes (builder's call, BW-WIN): the card keeps a fixed width (`C.WINDOW.CARD_W`) and the list
  takes the rest; a narrow window shrinks the card to `CARD_MIN` before the list gives up `LIST_MIN`.
  The split is not draggable and not saved: the window's size is the one thing the player sets. The
  right pane shows the card of the last person asked for, or the active tab's own detail view (a
  tab body's `detail`: Guilds' selected guild, Saved's changes) when it has one and no card was asked
  for since the tab was picked. The card's person is session-only; the active tab is remembered.
- The character card (builder's calls, BW-CARD): the verdict strip, the note and the actions show for
  everyone, a never-seen player included ("Never seen"); every other section hides without data
  (`NS.CardData.Build` leaves it out). The note is one line edited in place: Enter or leaving the box
  saves it, Escape puts the stored note back. "+ tag" opens a text box with a tone button (Good,
  Caution, Bad, painted `sem.good`, `sem.warn`, `sem.bad`); a click on a tag offers Remove. Raider.IO is
  read defensively from its public profile table (`mythicKeystoneProfile`, `raidProfile`), so a shape
  it changes hides the section rather than raising; the owner's smoke confirms the fields on a live
  install. Raider.IO names a main only by score, so *Main* shows the main's M+ score. Talents show no
  line (Retail's loadout string is not readable text); the … menu copies it. Inspect is offered only
  while the person is the target, focus, mouseover or a group member the client can inspect. Forget
  player asks first (`BETTERWHO_FORGET`) and closes the card. With you lists at most
  `NS.CardData.WITH_YOU_ROWS` (8) lines, then "and N more".
- Test mode (builder's calls, BW-TESTSIM): `modules/TestData.lua` builds a sample world through the
  store's own writers into a scratch root, then lays it over the real one (`NS.Store.Overlay`) and a
  sample search over the runner's (`NS.WhoRunner.Preview`), so every tab, the card and the popup draw
  sample data through their real paths. The world: the library's five sample characters and forty of
  its seed-1 crowd, up to six sightings each over 30 days (level-ups, a guild left), two dungeon runs
  with loot, gear from an inspect, notes, tags, a contacted recruit, the guilds *Sample Company*, *Mock
  Brigade* and *Sample Wardens*, and three saved searches (one pinned, one reminded, two with what
  changed). "Seen by" is the library's sample "you" and a crowd alt, never the real character. The
  gear and loot are ten real items both clients hold (`TestData.GEAR`), so no invented id reaches an
  item tooltip; their item levels are sample numbers. The overlay takes the player's writes (a note,
  a tag, Forget, a saved search) and drops them with the sample; the capture engine writes past it,
  so what Better Who sees while test mode is on is still recorded. Whisper, Invite, Add friend,
  Ignore and the recruiting view's Whisper and Guild invite refuse on a sample person with one line.
  Purge history… refuses while test mode or a simulation is on. With the library absent there is no
  sample person and test mode shows an empty window under its strip.
- The simulator (builder's calls, BW-TESTSIM): three scenarios in `modules/SimScenario.lua`. `who`
  runs a search for every level over sixty sample people, so the first reply is at the cap and the
  real planner splits it; each step sends the runner's next query and fires the reply the server would
  send for the query actually sent. `world` is a nameplate burst in Stormwind City (twelve new, then
  six again inside the cooldown, a target, a mouseover, a level-up, six in Ironforge). `group` is a
  Deadmines run (a group forms, enters, the tank is inspected, two members receive loot, the group
  breaks up). A session records into a scratch root attached at its start (`NS.Store.Attach`); the
  scratch starts empty, so the real history is never copied and never touched, and the stop attaches
  the real root again. The runner's search, the open group set and the inspect queue are cleared at
  the start and the stop. The seam answers every world read from the session's world (a real unit
  mid-session answers nothing) and guards every outward member: the `/who` query, the inspect request
  and the card's and recruiting view's actions, which print one line. Every refusal applies (stood
  down, test mode, combat, an instance, a group): the scenarios read the group and the instance.
- `/bw` is claimed at PLAYER_LOGIN. An addon that registers `/bw` later (a load-on-demand addon
  loaded after login) is shadowed by whichever registration the client resolves last; `/bwho` always
  works.

## Documentation map

### Required (documentation-§3, Tier 1)

| Doc | Covers |
|---|---|
| `ARCHITECTURE.md` | This file: the hub, the registers and the deviations |
| `scope.md` | What Better Who answers, and what it deliberately leaves alone |
| `module-map.md` | Every non-vendored file, its responsibility, the load order and the per-client table |
| `schema.md` | The SavedVariables shape, every default, its writers and the migrations |
| `settings-panel.md` | The `Page \| Covers` table and the page, tab and row tree |
| `data-flow.md` | Lifecycle, events, the stand-down, test mode and the simulator |
| `common-tasks.md` | Recipes: a setting, a slash verb, a message, a locale string, a perf bucket |

### Conditional (documentation-§3, Tier 2)

| Doc | Status | Trigger |
|---|---|---|
| `debug.md` | Present | The diagnostics dump is a debug surface (debug-logging-§14) |
| `midnight-quirks.md` | Present | Clients includes Retail; holds the vendored Retail catalog |
| `forever-quirks.md` | Present | Clients includes Forever; holds the vendored Forever catalog |
| `slash-dispatch.md` | Present | Eight verbs or more in `NS.COMMANDS` (21 on 2026-12-24) |
| `profiles.md` | Present | The Profiles page ships in the options UI |
| `compat-layer.md` | Present | `core/Compat.lua` holds more than three function members (44 on 2026-12-24) |
| `perf-analysis/README.md` | Present | The performance harness is wired (`core/PerfSetup.lua`) |
| `forever-probes.md` | Present | Clients includes Forever and the `/who`, menu, inspect and sighting probes are unanswered (BW-PROBES) |
| `message-bus.md` | Not applicable | Two messages, not more than ten |
| `known-limitations.md` | Not applicable | Known Limitations is under 60 lines |
| `taint.md` | Present | The `/who` hooks' reasoning and Blizzard source citations (the execution plan names this file, BW-WHOHOOK); the hub's Taint Notes is the summary |

### Verification and record (documentation-§3)

| Doc | Covers |
|---|---|
| `testing.md` | How to run the harness under both profiles and lint; the green commit gate |
| `smoke-tests.md` | The in-game smoke-test suite, on Retail and WoW Forever |
| `test-cases.md` | The generated case inventory (authoritative pass count) |
| `performance.md` | The addon performance page: buckets, brackets, budgets, the capture workflow |
| `automated-tests/README.md` | What the automated-test record is and how to produce it |
| `automated-tests/RESULTS.md` | One row per run; generated by the runner, never hand-edited apart from the watch list's `Disposition` column (automated-tests-§4) |

### Addon-specific (documentation-§3, Tier 3)

None yet.

Frozen and generated material is out of the map and named once per directory (documentation-§3):
`docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`, `docs/perf-analysis/<run>/`,
`docs/revendor/<date>-v<tag>/`, `docs/seed-research/<date>-<flavor>/`, `docs/test-sim/<date>/`,
`docs/settings-rework/<date>/`, `docs/superpowers/` and `docs/investigations/`. Only
`docs/automated-tests/<run>/` exists today.

## Documented deviations

| Rule | What differs | Why | Decided | Re-check trigger |
|---|---|---|---|---|
| slash-commands-§1 (2-3 lowercase characters as the primary verb) | When another addon holds `/bw` at login (BigWigs, on most raiders' installs), the primary is `/bwho`, four characters. `/bw` is claimed only when free (`NS.ClaimBW`, `settings/Slash.lua`; `tests/test_slash.lua` `slash_bw_claim_free` and `slash_bw_claim_taken`) | The owner's ruling of 2026-12-24 ("/bw /bwho and /betterwho"), with `/bw` known to clash with BigWigs: taking `/bw` over another addon would break that addon, and no free 2-3 character verb was chosen | 2026-12-24 | The standard adds a clash rule for a taken short verb, or the owner picks another short verb |

### Files over the 1500-line cap

Nothing is over the cap today.
