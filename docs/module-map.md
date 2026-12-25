# Module map — Ka0s Better Who

Every non-vendored file, in TOC load order (`BetterWho.toc`). The folder order is `libs` → `locales` →
`core` → `defaults` → `modules` → `settings` (layout-§1).

| File | Responsibility |
|---|---|
| `locales/enUS.lua` | `NS.L` and its key-on-miss fallback; every routed string |
| `core/Namespace.lua` | Version, chat prefix, `NS.Print`'s early form, the LibKa0s-missing line |
| `core/Compat.lua` | The client questions, the name readers, the world reads (combat, instance, group), the secret guard and the probed seams: `/who` (and Blizzard's `/who` surfaces: the typed handler, the Who list's frames, the chat filter), inspect, menus, classes, races, the level cap, the sighting reads (a player unit, the zone, the group's units), the instance's name and difficulty, the loot lines' GlobalStrings and the inspect reads (range, send, release, the hook, links, item level, spec, talents) |
| `core/SimSetup.lua` | The simulator seam over `NS.Compat` and its guarded members (the outward ones), the Sim mode pair, the sample people |
| `core/MediaSetup.lua` | `NS.Icon` and `NS.MediaFont` over LibKa0s-Media-1.0 |
| `core/Constants.lua` | Brand, fonts, logo paths, the layers table, the window's geometry |
| `core/State.lua` | Session-only state: the debug flag and test mode |
| `core/EnvSetup.lua` | LibKa0s-Env-1.0: the client's metadata reads |
| `core/CoreSetup.lua` | LibKa0s-Core-1.0: printers, table helpers, `NS.Util` |
| `core/SkinSetup.lua` | The skin owner: the stored choice, the picker, the `skin` verb |
| `core/Bus.lua` | `NS.MSG` (strict) and the bus targets |
| `core/WidgetsSetup.lua` | LibKa0s-Widgets-1.0: fades, the footer, the search box, the context menu |
| `core/PoolSetup.lua` | LibKa0s-Pool-1.0 |
| `core/Tip.lua` | `NS.Tip.Attach(frame, text, title, place)`, every control's tooltip over LibKa0s-Tooltip-1.0 (the client's own without it), and `Read` for the suites |
| `core/UI.lua` | `NS.UI`: `Button` (plain, primary, or toned good or bad while it can be pressed), `Checkbox` (a box and its label, no backdrop) and `PickText` (an empty pane's centered line) |
| `core/ChartsSetup.lua` | `NS.Charts` (LibKa0s-Charts-1.0) and `NS.ChartsHost()`, the Insights tab's chart host: the skin owner, the pool, the tooltip's window group, the relayout on a skin switch |
| `core/LifecycleSetup.lua` | LibKa0s-Lifecycle-1.0: the holds (`disabled`, `perf`) |
| `core/PerfSetup.lua` | LibKa0s-Perf-1.0: the `windowRender` bucket, `/bwho perf` |
| `core/DebugLogSetup.lua` | LibKa0s-DebugLog-1.0: the console and `/bwho diagnostics` |
| `core/BetterWho.lua` | The AceAddon: `OnInitialize`, `OnEnable`, the stand-down and stand-up, test mode |
| `core/Database.lua` | AceDB and the migration runner (`SCHEMA_VERSION` 4) |
| `core/LauncherSetup.lua` | LibKa0s-Launcher-1.0: the broker object and the minimap button |
| `defaults/Profile.lua` | The defaults tree, the only place a default is written |
| `defaults/Capitals.lua` | `NS.CAPITALS`, the capital cities per client (data, for *Record in capital cities*) |
| `modules/Store.lua` | `NS.Store`, the history store: the person key, the record and its cooldown, the lifetime Times seen (`SeenCount`), the player's own characters' classes (`CharClass`), notes and tags, the group entries' writes, the inspect cache's write, prune and the caps, forget, purge, the packed encoding, the walks (`Walker` over the sightings, its `Process` sharing a step with the caller's work and an optional row reuse, `PeopleWalker` over the summaries, `StatsWalker` the size in steps; `Stats` the same in one call), all over the roster (a runtime key list, `Warm` at load, `RosterStats`, compacted by the prune); `Attach` swaps the root (the suites, the perf scenarios, a simulation) and `Overlay` lays test mode's sample root over it, the capture engine writing past it |
| `modules/Capture.lua` | `NS.Capture`, the sighting sources: the five unit events, `FromWho` for the `/who` runner, the exclusions, the after-login prune, the counters |
| `modules/Groups.lua` | `NS.Groups`, groups with you: the entries a roster pass opens and closes, the instance they went into, the loot other members received (`CHAT_MSG_LOOT`), `For` and `Count` for the card |
| `modules/Inspect.lua` | `NS.Inspect`, the inspect cache: automatic inspects of the target and group members out of combat, the card's manual one, the throttled one-at-a-time queue, the read with its bounded retries for items not loaded yet and each gear slot's state (`GEAR_SLOTS`), stored on the person through `NS.Store.SetInspect` |
| `modules/WhoQuery.lua` | `NS.WhoQuery` and `NS.WhoPlanner`, pure: the `/who` text read into a spec and written back, and the split planner past the 50 cap (bisect the levels, then class, then race, then the floor) |
| `modules/WhoRunner.lua` | `NS.WhoRunner`, the `/who` search: one query per click (Start, Continue, Stop), the reply merged by person key and recorded through `NS.Capture.FromWho`, the planner's parts queued, the reply timeout, the three `WHO_*` messages, test mode's sample search laid over the results (`Preview`) |
| `modules/WhoHook.lua` | `NS.WhoHook`, the `/who` hooks: the typed `/who` run in Better Who (*Replace /who output*), Blizzard's Who list kept off `WHO_LIST_UPDATE` while it is shut, the chat's `/who` lines quiet around a search, and Better Who docked beside the Who list opened by hand ([taint.md](taint.md)) |
| `modules/Hooks.lua` | `NS.Hooks`, the popup card's ways in: a shift-clicked player name in chat (a `SetItemRef` post-hook), the **Better Who** entry on the chat-name and unit-frame player menus (`Menu.ModifyMenu`, with a manual inspect of an inspectable unit), and Retail's look-up button on each Group Finder applicant row ([taint.md](taint.md)) |
| `modules/SplitPane.lua` | `NS.SplitPane`, the window's two panes: the list on the left, the card on the right, `SplitPane.Widths` (the card's fixed width, shrunk first in a narrow window), `SetWide` (the left pane alone, across the window) |
| `modules/MainWindow.lua` | `NS.MainWindow`, the window's body: the tab strip (Search · Saved · Guilds · History · Insights), one list pane per tab, the card host and the tabs' detail views on the right, the tab and card registries (a `wide` tab has no right pane), the footer's status line from the active tab, the remembered tab, and the openers `Open(tab)`, `ShowCard(key)` and `Toggle()` |
| `modules/SearchTab.lua` | `NS.SearchTab`, the Search tab: the search box (the full `/who` syntax), Search, the Filter and Group by menus, the progress line with Continue and Stop, the sortable results list (Name, Lvl, Race, Class, Guild, Zone, Known; virtualized), the footer's count; the pure view (filter, sort, group) over `NS.WhoRunner.Results` |
| `modules/CardData.lua` | `NS.CardData`, the character card's model, pure over the store: `Build(key)` answers the verdict strip (name, realm, the identity line, the guild, the tags: Grouped N×, M+ score, New to you, the player's own) and the sections in the spec's order, each left out without data (Raider.IO read defensively from `NS.Compat.RaiderIOProfile`, Gear, With you, Seen; the note and the actions always), `ChatName(key)`, `Age` and `Span` |
| `modules/Card.lua` | `NS.Card`, the full card in the right pane: draws `NS.CardData`'s model in a scroll frame (the verdict strip, Raider.IO, Gear with the slot icons and their item tooltips, With you, Seen, the note edited in place with the tags, the actions row and its … menu: Ignore, Inspect, Copy name, Copy talent loadout, Forget player), `Card.Run(action, key)`, `AddTag`, `RemoveTag`, `UnitFor`, the BETTERWHO_FORGET confirm; registered with `NS.MainWindow.RegisterCard` |
| `modules/Popup.lua` | `NS.Popup`, the popup card the hooks open: one small window, reused, opened beside the cursor (nothing about its place saved), with the verdict strip (drawn by `NS.Card.BuildVerdict` / `PaintVerdict`), the item level with its age, first seen, the note and **Open in Better Who ▸** (the full card in the main window); a stranger's says "No /who result; never seen" (RF1); repaints on `NS.MSG.PERSON_UPDATED`; `Popup.Show(key)`, `Hide`, `Model(key)` |
| `modules/HistoryView.lua` | `NS.HistoryView`, the History tab's model, pure over the store: a view (grouping, sort, the filters: date, source, zone, class, level band, guild or no guild, seen by, the search), each tab's live view and saved one (`savedViews[tab]`) with Save, Reset and Clear, the matcher (`Matcher`), the level-up mark (`MarkUps`) and the person fields with each menu's options (`Enrich`, `NewOptions`), all three shared with the Insights tally, the stepped gather (`NewGather`, over `NS.Store.Walker`: the rows kept, the totals), the stepped order and items (`NewSort`, `NewOrder`, `NewItems`, bounded by `STEP_OPS` and the step's budget; `Clock`), `Order` and `Items` (the same in one call; group heads and their summaries), `ExportTable` |
| `modules/FilterBar.lua` | `NS.FilterBar`, the filter bar the History and Insights tabs share, each on its own view: Group (History only), Date, the search box, Save, Reset, Clear; Source, Zone, Class, Level, Guild, Seen by; Export; `Build`, `Paint`, `DimRows`, `Button` |
| `modules/HistoryTab.lua` | `NS.HistoryTab`, the History tab: the filter bar (`NS.FilterBar`, with Group), the sortable columns (Date, Time, Player, Lvl with the level-up mark, Race, Class, Guild, Zone, Sub-zone, Source, Seen by; virtualized), the folding group heads, the row menu (Open card, Whisper, Delete sighting, Forget player), the footer's two lines, the export modal's view, the stale re-read; a read is a job of stages (gather, order, items, size) a step a frame, landing in O(1) |
| `modules/Insights.lua` | `NS.Insights`, the Insights tab's figures, pure over the store: the tally (`NewTally`, driven by `Run` through `NS.Store.AllSightings` a step a frame, or `Compute` in one call; counters only, never the rows), the tiles (`Tiles`), the sections' bar rows (`Rows`: class, level, zone, guild, source), the weekday by hour counts (`HourOf`, memoized per quarter hour), `ExportTable` |
| `modules/Heatmap.lua` | `NS.Heatmap`, a grid of shaded cells drawn through a LibKa0s-Charts-1.0 context and nothing of Better Who's (written to move into the library): `Shade`, `Alpha`, `CellWidth`, `Render` |
| `modules/InsightsTab.lua` | `NS.InsightsTab`, the Insights tab: the filter bar (`NS.FilterBar`, no Group), the eight tiles, the five bar sections and the heatmap in a scroll frame (`NS.Charts`), the tally a step a frame with the last result kept, the stale re-read, the footer's two lines, the export of the figures, the most seen tile's card |
| `modules/Guilds.lua` | `NS.Guilds`, the Guilds tab's model, pure over the store: the tally of every guild seen (`NewTally`, driven by `Run` through `NS.Store.PeopleWalker` a step a frame, or `Compute` in one call: each guild's members, first seen, joined and left in the last 30 days), the guild list (`List`, in steps `NewList`, `ListFooter`), one guild's detail (`Detail`, in steps `NewDetail`, `LevelText`, `HoursText`), the "left" rule (`LeftAt`, `LastGuild`, `LastGuildText`), the No guild recruiting view (`Recruits`, in steps `NewRecruits`, `LevelBands`, `RecruitFooter`) and its actions (`RecruitMessage`, `Whisper`, `CanInvite`, `Invite`), `WhoText` |
| `modules/GuildsTab.lua` | `NS.GuildsTab`, the Guilds tab: the guild list (the name filter, the Seen window, the sortable columns Guild, Seen, Lvl cap, Active 7 d, Last seen; No guild on top; virtualized), the recruiting view (Level, Class, Seen and Contacted menus, the name search, Whisper and Guild invite on each row), the selected guild's detail in the right pane (class mix, levels, usual zones, online-most hours, joined and left, the members seen, **/who all of <guild> ›**), the tally a step a frame with the last result kept, the list, recruiting view and detail read a step a frame (one read a frame), the stale re-read, the footer's line |
| `modules/Saved.lua` | `NS.Saved`, the saved searches, account-wide in the store's root (`NS.Store.SavedSearches`): `Create`, `Edit`, `Rename`, `Delete`, `SetOption` (remind, pin), `SaveCurrent` (the runner's search and the Search tab's filters), `Run` (a click: the terms in `NS.WhoRunner`, the saved filters on the Search tab), the delta stamped on `WHO_DONE` (`Delta`, `Commit`: new, not online now, level-ups), the lines (`DeltaLines`, `FoundText`, `LastRunText`), the login reminder (`Remind`, `Link`, `OnItemRef`) and the pin (`MenuRows`, the Search tab's Filter menu) |
| `modules/SavedTab.lua` | `NS.SavedTab`, the Saved tab: the list (Name, Search, Last run, Found with the new names, a Run button per row; virtualized) over **+ Save current search**, the selected search's detail in the right pane (its terms, queries and filters, Since last run, the Remind and Pin toggles, Run ›, Edit, Rename, Delete with its BETTERWHO_SAVED_DELETE confirm, the edit form), the footer's count |
| `modules/Window.lua` | The Better Who window's shell: chrome, lock, fold, the two strips, the key binding, the dock beside Blizzard's Who list; its body is `modules/MainWindow.lua`'s |
| `modules/TestData.lua` | `NS.TestData`, test mode's sample world: built through the store's writers into a scratch root (`Build`), laid over the store with a sample search over the runner (`Enter`, `Exit`), the sample people (`People`, `Who`, `Seers`), the real items of its gear and loot (`GEAR`, `Link`), the refusal of outward actions on a sample person (`Refused`) |
| `modules/SimScenario.lua` | The simulator's scenarios (`who`, `world`, `group`) in `NS.SimHost.SCENARIOS`, the session's world (`World`, `NewWorld`) and the seam's providers that answer from it, the who scenario's server (`Reply`, `WhoRows`), each step's op (`PlayStep`) |
| `modules/Sim.lua` | The simulator instance (`/bwho sim`), its refusals and panel, the session's scratch root (`Prepare`, `Cleanup`), the delivery to the feature handlers (`Deliver`) |
| `modules/Diagnostics.lua` | This addon's sections of the diagnostics report |
| `settings/Schema.lua` | The schema instance and the one write seam |
| `settings/Slash.lua` | `NS.COMMANDS`, the dispatcher, the `/bw` claim |
| `settings/OptionsSetup.lua` | LibKa0s-Options-1.0's instance and the landing page |
| `settings/General.lua` | The General page: Master controls, Window, Skin, Keybindings |
| `settings/PageRows.lua` | `NS.PageRows`: the six feature pages' schema rows, the zone list's writer, the shorter-retention confirm, Purge history… and the storage readout, the settings caches (`ApplyCache`) |
| `settings/Pages.lua` | The Capture, Search, Card, Hooks, Recruit and Data pages: their builders, the Never record host tab, the Capture page's confirmed Defaults, the Data tab's readout and Purge history… |
| `settings/Profiles.lua` | The Profiles page (AceDBOptions) |

## Per-client features

| Feature | Retail | WoW Forever | Declared in |
|---|---|---|---|
| Every feature not named below | yes | yes | nowhere: the same code on both clients |
| The person key | `Name-realm`, own realm filled in | the whole name, no realm | `modules/Store.lua` `Store.Key`, through `NS.Compat.RegionalNames` (forever-quirks-§4) |
| `/who` split lists: classes, races, level cap | 13 classes, 26 races, 90 | 9 classes, 8 races, 60 | `core/Compat.lua` seeds, picked once by `ClientKey()` (clients-§5) |
| Blizzard's Who list (the `/who` hooks) | `FriendsFrame`'s `WhoFrame` tab | `LFGWhoListFrame`, the third tab of `LFGParentFrame` | `core/Compat.lua` `WhoListFrames`, names picked once by `ClientKey()` (clients-§5) |
| Capital cities (*Record in capital cities*) | 20 (faction capitals and expansion hubs) | the 6 vanilla capitals | `defaults/Capitals.lua`, picked once by `ClientKey()` in `modules/Capture.lua` |
| The Group Finder applicant look-up button | yes | no (owner: not now) | `core/Compat.lua` `HookApplicantMember`, `ForClient({ "retail" })` (clients-§4) |
| The card's Raider.IO section and M+ tag | when the Raider.IO addon is loaded (`RaiderIO.GetProfile`) | none (spec §2) | `core/Compat.lua` `RaiderIOProfile`, `ForClient({ "retail" })` (clients-§4) |
| The ranged slot as a gear slot (`NS.Inspect.GEAR_SLOTS`) | no: sixteen slots | yes: seventeen | `modules/Inspect.lua`, `ForClient({ "forever" })` (clients-§4) |
| Another player's talents (the inspect cache) | the loadout import string | none (no readable trees, probe P-TALENTS) | `core/Compat.lua` `InspectTalents`, `ForClient({ "retail" })` (clients-§4) |

A character's name is read through `NS.Compat.UnitCharacterName`, which answers "First Surname" with no
realm on WoW Forever and the name and realm on Retail (forever-quirks-§4).
