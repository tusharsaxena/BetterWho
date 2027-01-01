# Architecture — Ka0s Better Who

The engineer brief and the hub of the doc set (documentation-§3). Topic detail lives in the pages the
Documentation map lists; this file keeps a summary and one link per topic.

## Overview

Ka0s Better Who is a better `/who` for WoW Forever: a search window over the game's `/who`,
a history of every player sighting (from `/who` and the open world, one per player per zone per hour,
pruned after 90 days by default) with what each player's unit and inspect show (title, guild rank, gear, talents, PvP figures, statistics), a character card, a full card on the game's player names and menus, a summary of each finished group to rate its players in,
a few lines about the player you point at under the game's unit tooltip, and four tabs: Who (which also keeps the saved
and recent searches), Guilds, Search and Insights. Around them: the settings (General and seven feature
pages), the slash commands, the launcher, test mode with its sample world, the simulator's six
scenarios and the diagnostics report.

It is an Ace3 addon (AceAddon, AceDB, AceConsole, AceEvent, AceTimer) on LibKa0s (the version is `CLAUDE.md`'s provenance line), vendored
into `libs/LibKa0s/`, each major reached through a `core/*Setup.lua` descriptor with a
degradation stub (library-stack-§7). Every read that depends on the client goes through `core/Compat.lua`
(clients-§3, [compat-layer.md](compat-layer.md)).

**Clients: WoW Forever only, by owner decision (2026-12-27, clients-§2, clients-§9).** It ran on both clients until then;
the owner wants it right on WoW Forever first. The TOC carries `## Interface: 16001` with `## AllowLoadGameType: camelot` and
`## ExcludeLoadGameType: standard`. The Retail port is BetterWho#11. The Retail branches are still in the code as
dead code: nothing reaches or tests them, and `CLAUDE.md` says how to treat them.

Templates: the infrastructure files come from Ka0s Search Master (Ka0s Item Search then), the dual-client Compat and the
simulator host from Ka0s Bank Ledger, each adapted rather than copied.

## Module Map

`core/` holds the setup files, the addon object, the AceDB setup, Compat and the two helpers every
screen is built from (`core/Tip.lua`, a control's tooltip; `core/UI.lua`, its buttons and checkboxes). The small helpers
several modules need are in `core/Shared.lua` (`Trim`, `BarInset`, `DayStart`).
`modules/` holds, by subject:

- **The history:** the store (`modules/Store.lua`, with its walks over everyone, `modules/StoreWalk.lua`, its writes of an inspect, `modules/StoreInspect.lua`,
  of statistics and talent layouts, `modules/StoreStats.lua`, of stars, notes and tags, `modules/StoreNotes.lua`,
  who is near now and whose a name is, `modules/StoreEncounter.lua`, of contacts, `modules/StoreContacts.lua`,
  who is never deleted, `modules/StoreKeep.lua`, the capital clean-up, `modules/StoreClean.lua`, and the one-time
  clean-up of the other faction's players, `modules/StoreSides.lua`), the sighting sources (`modules/Capture.lua`), groups with you
  (`modules/Groups.lua`) and contacts with you (`modules/Contacts.lua`), the inspect cache (`modules/Inspect.lua`) and when it inspects by itself (`modules/InspectWhen.lua`), and what it reads next: the talents
  one by one (`modules/Talents.lua`) and the statistics (`modules/InspectStats.lua`, read back by
  `modules/Statistics.lua`). Your own character is stored the same way from the client's own calls (`modules/Self.lua`).
- **A finished group:** which group it is and when to ask (`modules/PartyRun.lua`), and the party summary, a
  window or a notice (`modules/PartySummary.lua`).
- **The unit tooltip:** the lines under the game's own (`modules/UnitTip.lua`), and which there are and in what
  order (`modules/TipLines.lua`).
- **`/who`:** the query and the split planner (`modules/WhoQuery.lua`), the words that fill
  themselves in (`modules/SearchWords.lua`), the runner
  (`modules/WhoRunner.lua`), one's own guild from the guild list (`modules/GuildRoster.lua`) and the hooks on the game's own `/who` (`modules/WhoHook.lua`).
- **The window:** the shell (`modules/Window.lua`), its tabs and two panes (`modules/MainWindow.lua`,
  `modules/SplitPane.lua`).
- **Tab names:** the Who tab was called Search and the Search tab History until 2027-01-02. The code keeps the older names: the
  keys `search` and `history` (`window.tab`, `savedViews`, the settings paths), `modules/SearchTab.lua` and `modules/HistoryTab.lua`.
- **Who:** the tab (`modules/SearchTab.lua`), its start page (`modules/SearchStart.lua`), the *Build a
  search* window (`modules/SearchBuilder.lua`), the saved searches (`modules/Saved.lua`) and one of them
  in the right pane (`modules/SavedDetail.lua`).
- **The cards:** the model (`modules/CardData.lua`), the pieces both cards are drawn from
  (`modules/CardView.lua`), what is typed on them and not saved yet (`modules/Drafts.lua`) and the sections they share (`modules/CardSections.lua`), what of a player was read (`modules/ScanState.lua`) and
  the bar that says so (`modules/ScanBar.lua`), the window card
  (`modules/Card.lua`), the full card (`modules/Popup.lua`), its ways in (`modules/Hooks.lua`:
  shift-click, the player menus, Retail's applicants), the one for other addons (`modules/API.lua`) and the windows a card's links open
  (`modules/Modal.lua`; `Interactions.lua` and `Whereabouts.lua` over `ModalList.lua`, `GearWindow.lua` with `SlotRanks.lua`, `TalentWindow.lua`,
  `StatsWindow.lua`), or that the game opens (`modules/TalentLink.lua`).
- **The other tabs:** Search (`modules/HistoryTab.lua` over `modules/HistoryView.lua`), Insights
  (`modules/InsightsTab.lua` over `modules/Insights.lua`), the filter bar both
  draw (`modules/FilterBar.lua`, its long menus cut by `modules/LetterMenu.lua`), and Guilds
  (`modules/GuildsTab.lua` over `modules/Guilds.lua`).
- **Samples and reports:** test mode's world (`modules/TestData.lua`), the sample people's talents (`modules/SampleTalents.lua`), the simulator (`modules/Sim.lua`,
  `modules/SimScenario.lua`) and the diagnostics sections (`modules/Diagnostics.lua`).

`settings/` holds the schema, the slash dispatcher and the pages; `defaults/` the one defaults tree and
the per-client capital cities and statistics, and the facts the cards add (`defaults/Facts.lua`); `locales/` the enUS strings. Load order and every file's job:
[module-map.md](module-map.md).

## Settings Schema

`BetterWhoDB` (AceDB) holds the profile (enabled, scale, alpha, locked, the fade, the window's fold,
the skin, the capture switches (*Inspect automatically*, *Read statistics when inspecting* and the choice *In capital cities* among them), cooldown, re-inspect delay and never-record zones, the search's reply timeout, the recruit message, the hook switches (*Replace /who output*, *Open beside the Who list*), the party summary's rules (`party`) and the unit tooltip's (`tooltip`); the seven feature pages that set them are in [settings-panel.md](settings-panel.md)) and a global part (`schemaVersion`, the
minimap table, the account-wide retention rules and the account-wide history store `modules/Store.lua` owns: people, packed
sightings, the GUID index, the interned names and the open-group index; each person carries their groups with you, their last inspect and their statistics; the talent layouts all players share, `talentLayouts`; each of the player's own characters' class, `charClass`, and guild, `charGuild`; the group being followed for the party summary by character, `partyRun`, written by `modules/PartyRun.lua` alone; and the saved and recent searches, `saved` and `recentSearches`, written by `modules/Saved.lua` alone). Every write goes through
`NS.SetByPath`. The window's drop point and size are named non-setting state written by
`modules/Window.lua` alone, its active tab (`window.tab`) by `modules/MainWindow.lua` alone, and the party summary's and its notice's (`party.point`, `party.noticePoint`) by `modules/PartySummary.lua` alone; the Who tab's sort and grouping (`search.sort`, `search.desc`, `search.groupBy`) by `modules/SearchTab.lua` alone; each Search and Insights tab's saved view (`savedViews[tab]`) by `modules/HistoryView.lua` alone; a person's contacted mark by `modules/Store.lua` (`MarkContacted`, from the Guilds tab's Whisper and Guild invite). Every key, writer and migration: [schema.md](schema.md).

## Message Bus

Seven AceEvent messages in `NS.MSG` (`core/Bus.lua`, strict, so a misspelled constant raises), each
`Ka0s_BetterWho_<Event>` on the wire (architecture-§4): `TEST_MODE_CHANGED` (test mode on or off),
`PERSON_UPDATED` (a person changed in the store, or many at once after a prune, a purge or a scratch
root swap), `GROUP_SYNCED` (a roster pass that knew who is in the group), `FACTS_READY` (the item levels and guild members were counted, or you are in another place, `modules/PersonFacts.lua`), and the `/who` runner's `WHO_PROGRESS`, `WHO_RESULTS` and `WHO_DONE`. One publisher target
(`NS.bus`); every receiver registers on its own target (`NS.NewBusTarget`), and the stand-down holds
them. Senders, payloads and receivers: [message-bus.md](message-bus.md).

## Slash Commands

`/bwho` and `/betterwho` on every install, and `/bw` when nothing else holds it at login
(`NS.ClaimBW`, `settings/Slash.lua`). The verbs run over one LibKa0s-Slash-1.0 dispatcher; every
printed example names `/bwho`. Verbs and the claim: [slash-dispatch.md](slash-dispatch.md).

## Event Subscriptions

The `NS.FEATURE_EVENTS` rows (an event two modules hear is shared through the
dispatcher): `PLAYER_REGEN_DISABLED` (combat stops a simulation and ends test mode; with `PLAYER_REGEN_ENABLED`, the two edges
the Search, Insights and Guilds tabs' large reads wait between, `modules/Reads.lua`, and See talents changes at, `modules/TalentLink.lua`); `GLOBAL_MOUSE_DOWN`, only while the mouse is on See talents (`modules/TalentLink.lua`); the gear window's `PLAYER_TARGET_CHANGED` and `ITEM_DATA_LOAD_RESULT` (`modules/GearWindow.lua`); the sighting
sources in `modules/Capture.lua` (`NAME_PLATE_UNIT_ADDED`, `NAME_PLATE_UNIT_REMOVED`, `PLAYER_TARGET_CHANGED`,
`UPDATE_MOUSEOVER_UNIT`, `GROUP_ROSTER_UPDATE`, `INSPECT_READY`, `PLAYER_LOGOUT`); groups with you in
`modules/Groups.lua` (`GROUP_ROSTER_UPDATE`, `PLAYER_ENTERING_WORLD`,
`PLAYER_LOGOUT`); the contacts in `modules/Contacts.lua` (`CHAT_MSG_WHISPER`, `CHAT_MSG_WHISPER_INFORM`,
`PARTY_INVITE_REQUEST`, `CHAT_MSG_SYSTEM`, `TRADE_SHOW`, `DUEL_REQUESTED`, `DUEL_TO_THE_DEATH_REQUESTED`); the party summary's in `modules/PartyRun.lua` (the run is complete: `LFG_COMPLETION_REWARD`,
`CHALLENGE_MODE_COMPLETED`, `PVP_MATCH_COMPLETE`; a boss died: `ENCOUNTER_END`, `BOSS_KILL`; and
`PLAYER_ENTERING_WORLD`, `PLAYER_ROLES_ASSIGNED`, `PLAYER_REGEN_ENABLED`, `PLAYER_ALIVE`, `PLAYER_UNGHOST`,
`PLAYER_LOGOUT`); the unit tooltip's modifier key, `MODIFIER_STATE_CHANGED`, and the place you enter (`modules/UnitTip.lua`); the inspect cache in `modules/Inspect.lua` (`INSPECT_READY`, `INSPECT_HONOR_UPDATE`,
`NAME_PLATE_UNIT_ADDED`, `UPDATE_MOUSEOVER_UNIT`, `PLAYER_REGEN_ENABLED`); what sets off an automatic inspect, in
`modules/InspectWhen.lua` (`PLAYER_TARGET_CHANGED`, `GROUP_ROSTER_UPDATE`, `PLAYER_REGEN_ENABLED`, `READY_CHECK`,
`ENCOUNTER_END`, `BOSS_KILL`, the three run-complete events, `TRADE_SHOW`, `DUEL_REQUESTED`); the statistics read in `modules/InspectStats.lua`
(`INSPECT_ACHIEVEMENT_READY`, `PLAYER_REGEN_ENABLED`); what changes your own character, in `modules/Self.lua` (`PLAYER_ENTERING_WORLD`,
`PLAYER_EQUIPMENT_CHANGED`, `PLAYER_LEVEL_UP`, `PLAYER_TALENT_UPDATE`, `TRAIT_CONFIG_UPDATED`, `PLAYER_GUILD_UPDATE`, `SKILL_LINES_CHANGED`,
`MAJOR_FACTION_RENOWN_LEVEL_CHANGED`, `BOSS_KILL`, `UNIT_NAME_UPDATE`, `UNIT_INVENTORY_CHANGED`, `PLAYER_REGEN_ENABLED`); the `/who` runner's `WHO_LIST_UPDATE` and `GUILD_ROSTER_UPDATE` (one's own guild); the
start page's `ZONE_CHANGED_NEW_AREA`, `PLAYER_LEVEL_UP` and `PLAYER_GUILD_UPDATE` (`modules/SearchStart.lua`; the last one also for the guild of each character,
`modules/StoreKeep.lua`); `ADDON_LOADED`
for Blizzard's Who list (`modules/WhoHook.lua`) and the Group Finder's applicant painter
(`modules/Hooks.lua`); and `CHAT_MSG_SYSTEM` again, the shift-click's `/who` line read for a few seconds
(`modules/Hooks.lua`). The stand-down drops them and the stand-up re-registers them
(slash-commands-§7); every stand-up also arms the chunked retention prune and a group pass. A shorter
retention still being asked about is answered No by a stand-down step and by AceDB's `OnDatabaseShutdown` callback
(`core/BetterWho.lua`), which comes before the save while the addon is disabled too. The table,
the lifecycle, capture and the prune: [data-flow.md](data-flow.md). The prune runs no slice in combat.

## Taint Notes

Nothing secure: the window, the two key bindings' buttons and the settings pages are insecure frames. Each
touch of Blizzard's interface but two, named under the list, is a post-hook or a registration, never a
call into Blizzard code that writes Blizzard state (events-frames-taint-§10):

- the inspect cache's `hooksecurefunc("NotifyInspect")` (its spacing);
- the game's talent window is opened only by a click on a link of Blizzard's own template, with no code of this addon on
  that click, and its inspect window never: opened by an addon, either can block the action bars ([taint.md](taint.md));
- the contacts' `hooksecurefunc("StartDuel")` (whom the player asked);
- the statistics read's `hooksecurefunc` on the achievement comparison's two calls (whose answer it is),
  and no comparison while an achievement or statistics window is open;
- the typed `/who`'s `SlashCmdList.WHO` entry wrapped: with *Replace /who output* off it sends the query
  itself and never calls Blizzard's handler, so no Blizzard Lua runs tainted ([taint.md](taint.md));
- Blizzard's Who list taken off `WHO_LIST_UPDATE` while it is shut (so a Better Who reply cannot pop
  it), with `HookScript` on its OnShow and OnHide, and one `CHAT_MSG_SYSTEM` filter active only around
  a Better Who search and taken out while the addon is off;
- the full card's ways in (`modules/Hooks.lua`): `hooksecurefunc("SetItemRef")` (a shift-clicked name
  and the saved-search reminder's link), one `Menu.ModifyMenu` callback per player menu tag (Blizzard's
  documented extension point), and on Retail `hooksecurefunc("LFGListApplicationViewer_UpdateApplicantMember")`
  with one Better Who button made as a child of each applicant row (nothing written on Blizzard's
  frame).

- the unit tooltip's block (`modules/UnitTip.lua`): a tooltip data post call, or where the client has none a
  `HookScript` on `OnTooltipSetUnit`; it adds lines and one thin rule to `GameTooltip`, and LibKa0s hooks the
  tooltip's show, hide and clear to put the rule away.

Each hook does nothing while stood down. With *Only while holding* set, pressing or releasing the key has the
client fill the tooltip again (`GameTooltip:RefreshData`, else `SetUnit`), called from Better Who; whether that is
safe in combat is still to be seen in game (smoke UNITTIP-5). The card's and the recruiting view's actions call the game's
social functions from Better Who's own buttons; whether `ChatFrameUtil.SendTell` (Whisper) leaves the
chat edit box tainted is still to be read in source. The reasoning, with the Blizzard source each step
was checked against: [taint.md](taint.md).

## Public API

`_G.BetterWho = { API = { v1 = … } }`, published at load by `modules/API.lua` (public-api) and nothing else. v1 is
semver-stable: its functions keep their names, arguments and answers, and a breaking change is a `v2` beside it.
Better Who's own code calls the modules, never this.

| Function | Answers |
|---|---|
| `BetterWho.API.v1.OpenCard(name)` | Opens the full card (`modules/Popup.lua`) of the player `name`; `true` when it is open, else `false` |

- **`name`** is the string a chat event's sender gives. `NS.Store.Key` reads it as the shift-click does: on WoW Forever
  the whole name is the character's, and on a client with realms it may be `Name-Realm`, a bare name being of the
  player's own realm.
- **`true`** for a player never seen too: the card says so. Another player's card already open is replaced. No `/who`
  is sent. Test mode or a running simulation ends first, as with every way in to a real player (`Hooks.Open`).
- **`false`**, with nothing shown or printed: no string, a blank or secret one, a Battle.net token (`|K…|k`), before
  its settings have loaded, and while Better Who is disabled or stood down. What to tell the player is the caller's to say.
- A caller checks for the path before the call, since Better Who may be absent or older:
  `local v1 = BetterWho and BetterWho.API and BetterWho.API.v1`. It is there from Better Who's load on.
- It follows none of the switches under Card > Opening the card: those are for the entries Better Who adds to the game's own chat and menus.

Its one caller today is Ka0s Chat Sorter's *Better Who* button.

## Known Limitations

The `/who` runner judges an untagged reply against the query it waits on, so a narrower `/who` sent by
someone else can still be merged; a lost reply waits for *Reply timeout*; a query still at the cap for
one level, class and race ends the search on the floor ("50+ (could not split further)"). With
*Replace /who output* off, Blizzard's Who list opens on a Better Who search as on a typed `/who`. Zone
names are compared as the client reports them (enUS capitals only); in a capital only a look-up records
anybody by default. Groups with you and inspects are
stored whatever the sighting exclusions say. Titles and guild ranks come from units in sight, never `/who`;
talents, PvP figures and statistics only from an inspect known to be that player's; achievement points are
not read. WoW Forever's applicant rows get no button. A player whose name and GUID the client hides gets no lines in
the tooltip. A group left before *Shortest group* is never asked about, and `/bwho party` knows this
session's summaries only. A saved search of several terms is edited as text. The Search, Insights and Guilds reads run a step a frame
through LibKa0s-Stepper-1.0 (`modules/Reads.lua`) and land in O(1); a history of more than 400 people is not read during a
fight, and a tab with no rows yet says so. Test mode
and the simulator never write the real history; the capture engine still records under test mode. `/bw`
is claimed at login only. Every limitation, with the builder's call behind it:
[known-limitations.md](known-limitations.md).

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
| `common-tasks.md` | Recipes: a setting, a slash verb, a message, a locale string, a perf bucket, a card section, a window over the cards, a statistic |

### Conditional (documentation-§3, Tier 2)

| Doc | Status | Trigger |
|---|---|---|
| `debug.md` | Present | The diagnostics dump is a debug surface (debug-logging-§14) |
| `forever-quirks.md` | Present | Clients is Forever; holds the vendored Forever catalog |
| `midnight-quirks.md` | Not applicable | Clients is `Forever`; the Retail catalog is carried only where Clients includes Retail |
| `slash-dispatch.md` | Present | Eight verbs or more in `NS.COMMANDS` (22 on 2026-12-26) |
| `profiles.md` | Present | The Profiles page ships in the options UI |
| `compat-layer.md` | Present | `core/Compat.lua`, `core/CompatInspect.lua`, `core/CompatStats.lua`, `core/CompatGroup.lua`, `core/CompatTooltip.lua`, `core/CompatContact.lua` and `core/CompatModel.lua` hold more than three function members |
| `perf-analysis/README.md` | Present | The performance harness is wired (`core/PerfSetup.lua`) |
| `forever-probes.md` | Present | Clients includes Forever; the probes for PvP figures, titles, statistics, boss kills the client hides, each talent's rank, the unit tooltip, group roles, a finished run, a boss kill and the order of the talent trees are unanswered (BW-PROBES) |
| `message-bus.md` | Present | Seven messages, under the trigger's ten; the execution plan names this file (BW-DOCS), and it holds each message's sender, payload and receivers, which the hub only summarizes |
| `known-limitations.md` | Present | Known Limitations passed 60 lines (BW-DOCS spilled it); the hub keeps the summary |
| `taint.md` | Present | The `/who` hooks' reasoning and Blizzard source citations (the execution plan names this file, BW-WHOHOOK); the hub's Taint Notes is the summary |

### Verification and record (documentation-§3)

| Doc | Covers |
|---|---|
| `testing.md` | How to run the harness under the Forever profile and lint; the green commit gate |
| `smoke-tests.md` | The in-game smoke-test suite, on WoW Forever, plus the not-listed-on-Retail check |
| `test-cases.md` | The generated case inventory (authoritative pass count) |
| `performance.md` | The addon performance page: buckets, brackets, budgets, the capture workflow |
| `automated-tests/README.md` | What the automated-test record is and how to produce it |
| `automated-tests/RESULTS.md` | One row per run; generated by the runner, never hand-edited apart from the watch list's `Disposition` column (automated-tests-§4) |

### Addon-specific (documentation-§3, Tier 3)

| Doc | Covers |
|---|---|
| `curseforge.json` | The CurseForge-only project settings (categories, flags, relations, logo hash) that `/dev-copilot:wow-update-curseforge-project` manages; absent keys are unmanaged |

Frozen and generated material is out of the map and named once per directory (documentation-§3):
`docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`, `docs/perf-analysis/<run>/`,
`docs/revendor/<date>-v<tag>/`, `docs/seed-research/<date>-<flavor>/`, `docs/test-sim/<date>/`,
`docs/settings/<date>/`, `docs/settings-rework/<date>/`, `docs/debug-coverage/<date>/`, `docs/pre-release-checklist/<date>/`, `docs/superpowers/` and `docs/investigations/`. Today:
`docs/automated-tests/<run>/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`,
`docs/perf-analysis/`, `docs/settings/`, `docs/debug-coverage/`, `docs/test-sim/`, `docs/pre-release-checklist/` and `docs/superpowers/`.

## Documented deviations

| Rule | What differs | Why | Decided | Re-check trigger |
|---|---|---|---|---|
| slash-commands-§1 (2-3 lowercase characters as the primary verb) | When another addon holds `/bw` at login (BigWigs, on most raiders' installs), the primary is `/bwho`, four characters. `/bw` is claimed only when free (`NS.ClaimBW`, `settings/Slash.lua`; `tests/test_slash.lua` `slash_bw_claim_free` and `slash_bw_claim_taken`) | The owner's ruling of 2026-12-24 ("/bw /bwho and /betterwho"), with `/bw` known to clash with BigWigs: taking `/bw` over another addon would break that addon, and no free 2-3 character verb was chosen | 2026-12-24 | The standard adds a clash rule for a taken short verb, or the owner picks another short verb |
| anti-patterns #63 (a mark the shared icon catalog has is drawn from it) | The buttons under the gear window's picture wear the game's own art, `common-icon-zoomin` and its like, as the game's character window does (`modules/ModelView.lua`) | The owner's ruling of 2026-12-27: the controls should be the ones players know from there | 2026-12-27 | The client drops or restyles that art |
| clients-§9 (a Forever-only addon carries no Retail branch, seed list or `clients = { "retail" }`; and it is one because its core does not exist on Retail) | The Retail code of the dual-client build stays, never run and marked `RETAIL, DEAD CODE (#11)`; the addon would work on Retail | The owner's ruling of 2026-12-27: WoW Forever only for now, and the port brings the code back (BetterWho#11). `CLAUDE.md` says how to treat it | 2026-12-27 | The port, or a decision not to port |
| options-ui-§7 (a heading over more than one row, a SHOULD) | The Party Summary page's *Tags* heading holds one row, the automatic role tags | The owner's ruling of 2026-12-26: it reads clearly there, and no other section is about tags | 2026-12-26 | A second setting about tags, or a rework of the page |

### Files over the 1500-line cap

Nothing is over the cap today. On notice, between 1000 and 1500 lines (2026-12-30): `tests/test_card.lua`, `tests/test_history.lua`, `modules/Store.lua`, `modules/SearchTab.lua`, `modules/GuildsTab.lua`, `core/Compat.lua`, `modules/CardView.lua`, `modules/HistoryView.lua`, `locales/enUS.lua`, `tests/test_partyrun.lua`, `tests/test_unittip.lua`.
The store's walks, its writes of inspects, statistics and the player's own words, and its clean-up already live in the other
`modules/Store*.lua` files, and the Who tab's start page in `modules/SearchStart.lua`. The counts are
the automated-test record's ([automated-tests/RESULTS.md](automated-tests/RESULTS.md)).
