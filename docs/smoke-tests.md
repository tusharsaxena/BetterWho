# Smoke tests — Ka0s Better Who

The in-client checks the headless suite cannot make, run on **Retail** and on **WoW Forever** (the addon
ships on both). Run them after a clean `/reload`, with debug logging off unless a check says to turn it on.
Record each result on its check's `Result:` line (the date, the client and build, and pass or what you
saw); an agent never marks one passed. IDs are stable: a new check takes the next free number in its
theme, and a retired number is never reused.

## Index

| ID range | Theme | What it covers |
|---|---|---|
| INSTALL-1..3 | Install | Load on both clients, the first-run skin picker |
| SLASH-1..3 | Slash | `/bw`, `/bwho`, `/betterwho` and the `/bw` claim beside BigWigs |
| WINDOW-1..8 | Window | Toggle, position, lock, fold, the key binding, the tabs and the two panes |
| WAYS-1..2 | Ways in | Every way into Better Who opens it, on both clients |
| SEARCH-1..4 | Search tab | A search, past the 50 cap with Continue and Stop, the filters, the sort and Group by |
| CARD-1..4 | Character card | The card's sections, the note and the tags, the actions, a never-seen player |
| HIST-1..5 | History tab | Every sighting, the filters, Group by and the fold, Save / Reset / Clear, the row menu, Export |
| INS-1..4 | Insights tab | The tiles, the sections and the heatmap, the filter bar, Save / Reset / Clear, Export |
| GLD-1..6 | Guilds tab | The guild list, a guild's detail, /who all of, the recruiting view, Whisper and Guild invite, the reads in steps |
| SAVED-1..7 | Saved tab | Save current search, a run of several terms, what changed since the last run, Edit / Rename / Delete, the login reminder and the pin, a partial run, a run that outlives test mode |
| LAUNCH-1..2 | Launcher | The minimap button and its menu |
| PANEL-1..3 | Panel | The landing page, General, the Minimap button row, Reset all settings |
| SETTINGS-1..14 | Feature pages | Capture, Search, Card, Hooks, Recruit and Data: each row applied at once, the zone list, the Capture page's Defaults, a shorter retention, Purge history…, the readout, the Data page's Defaults |
| TEST-1..6 | Test mode | Test mode, its end in combat, the sample world, actions on sample players, capture underneath, what that capture recorded |
| SIM-1..6 | Simulator | The simulator's panel, the Sim mode row, the three scenarios, the refusals |
| STATE-1..1 | State | Disable and enable |
| COMBAT-1..1 | Combat | The panel in combat |
| PROFILE-1..1 | Profile | A profile switch |
| CAPTURE-1..3 | Capture | Sightings from units and the group, secret values in an instance |
| GROUPS-1..2 | Groups | Groups with you: entries opened and closed, loot other members receive |
| INSPECT-1..2 | Inspect | The inspect cache: automatic inspects of the target and the group, combat, Blizzard's inspect window |
| WHOHOOK-1..4 | /who hooks | A typed `/who` in Better Who, *Replace /who output* off, Better Who beside the Who list opened by hand |
| POPUP-1..3 | Popup card | A known player's popup, a stranger's popup, Open in Better Who, reuse and Escape |
| HOOKS-1..4 | Popup hooks | Shift-click a name in chat, the Better Who menu entry, Retail's applicant button, the switches off and the taint log |
| DIAG-1..2 | Diagnostics | The report and the perf workflow |
| DEGRADED-1..1 | Degraded | A library-absent install |

## Before you start

- A Retail client and a WoW Forever client, each with only Ka0s Better Who enabled, on a character whose
  `BetterWhoDB` is deleted (a fresh install), unless a check says otherwise. SLASH-2 needs BigWigs.

## Install

### INSTALL-1

- **Do:** Retail: load with only Ka0s Better Who enabled.
- **Expect:** No Lua error; the addon is listed as Ka0s Better Who with its logo in the AddOns list; `/bwho version` prints 0.1.0.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### INSTALL-2

- **Do:** WoW Forever: the same.
- **Expect:** As above, on the Forever client.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### INSTALL-3

- **Do:** A fresh install (delete `BetterWhoDB`), log in.
- **Expect:** The skin picker opens once; closing it does not bring it back after `/reload`.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Slash

### SLASH-1

- **Do:** Without BigWigs (or any addon using `/bw`): type `/bw`, `/bwho` and `/betterwho`.
- **Expect:** Each opens the settings panel; `/bw help` lists the commands with `/bw` in the header.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SLASH-2

- **Do:** With BigWigs enabled: type `/bw`.
- **Expect:** BigWigs answers, not Better Who. `/bwho help` lists the commands with `/bwho` in the header.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SLASH-3

- **Do:** After a `/reload`, `/bwho debug on`, then `/bwho debug`, in each of the two setups above.
- **Expect:** Without BigWigs the console's `[Init]` line reads `/bw claimed`; with BigWigs it says `/bw` is taken by another addon.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Window

### WINDOW-1

- **Do:** `/bwho show`, then `/bwho hide`, then `/bwho toggle` twice.
- **Expect:** The window opens centered, closes, opens and closes. Escape closes it.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WINDOW-2

- **Do:** Drag the title bar, `/reload`, `/bwho show`.
- **Expect:** The window opens where you left it.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WINDOW-3

- **Do:** Click the lock mark; try to drag and resize; click it again.
- **Expect:** Locked: no drag, the resize grip hidden, the closed padlock. Unlocked: both work again.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WINDOW-4

- **Do:** Click the minimize mark, then again.
- **Expect:** The window folds to its title bar and back; the fold survives `/reload`.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WINDOW-5

- **Do:** Bind Toggle Better Who window in Keybindings and press it twice.
- **Expect:** The window opens and closes.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WINDOW-6

- **Do:** `/bwho show`; click each tab in turn (Search, Saved, Guilds, History, Insights).
- **Expect:** The tab strip sits under the title bar in that order; the clicked tab is marked selected
  and its pane shows that tab's list or its empty line; with no player picked the right pane says
  "Select a player to see their card." (on Guilds and Saved it shows the selected guild or search
  instead, once one is picked).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WINDOW-7

- **Do:** Click the History tab, close the window, `/reload`, `/bwho show`; then type `/who` with any name.
- **Expect:** The window reopens on History; the typed `/who` switches it to Search.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WINDOW-8

- **Do:** Drag the resize grip to make the window as narrow as it goes, then wide again, on both skins
  you use; fold and expand it.
- **Expect:** The list stays on the left and the card pane on the right with a rule between them; the
  card pane narrows a little before the list does and never overlaps it; the fold hides the tabs and
  both panes, and the expand brings them back.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Ways in

### WAYS-1

- **Do:** On each client, with the window closed each time, open Better Who by: `/bwho show`, `/betterwho show`, `/bw show` (only without BigWigs), the key binding, the minimap button's menu (Show window), a typed `/who 60`, and Blizzard's Who list opened by hand.
- **Expect:** No Lua error. Each one opens the same window: the slash verbs and the binding on the tab you left, a typed `/who` on the Search tab with the search running, the Who list with Better Who docked beside it. Left-clicking the minimap button opens the settings instead. `/bwho` alone opens the settings.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WAYS-2

- **Do:** On each client, open the popup card by: shift-clicking a name in chat, a chat name's right-click menu, a unit frame's right-click menu (your target, a party member), and on Retail a Group Finder applicant's magnifier; from the popup press **Open in Better Who ▸**. Then click a saved search's login reminder link, the Guilds tab's **/who all of**, and the Insights tab's most seen tile.
- **Expect:** No Lua error. Every popup way in opens the same small popup card for that player; Open in Better Who opens the window on the full card. The reminder link and **/who all of** open the Search tab with that search running; the most seen tile opens that player's card in the right pane.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Search tab

### SEARCH-1

- **Do:** `/bwho show`, Search tab; type a guild or a zone you are in (for example `z-"Orgrimmar"`) and
  press Enter.
- **Expect:** The list fills with Name, Lvl, Race, Class (in class colors), Guild, Zone and a check mark
  under Known for people you saw before today; the footer reads "N people found"; nothing prints in
  chat. Clicking a row puts that person in the right pane.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SEARCH-2

- **Do:** Search something that matches more than 50 people (a capital at the level cap, or `1-90` on
  Retail, `1-60` on WoW Forever). Press Continue, then Enter in the box, then the Search button, after
  each reply; on a second run press Stop half way.
- **Expect:** The line reads "Searching 2 of 3 (needs a click to continue) · 50 found"; Continue is
  grayed while a reply is awaited and lights when it lands; Enter and Search continue the same search;
  Stop leaves "Stopped after i of n · N found" and the people found so far. A split that cannot go
  further says "50+ (could not split further)".
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SEARCH-3

- **Do:** After a search, open Filter and pick a level band, a class, a race, a zone, a guild and then
  No guild; then Clear filters.
- **Expect:** Each pick narrows the list at once and sends no `/who`; the footer reads "n of N people
  shown"; each submenu offers only what the results hold; No guild and a guild replace each other;
  Clear filters brings everyone back.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SEARCH-4

- **Do:** Click each column header twice; pick Group by: Guild, Zone and Class; `/reload` and reopen.
- **Expect:** The sorted column shows an up or down arrow and turns round on the second click, ties in
  name order and blanks last; each group is headed with its name and count, the guildless last; the
  sort and the grouping survive the reload.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Character card

### CARD-1

- **Do:** On each client, open the card of a player you have grouped with and inspected (click them in the Search or History tab). On Retail, with the Raider.IO addon loaded, open the card of a player it knows.
- **Expect:** No Lua error. From the top: the verdict strip (name in class color, realm, the level, race and class line, the guild, tags such as Grouped N× and New to you), Raider.IO (Retail with the addon only: the M+ score and role, the best run, the raid progress, and Main when their main scores higher), Gear with slot icons whose tooltips are the real items and the item level with its age, With you (the groups you shared, the instance and the loot, at most eight lines then "and N more"), Seen (first seen with the level, last seen with the zone, the leveling pace, the usual zones, the guild history), the note, then the actions. On WoW Forever there is no Raider.IO section and no talents. It matches the approved card mockup.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### CARD-2

- **Do:** Click the note line, type a note, press Enter; edit it again and press Escape; edit it once more and click elsewhere. Press **+ tag**, type `healer`, pick Good; add a second tag with Caution; click a tag and pick Remove. `/reload` and reopen the card.
- **Expect:** Enter saves, Escape puts the stored note back, clicking away saves. Each tag shows in its tone's color (green, amber); Remove takes one off. After the reload the note and the remaining tag are still there, and the player shows as Known in a search.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### CARD-3

- **Do:** On the card of an online player, press Whisper, Invite and Add friend; open the … menu and try Copy name, Copy talent loadout (Retail), Inspect (only while the player is your target or in your group), Ignore, and Forget player (answer No, then Yes on a throwaway player). Finally `/console taintLog 1`, `/reload`, press Whisper on a card, close the chat box, enter combat and type `/target` plus a nearby name, then read `Logs\taint.log`.
- **Expect:** Whisper opens the chat box addressed to the player, unsent. Invite and Add friend do what the game's own menu does. Copy name and Copy talent loadout open a box with the text selected. Inspect is offered only while the player can be inspected and fills Gear. Ignore adds them to the ignore list. Forget player asks first; Yes closes the card and the player is gone from History and Search's Known column. The `/target` works and the taint log names no BetterWho line ([taint.md](taint.md)).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### CARD-4

- **Do:** Shift-click in chat the name of a player Better Who has never seen (an old chat line from someone offline), then press the popup's **Open in Better Who ▸**.
- **Expect:** No Lua error. The card shows the verdict strip with "Never seen", the note line and the actions, and no other section.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## History tab

### HIST-1

- **Do:** After some play (a few `/who` searches, a walk through a capital), `/bwho show`, History tab.
- **Expect:** One row per sighting, newest first: Date, Time, Player, Lvl, Race, Class (in class colors),
  Guild, Zone, Sub-zone (blank on `/who` rows), Source and Seen by (your character's name). A row where
  the person had leveled since their previous sighting shows a green up mark beside the level. The
  footer reads "Showing N of N sightings · P players" on the left and "Database ~size · kept 30 days"
  on the right. Clicking a row puts that person's card in the right pane. Opening the tab never hitches.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### HIST-2

- **Do:** Pick Date: Today, then each of Source, Zone, Class, Level, Guild (and No guild) and Seen by;
  type part of a name, a guild or a sub-zone in the search box.
- **Expect:** Each pick narrows the list and the footer's first number; each menu offers everything
  stored (not only what the other filters left); No guild and a guild replace each other; the search
  matches names, guilds, zones and sub-zones without regard to case.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### HIST-3

- **Do:** Pick Group: Player, then Guild, Zone, Day and Source; click a group head twice; click a column
  header twice.
- **Expect:** Each group is headed with a summary: a player's reads "Name · N sightings · first <age> ago"
  and "41 to 60" when they leveled; others read "Label · N sightings · P players", the blank group last
  and days newest first. A head's click folds its rows away and the second brings them back. The sorted
  column shows its arrow and turns round.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### HIST-4

- **Do:** Set a filter and Group: Player, press Save, `/reload`, reopen History. Change a filter, press
  Clear. Press Reset, `/reload`, reopen. In test mode (`/bwho test`) press Save.
- **Expect:** After the first reload the saved view is back; Clear returns to it; after Reset and the
  second reload the tab opens on every sighting, newest first, ungrouped. An unsaved change never
  survives a reload. In test mode Save says it is off and changes nothing.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### HIST-5

- **Do:** Right-click a row: try Open card, Whisper, Delete sighting and Forget player (answer No). Press
  Export, pick Current view and CSV, then All data and TSV.
- **Expect:** Open card shows the card; Whisper opens the chat box with the whisper ready and sends
  nothing; Delete sighting removes that one row and the footer's total drops by one; Forget player asks
  first. Export opens the export window over Better Who and its copy window holds the rows on show (or
  every sighting for All data) with a header line: Date, Time, Player, Level, Level up, Race, Class,
  Guild, Zone, Sub-zone, Source, Seen by.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Insights tab

### INS-1

- **Do:** After some play (a few `/who` searches, a walk through a capital), `/bwho show`, Insights tab.
- **Expect:** Eight tiles: sightings, players, guilds, new this week, busiest zone, busiest hour ("20:00 to
  21:00"), most seen ("Name (41)") and dinged while you watched; hovering a tile states its figure. Under
  them the bar sections Players by class (in class colors), Players by level (highest band first), Top
  zones, Top guilds (players seen) and By source (a share of the sightings), then "When people are online":
  seven rows Mon to Sun, 24 hour columns labeled 00, 06, 12 and 18, darker where you saw more people;
  hovering a cell names the day, the hour and the count. The footer reads "Showing N of N sightings · P
  players" and "Database ~size". Opening the tab never hitches, and the pane scrolls with the wheel.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### INS-2

- **Do:** Pick Date: Last 7 days, then a Source, a Zone, a Class, a Level, a Guild and a Seen by; type part of
  a name in the search box. Switch to History and back.
- **Expect:** Every tile, section and the heatmap follow each pick, and the footer's first number with them;
  the menus offer everything stored. The History tab keeps its own filters: a pick on Insights never moves
  History's, and the other way round. There is no Group menu on Insights.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### INS-3

- **Do:** Set a filter on Insights, press Save, `/reload`, reopen Insights. Change a filter, press Clear.
  Press Reset, `/reload`, reopen. Click the most seen tile.
- **Expect:** After the first reload the saved filter is back; Clear returns to it; after Reset and the
  second reload every figure covers every sighting. The most seen tile puts that person's card in the right
  pane.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### INS-4

- **Do:** Press Export, pick Current view and CSV. Then pick a Class nobody you saw plays. Switch skins
  (`/bwho skin`) with the tab open.
- **Expect:** The copy window holds a Section, Label, Value header and one line per tile, per section bar
  and per heatmap cell with sightings. With the unseen class the pane says "No sighting matches the
  filters." and draws no figure. After the skin switch the tiles, bars and heatmap take the new skin's
  colors.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Guilds tab

### GLD-1

- **Do:** After some play (a few `/who` searches, a walk through a capital), `/bwho show`, Guilds tab. Click
  each column header twice; pick Seen: Any time, then Last 7 days; type part of a guild's name in the filter.
- **Expect:** "No guild (recruit)" on top, then every guild seen with Seen, Lvl <cap>, Active 7 d and Last
  seen ("now", "2 h", "3 d"); the footer reads "N guilds · P players". A header click sorts by that column
  and a second turns it round (arrow on the header). The Seen window narrows every count and drops a guild
  nobody was seen in; the filter narrows the list and No guild stays on top. Opening the tab never hitches.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### GLD-2

- **Do:** Click a guild's row. Then click a member in its Members seen list, and click the guild's row again.
- **Expect:** The right pane shows "<Guild>", "N members seen · first seen ... ago", a class mix bar in class
  colors, Levels ("<cap>: n · <cap-10> to <cap-1>: n · under <cap-10>: n"), Usually in (up to three zones),
  Online most ("20:00 to 23:00", ", weekends" when they are), Grew ("+n joined, -n left in the last 30
  days") and the members, most recently seen first. A member's click shows their card; the guild's row
  brings the detail back.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### GLD-3

- **Do:** On a guild's detail, press **/who all of <Guild> ›**. On a large guild, press Continue until it ends.
- **Expect:** The window switches to Search with `g-"<Guild>"` in the box and the search running; past 50 it
  splits like any search (Continue, the progress line). Nothing is sent without the click. On both clients, no
  `ADDON_ACTION_BLOCKED` error for `SendWho()` (owner report 2026-12-25, on Forever).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### GLD-4

- **Do:** Click No guild. Try each menu: Level, Class (tick two classes, then Any), Seen, Contacted; type part of
  a name. Press "‹ Guilds".
- **Expect:** The recruiting view lists the unguilded players (Name, Lvl, Class, Seen ×, Last seen, Where, Last
  guild such as "Hordemar (left 3 d ago)" or "never guilded", Your note), most recently seen first, with the
  footer "n of N unguilded players match". Each menu narrows the list; the Class menu stays open while you
  tick and its label names the classes. The right pane shows No guild's figures. "‹ Guilds" goes back to the
  list.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### GLD-5

- **Do:** In the recruiting view press **Whisper** on a player (on Forever, one whose name has a space). Press
  Escape in the chat box. Then, as a member whose rank may invite and as one whose rank may not, look at the
  rows; press **Invite** on one (probe P-GUILD). Set Contacted: Show.
- **Expect:** Whisper opens the chat box as a whisper to that player's whole name with the recruit message
  typed in ("Hi <name>! My guild is recruiting...") and sends nothing; the player drops out of the list
  (contacted). Invite shows only for a rank that may invite, sends the guild invite, and drops the player
  too. Contacted: Show brings both back.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### GLD-6

- **Do:** With a large history (a few weeks of play in busy cities), open the Guilds tab, click
  **No guild**, then change the Level and Class filters a few times. Click a big guild in the list too.
- **Expect:** No freeze or stutter on any click (BetterWho#2). The recruiting view shows "Reading your
  sightings..." for a moment the first time, then its rows; after that a filter change keeps the old rows
  on show until the new ones land. The right pane's detail fills a moment later.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Saved tab

### SAVED-1

- **Do:** On the Search tab search `g-"<a guild you can see>"`. Open the Saved tab and press **+ Save current
  search**; type a name in the form and press Save. Then on the Search tab set a Class filter, open Filter and
  pick **Save this search**.
- **Expect:** The Saved tab lists the new search (Name, Search, Last run "never", Found empty, a Run button)
  and the form opens on its name; Save keeps the new name. The second save keeps the class filter (the detail's
  line says "filtered: <class>"). The footer reads "N saved searches". On both clients.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SAVED-2

- **Do:** Select a saved search, press **Edit**, change the search to three terms joined by " + " (for example
  `60 c-Priest + 60 c-Druid + 60 c-Shaman`), press Save, then **Run ›**. Press Continue until the search ends.
- **Expect:** Run opens the Search tab with the first term sent; each further term (and each split past the
  cap) waits for a Continue click; the results are merged, a person in two replies listed once. Back on the Saved
  tab the search shows Last run "now" and Found with the merged count; the detail says "split into N searches"
  when it took more queries than terms.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SAVED-3

- **Do:** Run the same saved search again some minutes later (or after someone joins or leaves the guild, or
  levels). Then run it once more and press Stop before it finishes.
- **Expect:** The detail's Since last run lists "+N new: <names>", "N not online now: <names>" and "N leveled
  up: <name> 48 → 49"; Found shows "143 +4" with the new names. The stopped run changes nothing (Last run keeps
  the earlier time).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SAVED-4

- **Do:** Press **Rename**, type a new name, press Enter. Press **Delete**, answer No, then press Delete again
  and answer Yes.
- **Expect:** The list and the detail take the new name. No keeps the search; Yes removes it and the detail
  goes back to "Pick a saved search to see what changed since its last run."
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SAVED-5

- **Do:** On a saved search tick **Remind me on login** and **Pin to the Search tab's Filter menu**. `/reload`,
  then log in on another character. Do not click anything for a while; then click the chat line's **[Run]**. On
  the Search tab, open Filter.
- **Expect:** After each login one chat line "Saved search <name>: [Run]" and no `/who` is sent until the
  click (probe P-LINK). The click opens the Search tab with the search running. The pinned search heads the
  Filter menu and runs on a click. The saved searches are the same on the other character (account-wide).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SAVED-6

- **Do:** On a busy realm, save a search such as `60` (or `60 c-Warrior`) where one level, class and race is
  still over fifty, and run it to the end twice. Then save a search with a Zone filter, run it, have a member
  move to another zone, and run it again.
- **Expect:** A run whose progress line says "50+ (could not split further)" shows Found as "50+" and the detail
  says it was a partial run and compares nothing; no one is listed as new or not online. The member who moved
  zone is not listed under "not online now".
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SAVED-7

- **Do:** Save a real search (for example your guild's name), and note its Last run. Turn test mode on, open the
  Saved tab and press Run on a sample search, then turn test mode off (or enter combat) before the search ends,
  and press Continue until it finishes.
- **Expect:** Back on your own Saved tab, your real search's Last run, Found and what-changed lines are as they
  were: the sample run stamped nothing of yours.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Launcher

### LAUNCH-1

- **Do:** Left-click the minimap button.
- **Expect:** The settings panel opens.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### LAUNCH-2

- **Do:** Right-click it.
- **Expect:** A menu: Enabled, Locked, Test mode, Sim mode, Show window. Each entry does what the matching command does.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Panel

### PANEL-1

- **Do:** Open the settings panel.
- **Expect:** The landing page shows the logo, the tagline and the slash commands; General has Master controls, Window, Skin and Keybindings; Profiles is last.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### PANEL-2

- **Do:** Untick Minimap button, `/reload`.
- **Expect:** The minimap button stays hidden; ticking it brings it back.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### PANEL-3

- **Do:** Reset all settings, accept.
- **Expect:** Every General setting is back to its default; the minimap button is untouched.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Feature pages

### SETTINGS-1

- **Do:** Open the settings panel and walk the sidebar.
- **Expect:** The pages run General, Capture, Search, Card, Hooks, Recruit, Data, Profiles. Each page has its tab strip: Capture General and Never record; Search General; Card Gear; Hooks Popup card (on WoW Forever without *Show the applicant look-up button*); Recruit Message; Data History. Every row's tooltip ends with its default. No Lua error.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-2

- **Do:** Capture > General: untick *Record from /who*, run a search, then `/bwho diagnostics`. Tick it again.
- **Expect:** The search still lists its results, but the `capture` line counts them as `off`, and the History tab gains no `/who` sightings while it is off.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-3

- **Do:** Capture > General: untick *Record in capital cities*, walk around Stormwind City (Orgrimmar on the Horde) near other players, then open the History tab. Tick it again.
- **Expect:** No new sightings in the city while it is off; new ones once it is back on.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-4

- **Do:** Capture > Never record: type the zone you are in and press Enter, then press *Add current zone*; then press *Remove* on the entry.
- **Expect:** Enter adds the zone once; *Add current zone* says it is already on the list; while it is listed no sighting is recorded in that zone; *Remove* takes it off and recording resumes.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-5

- **Do:** Add a zone to Never record and set *Sighting cooldown* to 600, then press the Capture page's **Defaults**; press No, then press it again and press Yes.
- **Expect:** The first press asks, naming the Never record list; No changes nothing; Yes empties the list and puts the cooldown back to 3600.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-6

- **Do:** Search > General: untick *Replace /who output* and type `/who 60`; tick it again and type `/who 60`. Then untick *Open beside the Who list* and open Blizzard's Who list by hand.
- **Expect:** Off, Blizzard's own /who runs (its list or its chat lines); on, the search runs in Better Who. With *Open beside the Who list* off, Better Who does not open beside the Who list.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-7

- **Do:** Search > General: set *Reply timeout* to 2, then press Search twice quickly so the server throttles the second query.
- **Expect:** About 2 seconds after the throttled query the chat says no reply came and Continue is offered again. Set it back to 5.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-8

- **Do:** Card > Gear: untick *Inspect automatically*, target another player out of combat and open their card; then press the card's Inspect. Untick Capture > *Record in the open world* and look at the Gear tab again.
- **Expect:** No automatic inspect while it is off (the Gear section stays as it was), but the card's Inspect still fills it. *Re-inspect delay* is grayed while Inspect automatically is off, and both are grayed while Record in the open world is off.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-9

- **Do:** Hooks > Popup card: untick each row in turn and try its way in (shift-click a name in chat; right-click a name in chat; right-click your target's frame; on Retail, list a group and look at an applicant).
- **Expect:** Each way in stops while its row is off (no popup card, no Better Who menu entry, no look-up button) and comes back when it is ticked, with no `/reload`.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-10

- **Do:** Recruit > Message: type `Hey {name}, want a guild?` and press Enter, then press Whisper on a player in the Guilds tab's No guild view. Clear the message and press Whisper again.
- **Expect:** The chat box opens with your text, the player's name in place of `{name}`, unsent; with the message empty it types the default.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-11

- **Do:** Data > History: drag *Keep sightings for* from 30 to 7 and press No; drag it to 7 again and press Yes. Drag it back to 30.
- **Expect:** A shorter value asks first, naming the row and the value; No puts 30 back; Yes keeps 7 and the History tab loses sightings older than a week within a few seconds. Raising it back asks nothing.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-12

- **Do:** Data > History: read the readout under the three rows, then press *Purge history…*, press No, press it again and press Yes (out of combat). Try the button once in combat.
- **Expect:** The readout shows people, sightings and the database size. No changes nothing; Yes empties the History tab, the readout drops to the people with a note or a tag, and their notes and tags are still on their cards. In combat the panel's combat lock refuses the press and nothing is purged.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-13

- **Do:** Data > History: set *Keep sightings for* to 90 (press Yes if asked), then press the Data page's **Defaults**; press No, then press it again and press Yes. Then set *Keep people for* to 30 (Yes) and press **Defaults** again.
- **Expect:** The first press asks, saying history past the default limits is deleted; No changes nothing; Yes puts the three rows back to 30, 365 and 50 and sightings older than 30 days leave the History tab within a few seconds. The last press only raises *Keep people for*, so it asks nothing and puts 365 back.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-14

- **Do:** On one character, set Data > *Keep sightings for* to 45. Log in on another character (or switch profile in Profiles) and open Data > History. Then press Profiles' reset and look again.
- **Expect:** Both characters and both profiles show 45: the retention is shared by every character, and a profile reset leaves it at 45. Each row's tooltip says it is shared by every character. After the update from an older build, the rows show the longest value any of your profiles had.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Test mode

### TEST-1

- **Do:** `/bwho test`, then `/bwho test`.
- **Expect:** The window opens with the amber test strip under its title bar, then closes with test mode off.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### TEST-2

- **Do:** Turn test mode on, enter combat.
- **Expect:** Test mode ends and the window it opened closes, with one chat line.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### TEST-3

- **Do:** Turn test mode on and visit every tab: Search, Saved, Guilds (and No guild), History, Insights. Click a few people.
- **Expect:** Each tab shows sample players (names starting Sample or Mock): a sample search, three saved searches (one pinned in the Filter menu, two with what changed), the guilds Sample Company, Mock Brigade and Sample Wardens, a recruit marked contacted, sightings with level-ups, filled Insights figures. A card shows Gear with real item tooltips, With you with a Deadmines run and its loot, a note and tags. "Seen by" shows Sampleself, never your character.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### TEST-4

- **Do:** In test mode, on a sample player's card press Whisper and Invite; in the No guild view press Whisper. Write a note on a sample player. Turn test mode off.
- **Expect:** Each action prints one line saying a sample player is not real, and nothing is sent. With test mode off the window shows your own history again, with no sample player and no note left behind.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### TEST-5

- **Do:** In test mode, target or mouse over a few real players (or run a real `/who`), then turn test mode off.
- **Expect:** Those players are in your history: what Better Who saw while test mode was on was still recorded.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### TEST-6

- **Do:** In a city, turn test mode on, then target a real guilded player you have never seen (or `/who` their
  name). Turn test mode off and open their card and the History tab.
- **Expect:** Their sighting shows the zone and the guild you saw them in, and "seen by" names your character,
  never a sample zone, guild or name, and never a blank zone.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Simulator

### SIM-1

- **Do:** `/bwho sim`.
- **Expect:** The sim panel opens listing the scenarios who, world and group; `/bwho sim stop` says nothing is running.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SIM-2

- **Do:** Tick Sim mode in Master controls, then untick it.
- **Expect:** The sim panel opens and closes.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SIM-3

- **Do:** Solo, out of combat, outside: `/bwho sim start who` and let it play.
- **Expect:** The window opens with the cyan sim strip. The Search tab shows a search for every level, then Continue steps for the parts the planner split it into, and ends with sixty sample players. Nothing is sent to the server. `/bwho sim stop`: the Search tab is empty and the History tab shows only your own history.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SIM-4

- **Do:** `/bwho sim start world` and let it play; watch the History tab.
- **Expect:** The steps' details read 12 new, then 8 new and 6 deduped, then the target, the mouseover, one level-up (marked in History) and six in Ironforge. After `/bwho sim stop` none of them is in your history.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SIM-5

- **Do:** `/bwho sim start group` and let it play; open a member's card.
- **Expect:** Four members get a group entry named The Deadmines, the tank's card shows Gear after the inspect step, the healer and the mage each show one item looted, and every entry closes at the last step. After the stop none of it is in your history. Try Purge history… during the run: it refuses with one line.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SIM-6

- **Do:** Try `/bwho sim start world` in a group, in an instance, in combat and with test mode on; with a session running, try `/bwho test`.
- **Expect:** Each start refuses with its own line; test mode refuses while the session runs.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## State

### STATE-1

- **Do:** `/bwho disable`, then try `/bwho show` and the key binding; `/bwho enable`.
- **Expect:** Disabled: the window closes, each feature verb and the key refuse on one line. Enabled: everything works again.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Combat

### COMBAT-1

- **Do:** In combat, open the settings panel and press Reset all settings.
- **Expect:** The panel refuses with one gray notice and resets nothing.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Profile

### PROFILE-1

- **Do:** Create a second profile with a different scale, switch between the two.
- **Expect:** The window's scale follows each profile.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Capture

### CAPTURE-1

- **Do:** On each client, in the open world near other players: `/bwho diagnostics`, note the `capture` line, then target another player, mouse over a second and walk past a few with nameplates shown. `/bwho diagnostics` again.
- **Expect:** No Lua error. The `capture` line's `seen` and `new` have grown; targeting or mousing over the same player again inside the hour adds to `deduped`, not `new`; targeting a creature changes nothing.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### CAPTURE-2

- **Do:** On each client, join a group with at least one other player nearby, wait two seconds, `/bwho diagnostics`.
- **Expect:** No Lua error; `new` (or `deduped`) has grown by the members in sight.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### CAPTURE-3

- **Do:** Retail: enter a dungeon with a group, fight a few packs with nameplates shown, then `/bwho diagnostics`.
- **Expect:** No Lua error and no secret-value error at any point; `skipped` may grow (secret names inside the instance are skipped), and the window and the game stay smooth while many plates appear.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Groups

### GROUPS-1

- **Do:** On each client, join a group with two other players, wait two seconds, `/bwho diagnostics`; `/reload`, `/bwho diagnostics`; then have one member leave and, after a minute, leave the group yourself. `/bwho diagnostics` once more.
- **Expect:** No Lua error. The `groups` line's `open` is the number of other members after joining and again after the reload (the reload continues the same entries), drops by one when the member leaves, and reads 0 once you are alone. (The card's *Grouped N×* and With-you timeline show these entries once BW-CARD lands; probe P-INSTANCE.)
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### GROUPS-2

- **Do:** On each client, in a group, run a dungeon or kill a few creatures until another member loots an item, and loot one yourself. `/bwho diagnostics`. Retail: also inside a dungeon, with secret values in play.
- **Expect:** No Lua error and no secret-value error. The `groups` line's `lootLines` has grown, and `loot` grew by the other members' items only: your own loot is never counted (probe P-LOOT).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Inspect

### INSPECT-1

- **Do:** On each client, out of combat, target another player in range, wait five seconds, `/bwho diagnostics`; target a second player, then the first again at once; `/bwho diagnostics`. Join a group of three or more, wait ten seconds, `/bwho diagnostics`.
- **Expect:** No Lua error. The `inspect` line's `sent` and `stored` grow by one for the first target (probe P-INSPECT), by one more for the second, and not for the first again (an hour has not passed). In the group, `sent` grows by one per member in range, at least two seconds apart, and `queued` reads 0 once they are done. Retail: the inspect stores talents; WoW Forever stores none (probe P-TALENTS).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### INSPECT-2

- **Do:** On Retail, target a player and start a fight before the inspect is sent (or target one in combat); `/bwho diagnostics` in combat and again after it. Then open Blizzard's inspect window on a player (right-click > Inspect) and target another player while it is open.
- **Expect:** No Lua error and no secret-value error. Nothing is sent in combat (`sent` does not grow until combat ends, and an automatic request made in combat is not sent at all). With Blizzard's inspect window open, Better Who sends nothing and the window keeps its player; the player it shows is stored too (`stored` grows).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## /who hooks

### WHOHOOK-1

- **Do:** On each client, with *Replace /who output* on (the default), type `/who 1-10`, then `/who` alone, then `/who n-"<a name you can see>"`.
- **Expect:** No Lua error. Each line opens Better Who; Blizzard's Who list does not open (Retail: the Social window; WoW Forever: the Looking For Group window) and no `/who` result line or "players total" line prints in chat (probes P-WHO4, P-WHO9). `/who` alone searches your zone and the levels around yours. `/bwho diagnostics` shows the people found recorded (the capture counters grow).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WHOHOOK-2

- **Do:** On each client, untick Search > General > *Replace /who output*, then type `/who 1-10`. Tick it again afterwards.
- **Expect:** No Lua error. The `/who` goes to the game as without Better Who: its Who list opens with the results (or a small reply prints in chat), and Better Who opens beside the list (WHOHOOK-3). The results are still recorded. Then type a bare `/who`: the Who list opens with the default search (your zone and the levels around yours). With `/console taintLog 1` on, `Logs\taint.log` names no BetterWho line for either.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WHOHOOK-3

- **Do:** On each client, with Better Who closed, open Blizzard's Who list by hand (Retail: Social > Who; WoW Forever: the Looking For Group window's Who tab) and search there; drag Better Who somewhere, close both, reopen Better Who with `/bwho show`. Then open the Who list again with Better Who already open.
- **Expect:** No Lua error. Better Who opens docked to the right of the Who list's window; the list fills with its own search, and the people it finds are recorded. After the drag Better Who reopens where it was dropped; with Better Who already open, opening the list does not move it. `/console taintLog 1` and a `/reload` leave no BetterWho line in `Logs\taint.log` (probe P-WHO9).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WHOHOOK-4

- **Do:** On each client, run a search in Better Who and let it finish. Turn *Replace /who output* off (Search > General), close Better Who and type `/who 1-5`. Then open Blizzard's Who list by hand and search there.
- **Expect:** After Better Who's search, the typed `/who` behaves as it does with no addon: its result lines print in chat (or Blizzard's own window opens, as the client does without Better Who); Better Who's search no longer routes it to the list (BetterWho#1). The Who list opened by hand still fills with its own search.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Popup card

### POPUP-1

- **Do:** On each client, shift-click in chat the name of a player Better Who has seen (inspect them first on Retail so an item level is stored, and give them a note on their full card).
- **Expect:** No Lua error. A small "Better Who" window opens beside the cursor, with settings and close in its title bar and no lock or minimize. It shows the player's name in their class color, the level, race and class line, the guild, the tags, "Item level" with how long ago it was read, "First seen", the note, and **Open in Better Who ▸**. It matches the popup in the approved card mockup.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### POPUP-2

- **Do:** On each client, shift-click the name of someone you have never seen who is now offline (a name in an old chat line). Then shift-click an online player you have never seen.
- **Expect:** No Lua error. For the offline stranger the popup opens at once with their name and "No /who result; never seen", no item level or first seen, and **Open in Better Who ▸**. For the online stranger it opens the same way and fills in the level, race, class and guild within a second or two, when the game's `/who` reply arrives, without being reopened.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### POPUP-3

- **Do:** On each client, open a popup, drag it by its title bar, then shift-click a second name. Click **Open in Better Who ▸**. Open a popup again and press Escape. Open one more and click its settings mark.
- **Expect:** No Lua error. The second name takes over the same popup where it was dragged to (one popup on screen). Open in Better Who closes the popup and opens the Better Who window on that player's full card. Escape closes the popup. The settings mark opens Better Who's settings panel. A popup closed and reopened opens beside the cursor again.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Popup hooks

### HOOKS-1

- **Do:** On each client, with the chat edit box closed, shift-click a player's name in chat (someone you have seen, then someone offline you have never seen). Then open the edit box (press Enter) and shift-click a name again.
- **Expect:** No Lua error. With the edit box closed each click opens the popup card, and only the game's own `/who` for that name is sent (one "1 player total" at most, never two; probe P-SHIFT). For an online player, `/bwho diagnostics` afterwards shows the capture count up by one whether the reply printed in chat or filled the Who list (try once with Blizzard's Who list closed since login, once after opening and closing it). With the edit box open the name goes into the edit box and Better Who stays shut.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### HOOKS-2

- **Do:** On each client, right-click: a player's name in chat, a guild member's name in guild chat, your target (a player in range), a party member's frame, a raid member's frame, an enemy player, an NPC target and your own frame.
- **Expect:** No Lua error. Every menu on another player ends with a divider and a **Better Who** entry that opens the popup card; on an inspectable unit `/bwho diagnostics` then shows the inspect counters grow. The NPC's menu and your own carry no entry (probe P-MENU2).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### HOOKS-3

- **Do:** On Retail, list a group in the Group Finder and wait for applicants; hover, then click the magnifier beside an applicant's name. On WoW Forever, open the group finder's applicant list if it has one.
- **Expect:** No Lua error. Retail: each applicant member shows the magnifier, its tooltip says "Look up in Better Who", and a click opens the popup card for that member. WoW Forever: no button (owner).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### HOOKS-4

- **Do:** On each client, untick the four rows of Hooks > Popup card (on WoW Forever there are three), then repeat HOOKS-1..3. Tick them again afterwards. Finally `/console taintLog 1`, `/reload`, use each hook once, open and close the Group Finder and a few unit menus, and read `Logs\taint.log`.
- **Expect:** No Lua error. With the switches off, shift-click behaves as without Better Who, the menus carry no entry and the applicant rows no button. With them back on, the taint log names no BetterWho line.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Diagnostics

### DIAG-1

- **Do:** `/bwho diagnostics`.
- **Expect:** The debug console opens on the report: identity, settings, state, integrations, skin, rejected; no section says it raised.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### DIAG-2

- **Do:** `/bwho perf`, start a capture, `/bwho show`, `/bwho perf finish`.
- **Expect:** During the capture `/bwho show` answers "Not available during a performance capture."; the report lists `windowRender` once the window is opened outside it.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Degraded

### DEGRADED-1

- **Do:** Rename `libs/LibKa0s` and log in.
- **Expect:** One chat line says LibKa0s did not load; `/bwho show` still opens a plain window; `/bwho enable` and `/bwho disable` still answer. Put the folder back.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).
