# Better Who: debug coverage, inventory, 2026-12-28

- **Standard:** v2.151.0
- **Evaluated:** 541fc993f7210c2faea31ffbe7cb13884a7acad4
- **Clients:** WoW Forever only (`standards/ADDONS.md`). Everything here was read and measured under
  `KA0S_KIT_CLIENT=forever`. The code for Retail (Raider.IO, the premade group applicant button, hero talents) does not
  ship, so it is out of scope.
- **LibKa0s:** v1.147.0, vendored
- **The standard's text** came from the local branch `feat/2026-12-28-wow-orchestrators`, which is not published yet.

`main` marks a class debug-logging-§8 names. The rest is `minor`.

## The flows

| # | Flow | Where | Kind |
|---|---|---|---|
| F1 | Login: saved data, migration, the `/bw` claim, the start-up summary | `core/BetterWho.lua:204`, `core/Database.lua:157`, `settings/Slash.lua:197` | main |
| F2 | Turned off and on, a performance capture, a refusal while off | `core/BetterWho.lua:159`, `core/LifecycleSetup.lua:16` | main |
| F3 | A `/who` search: refused, started, sent, held for the gap, answered, split, answered by someone else, timed out, late, stopped, finished | `modules/WhoRunner.lua:135-470` | main |
| F4 | One's own guild from the guild list instead | `modules/WhoRunner.lua:166-205`, `:461` | main |
| F5 | A `/who` typed in chat: taken over or handed to the game | `modules/WhoHook.lua:119` | main |
| F6 | A player seen (nameplate, target, mouseover, group, inspect, `/who` row): recorded, seen lately, or left out and why | `modules/Capture.lua:187`, `:224` | main |
| F7 | Retention: the prune, in slices, held by combat | `modules/Capture.lua:288`, `modules/Store.lua:1185` | main |
| F8 | What the player deletes: a sighting, a player, the whole history, capital nameplates | `modules/Store.lua:1216`, `:1234`, `:1250`, `modules/StoreClean.lua:153`, `settings/PageRows.lua:412` | main |
| F9 | Views: the window, its tabs, the card, the full card, the windows over them, the search builder | `modules/Window.lua:524`, `modules/MainWindow.lua:308`, `modules/Popup.lua:182`, `modules/Modal.lua:202`, `modules/SearchBuilder.lua:745` | main |
| F10 | Recompute: History, Insights and Guilds read the history, in steps, held by a fight | `modules/HistoryTab.lua:206`, `modules/InsightsTab.lua:118`, `modules/GuildsTab.lua:164` | main |
| F11 | Settings changes | `settings/Schema.lua:187` | main |
| F12 | Stars, tags, notes, *Always keep* | `modules/StoreNotes.lua:33-153` | minor |
| F13 | Saved searches: made, edited, run, compared, deleted | `modules/Saved.lua:349-681` | minor |
| F14 | Inspects: asked, refused, queued, sent, read, timed out | `modules/Inspect.lua:421-733`, `modules/InspectWhen.lua:54` | minor |
| F15 | Statistics behind an inspect: asked, answered, lost, timed out | `modules/InspectStats.lua:249-334` | minor |
| F16 | A group's run and its summary: started, boss, complete, over, asked, skipped, held | `modules/PartyRun.lua:116-506`, `modules/PartySummary.lua:426-505` | minor |
| F17 | Who is in the group: opened, closed, still loading | `modules/Groups.lua:100` | minor |
| F18 | Whispers, invites, trades and duels: kept, or not and why | `modules/Contacts.lua:46-106` | minor |
| F19 | Combat begins and ends; what waits | `modules/Reads.lua:133` | minor |
| F20 | Ways in: shift-click, the player menus, the key, the card's buttons | `modules/Hooks.lua:121-189`, `modules/Card.lua:180` | minor |
| F21 | The block under the unit tooltip | `modules/UnitTip.lua:556` | minor |
| F22 | Test mode and the simulator | `core/BetterWho.lua:100`, `modules/Sim.lua:182` | minor |
| F23 | Errors a `pcall` of the addon caught | `core/BetterWho.lua:47`, `:62`, `modules/Sim.lua:127` | minor |

## The lines

| Tag | Where | What it says | How often |
|---|---|---|---|
| `[Init]` | `core/BetterWho.lua:49`, `:64` | a handler or a start or stop step raised | an error |
| `[Init]` | `settings/Slash.lua:197`, `:206` | `/bw` claimed, or taken | once, at login |
| `[Migrate]` | `core/Database.lua:157` | from and to version | once, when it ran |
| `[Bus]` | `core/Bus.lua:51` | messages refused on the way up | an error |
| `[Set]` | `core/BetterWho.lua:212`, `:216`, `:220` | profile switched, copied, reset | an event |
| `[Test]` | `core/BetterWho.lua:105-133`, `modules/TestData.lua:752`, `:766` | test mode refused, on, off, ended by combat; the sample world | an event |
| `[Who]` | `modules/WhoRunner.lua:143`, `:170`, `:441` | no reply, no guild list, a reply that is someone else's | an event |
| `[Hooks]` | `modules/Hooks.lua:128`, `:139` | a shift-click, the chat reply to it | an event |
| `[Inspect]` | `modules/Inspect.lua:386`, `:425`, `:468` | read (each step of it), no reply, dropped | up to six per inspect |
| `[Inspect]` | `modules/InspectStats.lua:260` | statistics stored | one per answer |
| `[Store]` | `modules/StoreSides.lua:77` | the other faction's players removed | once per character |
| `[UI]` | `core/WidgetsSetup.lua:252` | an export: format, data set, size | an event |

Written by the library, through the sink the addon hands it: `[Set]` from the write seam (`settings/Schema.lua:203`),
`[Cmd]` (`settings/Slash.lua:150`), `[Cfg]` (`settings/OptionsSetup.lua:53`), `[Launcher]`
(`core/LauncherSetup.lua:69-70`), `[Lifecycle]` (`core/LifecycleSetup.lua:72`), `[TIMING]` (`modules/Reads.lua:67`),
`[Party]` for the notice (`modules/PartySummary.lua:397`), `[Sim]` (`modules/Sim.lua:195`), `[Perf]`
(`core/PerfSetup.lua:45`), `[UI]` for the export window (`core/WidgetsSetup.lua:256`), and the `[Init]` summary
(`core/DebugLogSetup.lua:118`).

## The report's sections (`modules/Diagnostics.lua`)

| Section | What it prints |
|---|---|
| identity | schema, profile, enabled, stood down, the holds, the history's load |
| settings | what differs from the defaults |
| state | the window, capture counts by outcome, groups, contacts, the party run, inspects, statistics, talents, the unit tooltip |
| integrations | client, `/bw`, the simulator, the launcher, the hooks |
| skin | engine, stored and applied choice |
| rejected | events the client refused |
