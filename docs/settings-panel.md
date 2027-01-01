# Settings panel — Ka0s Better Who

| Page | Covers |
|---|---|
| Ka0s Better Who (landing) | The logo, the tagline and the slash commands |
| General | Master controls, the window fade, the skin and the key bindings |
| Capture | Where sightings are recorded: the two Record switches, who counts in capital cities, the sighting cooldown, the never-record zones |
| Search | The typed `/who` (*Replace /who output*, *Open beside the Who list*) and the search's reply timeout |
| Card | How the full card opens (shift-click, the two menu entries, Retail's applicant button), and what an inspect reads for the cards: gear, talents, PvP figures and statistics |
| Party Summary | The summary of a finished group: whether and how it opens, which groups it asks about, and the role tags |
| Tooltip | What the game's unit tooltip adds about a player: when it shows, and which lines |
| Recruit | The recruit message the Guilds tab's Whisper types |
| Data | The retention, who is never deleted, the storage readout, *Clean up capital nameplates…* and *Purge history…* |
| Profiles | AceDB profiles |

## The tree

- **Ka0s Better Who**: the landing page (options-ui-§5).
- **General**
  - *Master controls*: Enable Ka0s Better Who, Master scale, Master opacity, Lock frame, Minimap button, Test mode,
    Sim mode, Debug console; then Reset position (the window, the full card, the party summary and its small notice) and Reset all settings.
    Master scale and Master opacity reach every window of the addon that is open, and the party summary's small notice, at
    once (`NS.ApplyDisplay`): a window that was dragged keeps its place as it grows.
  - *Window*: Fade windows and displays, Fade-in duration (s), Fade-out duration (s) (options-ui-§24), Tool window scale (`general.toolScale`, 0.5
    to 2, step 0.05, 1; LibKa0s#167): the size of the debug console, the copy window, the export dialog, the
    simulation panel, the perf panel and the skin picker. Separate from *Master scale*, which is this addon's own
    windows'. Its tooltip is composed from the windows `settings/General.lua`'s `TOOL_SCALE` names
    (LibKa0s#179): "Scales this addon's debug console, copy, export, simulator, performance and skin picker
    windows. Separate from Master scale."
  - *Skin*: the Appearance tab (source, skin, scope, font, texture, outline).
  - *Keybindings*: Toggle Better Who window, Look up your target (`NS.BINDINGS`, `modules/Window.lua`).
- **Capture** (`settings/PageRows.lua`, `settings/Pages.lua`)
  - *General*: Record from /who (`capture.who`), Record in the open world (`capture.world`), In
    capital cities (`capture.cities`, a dropdown: Everyone `all`, Everyone but nameplates `skipPlates`,
    Only players you look up `lookups`, the default; grayed while Record in the open world is off), Sighting cooldown (seconds) (`capture.cooldown`, 300 to 86400,
    step 300).
  - *Never record*: a host tab over `capture.zones`: the add box (Enter or its Okay button adds a typed
    zone; a repeat is refused), Add current
    zone, then one line per zone with Remove. The writer is `NS.PageRows.AddZone`, `AddCurrentZone` and
    `RemoveZone`, each storing a fresh list through `NS.SetByPath`.
  - **Defaults** asks first (`BETTERWHO_CAPTURE_DEFAULTS`), because it empties the zone list
    (options-ui-§13); the press and the accept both refuse in combat.
- **Search**
  - *General*: Replace /who output (`hooks.who`), Open beside the Who list (`hooks.whoFrame`), Reply
    timeout (seconds) (`search.replyTimeout`, 2 to 30). The two switches call `NS.WhoHook.Sync`.
- **Card**
  - *Opening the card*: Shift-click a name in chat (`hooks.shiftClick`), Show Better Who on chat name menus
    (`hooks.chatMenu`), Show Better Who on unit menus (`hooks.unitMenu`), Show the applicant look-up
    button (`hooks.applicant`, Retail only: the row carries `clients = { "retail" }`). Each calls
    `NS.Hooks.Sync`. A page of their own, *Hooks*, until the settings review of 2026-12-30; the paths are the same.
  - *Inspecting*: Inspect automatically (`capture.inspect`, grayed while Record in the open world is off),
    Inspect nearby players (`capture.inspectNearby`, grayed while Inspect automatically or Record in the
    open world is off), Read statistics when inspecting (`capture.statistics`, grayed the same way), Re-inspect delay (seconds) (`capture.reinspect`, 300 to 86400, step 300, grayed while Inspect
    automatically or Record in the open world is off).
- **Party Summary** (`party.*`; read when a group ends, so no row calls anything). Every row but the first is
  grayed while *Show the party summary* is off.
  - *General*
    - *When a group ends*: Show the party summary (`party.enabled`), Show as (`party.show`, a dropdown: Window
      `window`, Small notice `notice`, which can be dragged and keeps its place).
    - *For these groups*: Dungeons (`party.dungeon`), Raids (`party.raid`), Open-world parties
      (`party.world`), Battlegrounds (`party.battleground`), Shortest group (minutes, 0 = any)
      (`party.minMinutes`, 0 to 30, step 1).
    - *Tags*: Tag Tank, Healer and DPS (`party.roleTags`). The tags are written when a summary is asked for, so
      it grays with the rest.
- **Tooltip** (`tooltip.*`). Every row but the first is grayed while *Show in unit tooltips* is off, and each
  calls `NS.UnitTip.ApplySettings`.
  - *General*
    - *When to show*: Show in unit tooltips (`tooltip.enabled`), Show in combat (`tooltip.combat`), Only
      while holding (`tooltip.modifier`, a dropdown: No key `none`, Shift `shift`, Ctrl `ctrl`, Alt `alt`).
    - *What the tooltip shows*: Show rating (`tooltip.rating`), then the list of lines under the headings General, PvE, PvP and Social
      (`settings/TipLinesPage.lua`), the control of `tooltip.order` and `tooltip.when`: a row a line with a handle to drag it
      by within its section, its name, a few words on what it is, and Always, With Shift or Never. A line set to Never is dimmed, and the whole
      list while *Show in unit tooltips* is off. WoW Forever does not list Raider.IO. The list is LibKa0s-Widgets-1.0's
      `ReorderPool` (`NS.MakeReorderPool`), its rows made once a session.
- **Recruit**
  - *Message*: Recruit message (`recruit.message`, at full width: Enter or its Okay button stores it).
- **Data**
  - *History*, every row account-wide, as its tooltip opens. *How long to keep*: Keep sightings for (days)
    (`global.retention.sightingsDays`, 1 to 365), Maximum sightings per person (`global.retention.perPerson`, 5 to 500,
    step 5), Keep people for (days) (`global.retention.peopleDays`, 30 to 1825, step 5). *Never delete*, a rule a row
    (`global.retention.keep.*`): Grouped with you with Groups it takes (`grouped`, `groupedMin`, 1 to 50), In contact with
    you (`contact`), In your guild (`guild`), Inspected (`inspected`), Seen often with Times seen it takes (`often`,
    `oftenMin`, 2 to 200), each number gray while its rule is off; then how many people are kept, counted in slices as the page
    shows and again after a rule changes, never at a redraw. *Stored history*: a note saying what the clean-up does (a `note` row, so a
    row declares the heading), the storage readout (people, sightings, the database size; read when the tab
    draws and after a purge or a clean-up), **Clean up capital nameplates…** and
    **Purge history…** last (options-ui-§21). The clean-up counts first, says so when there is nothing to clean,
    else asks with the numbers (`BETTERWHO_CLEAN_PLATES`), and prints what it removed; the press and the accept
    refuse in combat, in test mode, in a simulation and while one is still working. A row change that lowers a
    retention asks first (`BETTERWHO_SHORTEN`): Yes starts the chunked prune, No or Escape writes the
    last confirmed value back. A rule turned off, or a minimum raised, goes the same way with a question of its own
    (`BETTERWHO_KEEP_LESS`), which says how many players the next prune would delete for it; the old rule holds while they are
    counted, and with none it asks nothing. No is also the answer of a question about another limit, a Yes in combat, turning the addon off
    and a logout or `/reload`; until the answer, `NS.Store` keeps to the confirmed value (`Store.HoldLimit`). The page's **Defaults** asks first (`BETTERWHO_DATA_DEFAULTS`) when it
    would lower a retention or keep fewer players, and refuses in combat on the press and the accept; one that only raises
    or keeps them resets at once. Reset all settings asks its own confirmation. Either bulk write then
    starts the prune. Purge history… confirms (`BETTERWHO_PURGE`), takes the recent searches too, keeps ratings, notes, tags, the *Always keep* mark and saved searches, and refuses in combat on the press and the accept. Its box, not ticked each time it opens, deletes the players it would keep too.
- **Profiles**: AceDBOptions.

## Builder's calls (BW-SETTINGS)

- Five of the spec's six pages (its Hooks page is Card's first tab now), and the two the party summary and the unit tooltip added (#6, #5), are sidebar pages, each with its own tab strip, so a player finds a subject by
  its page name.
- *Replace /who output* and *Open beside the Who list* sit on the Search page, beside the search's own
  reply timeout: both change what a typed `/who` does. The full card's four ways in open the Card page.
- Two knobs became settings in this item, each defaulting to the literal it replaced (options-ui-§26):
  *Reply timeout* (`NS.WhoRunner.TIMEOUT`, 5 seconds; the shift-click's wait, `NS.Hooks.REPLY_WINDOW`,
  stays the timeout plus 2) and *Re-inspect delay* (`NS.Inspect.TTL`, 3600 seconds). Both are cached
  on those fields by `NS.PageRows.ApplyCache` (options-ui-§29): the rows' onChange, `OnInitialize`
  and every profile event call it. The three switches a nearby inspect needs are cached beside them as one
  flag, `NS.Inspect.NEARBY_ON`, since every nameplate asks it. `ApplyCache` also calls
  `NS.UnitTip.ApplySettings`, so a profile event reaches the unit tooltip as a Tooltip row does.
- The two added pages' headings and rows follow the approved mockup
  (`docs/superpowers/specs/2026-12-26-party-summary-mockups.html`). Their sidebar name is *Party Summary*, with
  the capital options-ui-§21 asks of a page name.
- The retention is account-wide, like the history it prunes (the owner's ruling of 2026-12-25; it began in the
  profile, where the profile with the shortest value decided every prune). Its rows write `global.retention`,
  a profile reset or copy leaves them alone, and schema step 3 lifted the old profile values (the longest wins).
- The global cap and the people cap are not settings: they come from the perf scenarios (below; docs/performance.md). Nor is the
  budget of constants, which lowers both when the history would outgrow its file: past it the history would not load at all.

## Fixed by design

| Element | Where | Fixed value | Why | Re-open when | Ruled |
|---|---|---|---|---|---|
| The history's people cap | `modules/Store.lua` `Store.PEOPLE_CAP` | 30,000 people | The person-summary count the perf scenarios measure (BetterWho#3), so the roster, the people walk and the Guilds tally stay inside the budgets; whoever is kept stays over it | A perf scenario measures a larger safe count, or a player asks for a smaller one | 2026-12-25, BetterWho#3 (builder's call) |
| The history's global cap | `modules/Store.lua` `Store.GLOBAL_CAP` | 150,000 sightings | Set from the perf scenarios (spec §6.5, BW-PERF), so the database loads, prunes and renders inside the budgets; a higher player value would break them | BW-PERF measures a different safe cap, or a player asks for a smaller one | 2026-12-25, BW-SETTINGS (builder's call); kept by BW-PERF from the 150k scenarios, 2026-12-25 |
| The history's budget of constants | `modules/Store.lua` `Store.CONSTANT_BUDGET`, `Store.SIGHTINGS_FLOOR` | 200,000 constants, 10,000 sightings always left | Lua 5.1 loads no file with more than 262,143 ([schema.md](schema.md)); the rest is for the settings and for what a session adds | The client's Lua loses the limit, or the history is stored in fewer constants | 2026-12-30 (builder's call) |
| The prune's pace | `modules/Capture.lua` `PRUNE_DELAY`, `PRUNE_MS`, `PRUNE_STEP` | 10 seconds after login, 4 ms a slice, a slice a frame | A frame-budget value with no player meaning | The perf budgets change | 2026-12-25, BW-SETTINGS |
| The server's rows per `/who` reply | `modules/WhoRunner.lua` `Runner.CAP` | 50 | A client limit (P-WHO3) | The server changes its cap | 2026-12-25, BW-SETTINGS |
| The wait between two `/who` | `modules/WhoRunner.lua` `Runner.GAP` | 5 seconds | A server limit, measured in game: a `/who` 1 second after the last gets no reply, one 5 seconds after does ([forever-quirks.md](forever-quirks.md)) | The exact limit is measured (P-WHO10) | 2026-12-27, feedback round 4 |
| How long a guild list counts as fresh | `modules/WhoRunner.lua` `Runner.ROSTER_FRESH` | 10 seconds | A client limit: it asks the server for the list no sooner (P-ROSTER) | P-ROSTER answers otherwise | 2026-12-27, feedback round 4 (builder's call) |
| The chat's quiet time after a reply | `modules/WhoHook.lua` `Hook.GRACE` | 2 seconds | A value with no player meaning: it only covers a chat line that trails the reply | A player sees a stray `/who` line | 2026-12-25, BW-SETTINGS |
| The nearby pass's pacing | `modules/Inspect.lua` `NEARBY_SPACING`, `NEARBY_QUEUE`, `HONOR_WAIT` | 10 seconds, 8 players, 1.5 seconds | Client limits on inspect traffic shared with every addon; the pass must never be felt | The client relaxes its inspect throttle | 2026-12-26, UX redesign X1 |
| The nearby inspects kept | `modules/Store.lua` `Store.NEARBY_CAP` | 500 inspects | Keeps the saved file and its load small in a crowded city; anyone with a rating, a note, a tag of your own, a group with you or a fuller inspect is not counted | Players ask for more | 2026-12-26, UX redesign X1 |
| When a missing target or member is tried again | `modules/InspectWhen.lua` `SOON`, `LOOK_EVERY`, `LOOK_MAX`, `TARGET_LOOKS`, `MISSES` | 1 second, 10 seconds, 60 seconds, 10 looks, 5 inspects | Client limits on inspect traffic shared with every addon; a look costs a walk over the group | The client relaxes its inspect throttle | 2026-12-26 |
| The inspect queue's pacing | `modules/Inspect.lua` `SPACING`, `READY_TIMEOUT`, `READ_DELAY`, `QUEUE_CAP` | 2 seconds, 4 seconds, 0.2 seconds, 40 jobs | Client limits on inspect traffic shared with every addon | The client relaxes its inspect throttle | 2026-12-25, BW-SETTINGS |
| The statistics read's pacing | `modules/InspectStats.lua` `SPACING`, `READY_TIMEOUT`, `QUEUE_CAP`, `KEEP`, `RETRY`, `STEP` | 1 second, 5 seconds, 40 players, 5 minutes, 10 minutes, 40 figures a frame | The client has one comparison, shared with its own window and every addon; the read must never be felt | The client relaxes it | 2026-12-26, feedback 2 (builder's call) |
| The talents read a frame | `modules/Talents.lua` | 40 nodes | A frame-budget value with no player meaning | The perf budgets change | 2026-12-26, feedback 2 (builder's call) |
| The statistics read, and which stand on the cards | `defaults/Statistics.lua`, `modules/Statistics.lua` | this client's list; gold, quests, total kills and creatures killed in Statistics, the skills in Professions, the boss kills in PvE, the battlegrounds and the honorable kills in PvP | A chosen list; the window has all of it, and WoW Forever's reputation, gear, collection, duels and single battlegrounds are in the window alone | A player asks for another statistic | 2026-12-26, feedback 2 |
| Interactions shown on the cards | `modules/CardData.lua` `INTERACTION_ROWS` | 3 | Complex window geometry (options-ui-§25); See all has the rest | The cards gain a compact mode | 2026-12-26, feedback 2 |
| The window's least size | `core/Constants.lua` `C.WINDOW` | 1200 x 660 | Below it the columns and a card no longer fit side by side; a smaller screen still wins | The window gains a compact mode | 2026-12-26, feedback 2 |
| Group entries per person | `modules/Store.lua` `GROUPS_CAP` | 50 groups | A storage bound with no player meaning | A player asks for a longer Interactions list | 2026-12-25, BW-SETTINGS |
| Contacts per person, and what is one contact | `modules/StoreContacts.lua` `CONTACTS_CAP`, `CONTACT_BURST` | 50; the next whisper within 5 minutes is the same talk | A storage bound with no player meaning | A player asks for a longer Interactions list | 2026-12-26, feedback 3 (builder's call) |
| Names listed in a saved search's change line | `modules/Saved.lua` `S.NAMES_SHOWN` | 8 | Complex window geometry (options-ui-§25): the tooltips of a saved search's three figures | A player asks for more names | 2026-12-25, BW-SETTINGS |
| Recent searches kept | `modules/Saved.lua` `S.RECENT_CAP` | 10 | A short list beside the saved ones; what matters is saved | A player asks for more | 2026-12-26, UX redesign |
| *My level*'s span in the Build window | `modules/SearchBuilder.lua` `B.MY_LEVEL` | 5 levels either side | A starting point; both level boxes can be typed over | A player asks for another span | 2026-12-26, UX redesign (builder's call) |
| When a filter menu opens by letter | `modules/LetterMenu.lua` `FLAT`, `SHARE`, `MAX_ROWS` | past 20 names, 12 sharing a group, 30 rows a level | Complex window geometry (options-ui-§25): the popup menu does not scroll | The library's menu scrolls | 2026-12-26, UX redesign |
| When a group counts as done | `modules/PartyRun.lua` `RETURN`, `SETTLE`, `STALE` | a minute outside the instance, 3 seconds alone, 10 minutes since a logout | They tell a corpse run, an empty roster between two real ones and a reconnect from the end; no player meaning | A summary opens too early, or not at all | 2026-12-26, BetterWho#6 (builder's call) |
| How long the notice stays | `modules/PartySummary.lua` `NOTICE_SECS` | 15 seconds, held while the pointer is on it | `/bwho party` opens the summary later | A player asks for longer | 2026-12-26, BetterWho#6 (builder's call) |
| The party summary's size | `core/Constants.lua` `C.SUMMARY` | 780 wide, 4 rows in view | Complex window geometry (options-ui-§25); the rest scrolls | Players ask for more rows at once | 2026-12-26, BetterWho#6 |
| What counts as this encounter in the unit tooltip | `modules/StoreEncounter.lua` `Store.ENCOUNTER` | 5 minutes without a sighting end it | Keeps *Last seen* from saying "now" about the player under the mouse | A player finds the line missing or wrong | 2026-12-26, BetterWho#5 (builder's call) |
| The tooltip's lines kept, and the note's length | `modules/UnitTip.lua` `CACHE_S`, `CACHE_MAX`, `NOTE_MAX` | 60 seconds, 200 people, 60 letters | Frame-budget values; a longer note is on the card | The perf budgets change, or a player asks for more of the note | 2026-12-26, BetterWho#5 (builder's call) |
| The window's internal geometry | `modules/SplitPane.lua`, the tab files' column widths and row heights | as drawn | Complex window geometry (options-ui-§25) | The window gains a compact mode | 2026-12-25, BW-SETTINGS |
| Strength of a wash, a star not given, an unlearned talent | `core/UI.lua`, `core/Stars.lua`, `modules/TalentWindow.lua`, `modules/SearchStart.lua`, `modules/ModelView.lua` | 16% to 50% of the skin's color | The color is the skin's; the share only tells a state apart, and a wrong one would hide it | A player cannot tell the states apart in one of the skins | 2026-12-31, settings/2026-12-30 |
| The full card's width | `core/Constants.lua` `C.POPUP` | 400, or 560 in two columns | Complex window geometry (options-ui-§25); *Master scale* sizes the whole card | The card gains a compact mode | 2026-12-31, settings/2026-12-30 |
| Where the full card opens | `modules/Popup.lua` | The center of the screen for each person | A card is a quick look that comes up when a name is clicked, so it opens where the eyes are; a drop holds while that person is shown | A player asks for it to stay where it was dropped | 2026-12-31, settings/2026-12-30 |
| Size of the windows over the cards, and of Build | `modules/GearWindow.lua`, `modules/StatsWindow.lua`, `modules/TalentWindow.lua`, `modules/Interactions.lua`, `modules/Whereabouts.lua`, `C.BUILDER` | 720 x 596, 1060 x 640, 760 x 480, 720 x 420, 720 x 420, 440 wide | Complex window geometry (options-ui-§25): each is laid out for its size, and *Master scale* sizes it | One of them gains a list that needs more room | 2026-12-31, settings/2026-12-30 |
| Star and icon size in the unit tooltip | `modules/UnitTip.lua` `STAR_SIZE`, `ICON_SIZE` | 12 and 14 px | Tooltip geometry (options-ui-§25): they fit the game's own line height | The game lets a tooltip's text size be set | 2026-12-31, settings/2026-12-30 |
| The summary waits for the end of a fight or a death | `modules/PartySummary.lua` | Always | A window that takes clicks and typing would come up over a fight | A player asks to see it during a fight | 2026-12-31, settings/2026-12-30 |
| What *active*, *joined lately*, *usual zones* and *mostly at weekends* mean for a guild | `modules/Guilds.lua` | 7 days, 30 days, 3 zones, 40% of sightings | They define the words on the Guilds tab; with another number the same word would mean something else for each player | A player finds one of them misleading | 2026-12-31, settings/2026-12-30 |
| Rows in the Insights lists, and the days of the new players chart | `modules/Insights.lua` `TOP_N`, `GROUP_N`, `DAYS` | 8, 10 and 14 days | Complex window geometry (options-ui-§25); the History tab lists everyone | A player asks for longer lists | 2026-12-31, settings/2026-12-30 |
| Zones under *Often in* | `modules/CardData.lua` `USUAL_ZONES` | 3 | Complex window geometry (options-ui-§25): one line of a card; See all has every place | The card gains room | 2026-12-31, settings/2026-12-30 |
| Saved searches in view, names suggested, names kept for a change since the last run | `modules/SearchStart.lua` `SAVED_ROWS`, `modules/SearchBuilder.lua` `SUGGESTIONS`, `modules/Saved.lua` `DELTA_CAP` | 10, 8, 50 | The first two are window geometry, and the table scrolls; the third is a storage bound, and the count stays whole | A player asks for more | 2026-12-31, settings/2026-12-30 |
| Reading your own character | `modules/Self.lua` `DELAY`, `SPACING`, `STEP` | 2 seconds after an event, 10 seconds between reads, 40 figures a frame | Frame-budget values with no player meaning | The perf budgets change | 2026-12-31, settings/2026-12-30 |
| The short waits before a burst of events or an open list is handled | `modules/Groups.lua`, `modules/GuildsTab.lua`, `modules/HistoryTab.lua`, `modules/InsightsTab.lua`, `modules/ScanBar.lua`, `modules/StoreKeep.lua`, `modules/StoreSides.lua` | 1 to 15 seconds | Frame-budget values with no player meaning | A list is seen to lag behind | 2026-12-31, settings/2026-12-30 |
| How long a tag just added is green, and how strongly | `modules/Drafts.lua` `D.NEW_SECS`, `modules/CardView.lua` `FLASH_TINT` | 2 seconds, 25% of the skin's color | It only shows that the tag was saved, and it ends before the next one is typed | A player misses it, or finds it in the way | 2026-12-31, settings/2026-12-31 |
| What the color of an item level goes by, on the cards and in the gear window | `modules/PersonFacts.lua` `PF.MIN_RANKED`, `BANDS` | White until 20 players of that level were inspected; then gray, white from 10%, green from 35%, yellow from 60%, orange from 80%, red from 95% | They define what each color says; with fewer players or other limits the same color would mean something else | A player finds a color misleading, or stays on white for too long | 2027-01-01, settings/2026-12-31-2 |
| Bosses named in the tooltip of a kill count, and parts of a search named in one line | `modules/Statistics.lua` `TOP_BOSSES`, `modules/WhoQuery.lua` `PARTS_SHOWN` | 5 and 3 | Tooltip and window geometry (options-ui-§25); the statistics window has every boss | A player asks for more names | 2027-01-01, settings/2026-12-31-2 |

The owner approved this register with the settings review of 2026-12-30 (`docs/settings/2026-12-30/`), on 2026-12-31.
