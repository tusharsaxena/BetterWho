# Known limitations — Ka0s Better Who

What Better Who does not do, does only partly, or does in a way a reader might not expect, with the
builder's call behind each (the item that made it in parentheses). The hub's summary is
`docs/ARCHITECTURE.md` -> `## Known Limitations`; this page is the whole list (documentation-§3, the
spill rule).

## `/who` and the search

- The `/who` runner (builder's calls, BW-WHO): it asks for every reply on the Who list
  (`SetWhoToUi(true)`, probe P-WHO4) before each send. A reply carries no tag naming its query, so one that arrives while a search waits is
  judged against it: a row outside the query's levels, or of another class when the query names one
  the client knows, makes it someone else's reply (recorded as sightings, never merged; the query keeps
  waiting). Another `/who` whose reply happens to fit the waiting query (a narrower one) is still
  merged into the results. A lost reply is retried by
  Continue after *Reply timeout* (`search.replyTimeout`, 5 seconds by default). A single level, class and race still at the cap is the floor: the
  search ends with `floorHit` and lists the first fifty. The planner's parts run depth first.
  Its callers are the Search tab, a typed `/who`, a saved search's run and the Guilds tab's **/who all
  of**.
- The `/who` hooks (builder's calls, BW-WHOHOOK, [taint.md](taint.md)): with *Replace /who output*
  off, Blizzard's list is untouched, so a Better Who search (the Search tab) pops it as a
  typed `/who` would. While the setting is on, a search made in Blizzard's list with that list shut
  (another addon calling `SendWho`) does not pop it either. The chat filter drops a `/who` line
  printed by anyone inside a Better Who search's quiet window. The setting's row (the Search page)
  calls `NS.WhoHook.Sync`; a typed `/who` opens the window on the Search tab
  (`NS.MainWindow.Open("search")`). On WoW Forever the hand-opened Who tab does not fill
  from the last reply as it opens (Blizzard's `LFGWhoListFrame` refreshes only on a reply).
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
  it shows a sample search (`NS.WhoRunner.Preview`) until test mode ends or a real search starts; the
  real search's filters are set aside and come back with it, its card and selection do not.
- The start page and the saved searches (builder's calls, BW-SAVED and the UX redesign): the start page is
  the Search tab with no search in hand, and it cannot be reached while a search runs (Stop ends one).
  Saved searches live in the history store's root (`global.saved`, account-wide; a scratch root has its
  own), never pruned or purged. A blank name is the search itself. A run is always a click (a Run button,
  a pinned row, the login reminder's link): it starts the terms in the `/who` runner, puts the saved
  filters on the Search tab and opens it, where Continue is. The delta is stamped when the runner says
  `WHO_DONE` for that run (same runner serial); a stopped run, or a search started over it, stamps
  nothing. Only results that pass the saved filters count, but the filters never decide who is online: a
  person in the reply whom they now leave out (moved zone, dinged out of the band) is not "not online
  now", and a ding still counts as a level-up. A run that ends on the planner's floor (`floorHit`) is
  partial: stamped `partial` with when and how many, compared with nothing, the last full run's people
  kept (Found reads "50+"). An unread level is never a level-up. New terms forget the last run; a new name
  alone does not. The saved filters come from the results in hand when Save is pressed; Edit keeps them
  and has no control to change them.
  The login reminder is one chat line per search with the option on, once a session at the first
  stand-up, its link `|Haddon:BetterWho:saved:<id>|h` handed to `NS.Saved.OnItemRef` by
  `modules/Hooks.lua`'s one `SetItemRef` post-hook (probe P-LINK; the shift-click setting does not
  gate it). The pin puts the search at the top of the Search tab's Filter menu, with **Save this
  search** under it. Delete asks first. The selection is session-only.
- The recent searches (`global.recentSearches`): ten at most, each text once, account-wide. Every search
  that really started is noted, a typed `/who` included; the parts a search is split into are not, and
  neither is a search made in Blizzard's own list. They have no control of their own to clear them;
  *Purge history* empties them.
- The Build window: one form holds one term. A saved search of several terms, joined by " + ", is edited
  as text in one box, so none is lost. The name, guild and zone fields match part of a name, as `/who`
  does. The Race menu lists the races the player's own `/who` can return. The suggestions are the guilds
  and zones of people already in the history. The window is not remembered between openings.

## Sightings, groups and inspects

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
  with *Inspect automatically* (`capture.inspect`, the Card page) and *Record
  in the open world* on, and not again within *Re-inspect delay* (`capture.reinspect`, an hour by default) of the person's last inspect; a job whose
  player has left, cannot be inspected or is out of range is dropped rather than retried (the next
  target change or roster pass asks again). It is stored whatever the sighting exclusions say, and
  an inspect keeps the person for *Keep people for* as a sighting does. Talents are a Retail loadout
  string and the points in each tree; WoW Forever stores the points alone (probe P-TALENTS).
- What a player's unit shows (the UX redesign's X1): the title, the guild rank and the faction come from a
  unit in sight only, never from `/who`, so someone met in searches alone has none. In an instance Retail may
  hide a player's identity; what is hidden is left as it was. The Mythic+ rating is asked for the target, the
  group and an inspect, not for nameplates, because the client builds a list of every run for each question.
- An inspect's figures (X1): the client's talent and PvP answers name no player, they are whoever was
  inspected last. Better Who takes the talents only while that is known to be the right player, and the PvP
  figures only from an inspect it sent itself that no other addon inspected over. When one player's PvP figures never
  arrive, the inspects sent after it go without theirs until ten seconds pass with none sent, since nobody could tell whose came. So a card can have gear and
  no talents or no PvP figures, and gets them at a later inspect; one that has
  older ones keeps them and says beside them when they were read. A player you inspect in the game's own window gives
  talents and no PvP figures. The hero tree and the class tree have no icon file on Retail, only the
  specialization has one. On WoW Forever a PvP rank shows as a number while the player's faction is not known.
- Nearby inspects (X1) are kept for 500 players at most, the newest, one every ten seconds at most, so in a
  crowd most people pass without one. A player further than inspect range is skipped until they come closer.
- Not read at all: achievement points (the client compares achievements with one player at a time, and the
  player's own achievement window uses that comparison), a guild's member count, and which talents were
  picked inside a tree (the loadout string has them on Retail; WoW Forever has no such string).

## The window, the card and the popup

- The window has four tabs (Search · Guilds · History · Insights) and two panes (BW-WIN); Insights spans
  both. Each tab registers its body (`NS.MainWindow.RegisterTab`) and BW-CARD's card registers once
  (`NS.MainWindow.RegisterCard`). A tab body may answer the footer's status line (`footer`), and a second
  string for its right line; a tab without one leaves both empty.
- The window's size: 1280 x 740 at first, cut to the screen when it opens, and to the room right of
  Blizzard's Who list when it opens docked beside it; neither cut is stored. The update that brought that
  size raised a smaller stored one once. With less than about 500 pixels of list the Search tab's buttons take a
  second row.
- The two panes (builder's call, BW-WIN): the card keeps a fixed width (`C.WINDOW.CARD_W`) and the list
  takes the rest; a narrow window shrinks the card to `CARD_MIN` before the list gives up `LIST_MIN`.
  The split is not draggable and not saved: the window's size is the one thing the player sets. The
  right pane shows the card of the last person asked for, or the active tab's own detail view (a
  tab body's `detail`: Guilds' selected guild, Search's selected saved search) when it has one and no card was asked
  for since the tab was picked, else one centered line. Picking a tab drops the card, leaving
  Guilds drops the selected guild, and a search that starts clears the pane. A card asked for from Insights
  opens on History. A `wide` tab has no right pane. The card's person is session-only; the active tab is remembered.
- The character card (builder's calls, BW-CARD): the header, the note and the actions show for
  everyone, a never-seen player included ("Never seen"); every other section hides without data
  (`NS.CardData.Build` leaves it out), and so does a figure not known yet. *Seen* counts a player's
  sightings for good, one per zone and hour; for someone stored before the count was kept it starts from
  the sightings still in the history, so it can read low. The note is one line edited in place: Enter or
  leaving the box saves it, Escape puts the stored note back. "+ tag" opens a text box with a tone button
  (Good, Caution, Bad, painted `sem.good`, `sem.warn`, `sem.bad`); a click on a tag offers Remove.
  Raider.IO is read defensively from its public profile table (`mythicKeystoneProfile`, `raidProfile`), so
  a shape it changes hides the section rather than raising; the owner's smoke confirms the fields on a
  live install. Raider.IO names a main only by score, so *Main* shows the main's M+ score. Retail's
  loadout string is not readable text, so the Talents section offers to copy it, and the More menu too. Inspect is offered only
  while the person is the target, focus, mouseover or a group member the client can inspect. Forget
  player asks first (`BETTERWHO_FORGET`) and closes the card. With you lists at most
  `NS.CardData.WITH_YOU_ROWS` (8) lines, then "and N more".
- The gear grid shows the sixteen slots that count (seventeen on WoW Forever, with the ranged slot); the
  shirt and the tabard are left out. An item the client had not loaded shows dim with dots and counts as
  not loaded in "15 of 16 slots"; Better Who reads it again five times over three seconds, then leaves it
  for the next inspect. An inspect stored before the slots were kept shows a question mark on each slot it
  has no item for, until that player is inspected again.
- The popup card (builder's calls, BW-POPUP, spec §5, and the UX redesign): one popup, reused, so a
  second look takes over the open one where it stands. It opens at the screen's center until it is
  dragged, then where it was last dropped (`profile.popup.point`), moved onto the screen when it no longer
  fits there; *Reset position* puts it back at the center. It hangs from its top, so a player with more to
  show makes it taller downward. It opens from Blizzard's chat and unit menus rather than from a control
  on a Better Who window, so it is not a companion window (standalone-windows, *Title-bar controls*):
  it carries settings and close, no lock and no minimize (the popup carve-out), and *Lock frame* does not
  hold it; its strata is `LAYERS.STRATA.POPUP` (`HIGH`, an on-demand window). It has no Raider.IO, no
  With you and no way to add a tag; the full card has them. A stranger's popup reads "No /who result;
  never seen" (RF1), leaves out Invite, and repaints when the shift-click's `/who` reply is recorded. The
  four switches (`hooks.shiftClick`, `hooks.chatMenu`, `hooks.unitMenu`, `hooks.applicant`) are the Hooks
  page's rows, each calling `NS.Hooks.Sync`. The player's own menu carries no entry; WoW Forever's
  applicant rows get no button (owner). The menu tags are Blizzard's `MENU_UNIT_<which>` names read in its
  source (probe P-MENU2 confirms them in game).
- The popup card's ways in (builder's calls, BW-HOOKS, [taint.md](taint.md)): a shift-click opens the
  card and lets the game's own exact-name `/who` (sent by Blizzard's link handler on that click, probe
  P-SHIFT) refresh it; Better Who sends no second one. That reply refreshes the card through
  `WHO_LIST_UPDATE` when it goes to the list, or from its result line when it prints in chat (read
  with the client's own `WHO_LIST_FORMAT` and `WHO_LIST_GUILD_FORMAT`; race and class are left
  unknown when the line's class is not one of the client's male class names, as a female form in
  some locales is not). Every hook opens
  the popup card (`NS.Popup.Show`); only an install without it falls back to the main window on the
  person's card (`NS.MainWindow.ShowCard`).

## History, Insights and Guilds

- The History tab (builder's calls, BW-HIST): the model is its own file, `modules/HistoryView.lua`, so
  the Insights tab reads the same views and matcher. Save / Reset / Clear are Loot History's: Save keeps
  the live view (grouping, sort, the filters and the search) in `savedViews.history`, Reset deletes it and
  puts the stock view (every sighting, newest first) live, Clear goes back to the saved view or the stock
  one; only a saved view outlives the session, and test mode refuses Save. A view saved while
  the tab still had Date, Time and Sub-zone columns opens sorted by the column that took theirs in. Each filter is one pick (Any
  or a value), as on the Search tab, and every menu offers what the store holds, not what the other
  filters left; the Guild and Zone menus open by first letter past twenty names, in the Search
  tab's own Filter menu too. A character of the player's own is colored
  once it has logged in with this version. Date offers Any time, Today, Last 7 days and Last 30 days; the search box matches the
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
  TSV, with a Level up column, the date as year-month-day, and the time and the sub-zone in columns of their
  own. Delete sighting has no confirm (it drops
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
  that person's card, on the History tab. Export writes the figures on show (Section, Label, Value); before the first tally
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
  The message is the Recruit page's row. **/who all of <guild> ›** opens
  the Search tab and starts the guild search there from the click (split past the cap like any search).
  Everything but the message is session-only. The guild list is read a step at a time after the tally
  lands (`NS.Guilds.NewList`, BW-PERF), and so are the recruiting view and a guild's detail
  (`NewRecruits`, `NewDetail`, BetterWho#2): what is on show stays until the new read lands.

## Test mode and the simulator

- Test mode (builder's calls, BW-TESTSIM): `modules/TestData.lua` builds a sample world through the
  store's own writers into a scratch root, then lays it over the real one (`NS.Store.Overlay`) and a
  sample search over the runner's (`NS.WhoRunner.Preview`), so every tab, the card and the popup draw
  sample data through their real paths. The world: the library's five sample characters and sixty of
  its seed-1 crowd, up to six sightings each over 30 days, mostly in the evening (level-ups, a guild left),
  two dungeon runs with loot, gear from an inspect (one slot still loading, one inspect from before the
  slots were kept) with this client's talent split and PvP figures, titles, guild ranks and on Retail a
  Mythic+ rating (one inspected person has none of it, and nobody has a loadout string, since a made-up one
  would not import), notes, tags, a contacted recruit, the guilds *Sample Company*, *Mock Brigade* and
  *Sample Wardens* and two dozen small ones, three saved searches (one pinned, one reminded, two with
  what changed) and recent ones. The sample search's last row is a stranger, whose card is the short
  one. "Seen by" is the library's sample "you" and a crowd alt, never the real character. The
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

## Slash commands

- `/bw` is claimed at PLAYER_LOGIN. An addon that registers `/bw` later (a load-on-demand addon
  loaded after login) is shadowed by whichever registration the client resolves last; `/bwho` always
  works.
