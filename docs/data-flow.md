# Data flow — Ka0s Better Who

## Lifecycle

- **File load.** Each setup file builds its module or its degradation stub. `modules/Window.lua`
  creates the binding button and publishes `NS.BINDINGS`. `core/SimSetup.lua` wraps every
  `NS.Compat` function member that is not a fact of the install.
- **`OnInitialize` (ADDON_LOADED).** The store, the migrations, the skin, the slash commands
  (`/bwho`, `/betterwho`) and the settings category.
- **`OnEnable` (PLAYER_LOGIN).** The `/bw` claim (`NS.ClaimBW`), the launcher, then the latch: the
  `disabled` hold follows the stored `enabled`.

## Event subscriptions

| Event | Handler | Why |
|---|---|---|
| `PLAYER_REGEN_DISABLED` | `addon:OnEnterCombat` | Combat stops a simulation, then ends test mode |
| `PLAYER_REGEN_DISABLED`, `PLAYER_REGEN_ENABLED` | `addon:OnReadsFight`, `addon:OnReadsFightOver` | The tabs' large reads wait out a fight; an open window repaints at both edges (`modules/Reads.lua`) |
| `PLAYER_REGEN_DISABLED`, `PLAYER_REGEN_ENABLED` | `addon:OnTalentLinkFight`, `addon:OnTalentLinkFightOver` | See talents is the game's own link outside a fight and Better Who's button in one, on every card painted (`modules/TalentLink.lua`) |
| `GLOBAL_MOUSE_DOWN` | `addon:OnTalentLinkMouse` | Only while the mouse is on See talents: our windows stand aside from Escape's list, so the game's talent window opening does not close them (`modules/TalentLink.lua`, `modules/Modal.lua`) |
| `PLAYER_TARGET_CHANGED` | `addon:OnGearTarget` | An open gear window draws the player once they are there, and keeps that picture when they go (`modules/GearWindow.lua`); otherwise one check |
| `ITEM_DATA_LOAD_RESULT` | `addon:OnGearItem` | An item the open gear window waits for has loaded: its level is written and it is put on; otherwise one check |
| `NAME_PLATE_UNIT_ADDED` | `addon:OnCaptureNameplate` | A player's nameplate is a sighting (`modules/Capture.lua`) |
| `NAME_PLATE_UNIT_REMOVED` | `addon:OnCapturePlateGone` | The player of that nameplate was near until now: their encounter lasts to here (`modules/StoreEncounter.lua`) |
| `PLAYER_TARGET_CHANGED` | `addon:OnCaptureTarget` | The player's target, when another player |
| `UPDATE_MOUSEOVER_UNIT` | `addon:OnCaptureMouseover` | The player under the mouse |
| `GROUP_ROSTER_UPDATE` | `addon:OnCaptureRoster` | One pass over the group's members, a second after a burst settles |
| `INSPECT_READY` | `addon:OnCaptureInspect` | The inspected player, found among target, focus, mouseover and the group by GUID |
| `GROUP_ROSTER_UPDATE` | `addon:OnGroupsRoster` | One group pass (`NS.Groups.Sync`) a second after a burst settles; shares the event with the capture row through the dispatcher |
| `PLAYER_ENTERING_WORLD` | `addon:OnGroupsWorld` | A group pass, then the open entries take the instance's name and difficulty |
| `PLAYER_LOGOUT` | `addon:OnGroupsLogout` | Stamps the open entries, so the next session can close the stale ones where they were last seen |
| `CHAT_MSG_WHISPER`, `CHAT_MSG_WHISPER_INFORM` | `addon:OnContactWhisper` | A whisper received or sent: who and when, never the text (`modules/Contacts.lua`) |
| `PARTY_INVITE_REQUEST` | `addon:OnContactInvited` | Another player invites you |
| `CHAT_MSG_SYSTEM` | `addon:OnContactSystem` | The client's line that you invited someone; any other line costs one pattern match |
| `TRADE_SHOW` | `addon:OnContactTrade` | A trade window opened |
| `DUEL_REQUESTED`, `DUEL_TO_THE_DEATH_REQUESTED` | `addon:OnContactDuel` | Another player asks you to a duel |
| `INSPECT_READY` | `addon:OnInspectReady` | The inspect in flight (or anyone's, for a player in sight) is read a moment later and stored (`modules/Inspect.lua`) |
| `INSPECT_HONOR_UPDATE` | `addon:OnInspectHonor` | The last inspect's PvP figures are in; a flight held for them reads and ends |
| `NAME_PLATE_UNIT_ADDED` | `addon:OnInspectNameplate` | A player's nameplate is noted for a nearby inspect; after the capture row for the same event |
| `UPDATE_MOUSEOVER_UNIT` | `addon:OnInspectMouseover` | The same for the player under the mouse |
| `PLAYER_TARGET_CHANGED` | `addon:OnInspectTarget` | An automatic inspect of the target, when another player (this row and the next six: `modules/InspectWhen.lua`) |
| `GROUP_ROSTER_UPDATE` | `addon:OnInspectRoster` | An automatic inspect of each member, a second after a burst settles |
| `PLAYER_REGEN_ENABLED` | `addon:OnInspectAfterCombat` | The same pass over the group, and the target |
| `READY_CHECK`, `BOSS_KILL`, `LFG_COMPLETION_REWARD`, `CHALLENGE_MODE_COMPLETED`, `PVP_MATCH_COMPLETE` | `addon:OnInspectSoon` | The same pass; one made in combat does nothing, and the fight's end makes the next |
| `ENCOUNTER_END` | `addon:OnInspectEncounter` | The same pass after a won encounter |
| `TRADE_SHOW` | `addon:OnInspectTrade` | An automatic inspect of the other side of the trade (the unit `npc`) |
| `DUEL_REQUESTED`, `DUEL_TO_THE_DEATH_REQUESTED` | `addon:OnInspectDuel` | An automatic inspect of the challenger, when a unit in sight has the name |
| `PLAYER_REGEN_ENABLED` | `addon:OnInspectRegen` | Combat's end moves the inspect queue on |
| `INSPECT_ACHIEVEMENT_READY` | `addon:OnStatisticsReady` | The achievement comparison we asked for has its answer: the figures are read, some a frame (`modules/InspectStats.lua`) |
| `ADDON_LOADED` | `addon:OnStatisticsAddonLoaded` | Blizzard's achievement window loaded while its panel is to hear none of our answers |
| `PLAYER_EQUIPMENT_CHANGED`, `PLAYER_LEVEL_UP`, `PLAYER_TALENT_UPDATE`, `TRAIT_CONFIG_UPDATED`, `SKILL_LINES_CHANGED`, `MAJOR_FACTION_RENOWN_LEVEL_CHANGED`, `BOSS_KILL` | `addon:OnSelfChanged` | The player's own character is read again soon (`modules/Self.lua`) |
| `PLAYER_ENTERING_WORLD`, `PLAYER_GUILD_UPDATE` | `addon:OnSelfGuild` | The same, and "no guild" is not believed for `NS.StoreKeep.LOOK` seconds |
| `UNIT_NAME_UPDATE`, `UNIT_INVENTORY_CHANGED` | `addon:OnSelfUnit` | The same, for the unit `player` alone: a title, an enchant |
| `PLAYER_REGEN_ENABLED` | `addon:OnSelfRegen` | A read of the own character that waited for the fight to end |
| `PLAYER_REGEN_ENABLED` | `addon:OnStatisticsRegen` | Combat's end moves the statistics queue on; shares the event with the inspect cache's row through the dispatcher |
| `LFG_COMPLETION_REWARD`, `CHALLENGE_MODE_COMPLETED`, `PVP_MATCH_COMPLETE` | `addon:OnPartyComplete` | The client says the run is complete, so the party summary is asked for (`modules/PartyRun.lua`) |
| `ENCOUNTER_END` | `addon:OnPartyEncounter` | A won encounter: leaving the instance is now the end of the run |
| `BOSS_KILL` | `addon:OnPartyBossKill` | The same; the client may send both for one boss |
| `PLAYER_ENTERING_WORLD` | `addon:OnPartyWorld` | Into or out of an instance; after the groups' row for the same event |
| `PLAYER_ROLES_ASSIGNED` | `addon:OnPartyRoles` | The roles are read again while the units are there |
| `PLAYER_REGEN_ENABLED`, `PLAYER_ALIVE`, `PLAYER_UNGHOST` | `addon:OnPartyFree` | A summary that waited for combat or death to end; back to life, the minute outside starts again |
| `PLAYER_LOGOUT` | `addon:OnCaptureLogout` | Moves the last time seen of everyone whose nameplate is up (`Store.PlatesNear`) |
| `PLAYER_LOGOUT` | `addon:OnPartyLogout` | Stamps the saved group, so the next session can tell an old one |
| `MODIFIER_STATE_CHANGED` | `addon:OnTipModifier` | With *Only while holding* set, that key fills a known player's tooltip again (`modules/UnitTip.lua`), and Shift does where a line waits for it; otherwise one comparison |
| `PLAYER_ENTERING_WORLD`, `ZONE_CHANGED_NEW_AREA` | `addon:OnFactsPlace` | Another place: `FACTS_READY` goes out, so the open cards are painted again and the kept tooltip lines dropped, since they may name its bosses (`modules/PersonFacts.lua`) |
| `WHO_LIST_UPDATE` | `addon:OnWhoListUpdate` | A `/who` reply: every row is a sighting; the search's own reply is merged and planned on (`modules/WhoRunner.lua`) |
| `GUILD_ROSTER_UPDATE` | `addon:OnGuildRosterUpdate` | The guild list came: taken when a search for one's own guild waits for it (`modules/WhoRunner.lua`); otherwise one clock read |
| `PLAYER_GUILD_UPDATE` | `addon:OnKeepGuild` | The guild of the character logged in is written down for *In your guild*, at each stand-up too; a few seconds later, before the prune, one in no guild is taken off (`modules/StoreKeep.lua`) |
| `ZONE_CHANGED_NEW_AREA`, `PLAYER_LEVEL_UP`, `PLAYER_GUILD_UPDATE` | `addon:OnMyselfChanged` | The Search tab's start page, when it is on show, is painted again on the next frame: its searches show the values of now (`modules/SearchStart.lua`) |
| `ADDON_LOADED` | `addon:OnWhoHookAddonLoaded` | Blizzard's Who list loaded after login is hooked once it is there (`modules/WhoHook.lua`) |
| `ADDON_LOADED` | `addon:OnHooksAddonLoaded` | The Group Finder's applicant painter loaded after login is hooked once it is there (`modules/Hooks.lua`, Retail); shares the event with the row above through the dispatcher |
| `CHAT_MSG_SYSTEM` | `addon:OnHooksSystemMessage` | For a few seconds after a shift-click, the clicked name's `/who` result line printed in chat is read (`NS.WhoHook.ParseLine`) and recorded (`modules/Hooks.lua`); otherwise one comparison |

Every event is registered from `NS.FEATURE_EVENTS` by the stand-up and dropped by the stand-down. One this client
does not know is refused and listed under `rejected` in `/bwho diagnostics`.

## Capture

Each capture event becomes one `NS.Capture.FromUnit(unit, source)`: the unit's facts through
`NS.Compat.UnitPlayer` (nil for a non-player, the player themself, or a secret name or GUID, which
skips the sighting), the player's zone and sub-zone through `NS.Compat.ZoneText`, the exclusions
(`NS.Capture.IsOtherSide` first: a player of the other faction is recorded from no source unless they are in the player's group; then
`NS.Capture.IsExcludedFor`, by zone and source: the never-record list, and in a capital what *In capital cities*,
`capture.cities`, leaves out),
then one `NS.Store.Record` stamped with the character that saw it (`NS.Compat.CharacterKey`). A unit
out of sight (a group member in another zone) is skipped rather than placed in the player's zone. The
`/who` runner hands each row to `NS.Capture.FromWho`, which tests the row's own zone. `capture.who`
and `capture.world` switch the two families off; a stood-down addon records nothing. Each handler is
O(1): nothing walks the store (`tests/test_capture.lua` `capture_handler_o1` counts the VM
instructions at 10 and at 20,000 people).

A unit's title, guild rank and faction (`core/CompatInspect.lua`) go with its sighting, and on Retail the
Mythic+ rating of a target, a group member or an inspected player. They land on the person, not on the
sighting, and a sighting inside the cooldown still refreshes them. A `/who` row has none of them and
changes none. `tests/test_endtoend.lua` follows each from the client's event to both cards.

**In a capital city.** `all` records every source, `skipPlates` every one but nameplates, and `lookups` (the default)
only the players looked up: a `/who` row, a shift-clicked name, the unit menu's entry and *Look up your target*
(`FromUnit` with `byHand`), and an inspect made by hand (`NS.Inspect.ByHand`: ours, or Blizzard's inspect window on
that player). A nearby inspect follows its own source, for a player already known too.

## Groups with you

`NS.Groups.Sync` walks the group's units (`NS.Compat.GroupUnits`, each through
`NS.Compat.UnitPlayer`, in sight or not) and calls `NS.Store.OpenGroup` for each member: a new entry
when none is open, the open one continued otherwise. An entry takes the zone and sub-zone it was formed in;
the first instance it goes into gives its name, difficulty and sub-zone. A member in the session's open set who is no
longer in the group is closed at the pass's time (`NS.Store.CloseGroup`); alone, every one closes.
The first pass of a session also closes each saved open entry (`NS.Store.OpenGroups`) whose member
is gone, at the stamp the logout or the stand-down left on it, so a `/reload` inside a group
continues the entry. The cards read `NS.Groups.For(key)` and `NS.Groups.Count(key)`.
Each full pass ends with `NS.MSG.GROUP_SYNCED`, which the party summary follows.

## Contacts with you

`modules/Contacts.lua` turns a whisper, a group invite, a trade or a duel into one `NS.Store.AddContact`, with the
time, the way it went and the player's zone. What the player sends is read after the fact: the whisper's own echo, the
client's line that an invite went out, and a post-hook on `StartDuel` (a typed name only finds the person, their stored
name stays). The text of a whisper is never looked at.
Within `NS.Store.CONTACT_BURST` (5 minutes) of the last, the next whisper with the same person is counted on the same
entry. In a zone never recorded nothing is kept, of anyone (`NS.Capture.IsExcludedFor`, by hand: the list alone). Someone unknown is made with what the GUID tells of them, and it is no sighting: *Seen* does not rise.
A stood-down addon keeps none, and while a simulation runs only the scenario's own count.

`NS.CardData.Interactions` puts the groups and the contacts in one list, newest first: the cards show three, and their
See all window (`modules/Interactions.lua`) every one. `NS.CardData.Seen` lists the kept sightings, for that window's
*Seen* and for the Whereabouts window (`modules/Whereabouts.lua`).

## The party summary

`modules/PartyRun.lua` follows the group from one `GROUP_SYNCED` to the next (`NS.Groups.Open`) and keeps one
**run**: when it began, what sort of group it is, where, and who was in it from when to when. It is a group in the
open world until it goes into an instance, and then it is named after that. A battleground is a run of its own,
with the people on its roster (`match`). The player's own party stands still meanwhile and goes on after it, so a
first roster of strangers does not end it. The summary is asked for at the first of these:

- the client says the run is complete;
- the player has been out of the instance for a minute (`PartyRun.RETURN`) after a boss died in it, or enters another
  one. The minute does not run for a dead player or a ghost, and starts again as they are back to life, so a corpse
  run is no way out. A battleground needs no boss;
- the group ends: the player is still alone three seconds later (`PartyRun.SETTLE`), or nobody who was in the run at
  the last pass is left in the group. Someone who had left it before does not hold it together.

A person is asked about once in a run. After the ask only the run's end asks again, about those who joined since and
stayed for *Shortest group*, if any; its time is theirs. The same people are a new run when they enter
another instance, or a battleground again after its end or a minute outside. Going back into the same instance is the
same run until a boss killed on an earlier visit dies again, or the client says complete and had said so on an earlier
visit. One complete after a pause for repairs proves nothing. The new run begins as they went in, and lists who left
since then too.

**What holds it.** Combat, the player dead or a ghost, and test mode. The newest summary alone waits (people of the
same run are added to it), and opens as the last of them ends. A simulation has its own root, so a real one waits behind it too.

**The settings.** *Shortest group* is read as the summary is asked for: with nobody there that long,
none is. *Show the party summary* and the switch for that kind of group are read as it is let through, and one they
refuse is dropped, not kept for later. The list is everyone who was there for that shortest time and is still in the
history. With *Tag Tank, Healer and DPS* on, each of them is tagged then
(`NS.Store.AddRoleTag`). The role is the one the group assigned; else the inspected specialization's (Retail); else
DPS for a class that only deals damage (Mage, Warlock, Hunter, Rogue); else, on WoW Forever, Tank or Healer when more
than half of the inspected talent points are in trees of that role; else none.

**A reload.** The run is saved as it goes, for each of the player's characters (`partyRun`, [schema.md](schema.md)),
so another character neither ends it nor goes on with it. The logout, the stand-down and a simulation's start stamp
it. Back within ten minutes (`PartyRun.STALE`) it goes on. A session's first pass drops every character's older than
that, or with no stamp, unasked.

`modules/PartySummary.lua` opens the window, or with *Show as* on *Small notice* a LibKa0s toast for 15 seconds
whose click opens it. It lists those with no stars first, then by name, and that order stays while it is open. Stars,
and a tag taken off are saved at once through the store (`SetRating`, `RemoveTag`); the note and a new tag at Enter or
their box's Save button (`SetNote`, `AddTag`). **Close** only closes. A click on a name opens the full card. `/bwho party` (`PartySummary.Reopen`) opens the session's last
one again, in combat too, or test mode's sample.

**What is being typed** is saved by Enter or the box's Save button alone (LibKa0s-Widgets-1.0's `SaveBox`, through
`NS.MakeSaveBox`). Leaving the box, scrolling, closing the window or opening another summary in it stores nothing and
loses nothing: `modules/Drafts.lua` keeps the text by person and by history, so it is there again, still unsaved, in the
summary and on both cards (a tag on the window card alone: the full card has no "+ tag"). Escape puts the stored note back, and in the tag's box drops the tag. The footer counts the
people with something not saved, in view or not (`PartySummary.DraftsChanged`). A logout or a `/reload` drops the text.
What was typed about a sample person goes with test mode or the simulation (`CardView.LeaveWorld`). A tag just added is
green for two seconds (`Drafts.NEW_SECS`).

**It opens by itself**, so it takes nothing from the player. A window open over the cards stays, and Escape closes that
one first (`NS.Modal.AddUnder`). While a summary or a notice is up the next one waits, the newest alone, until
the window is closed or the notice gone, out of combat and alive. The notice goes when test mode or a
simulation starts or stops.

## The unit tooltip

`modules/UnitTip.lua` adds its lines when the client has filled a unit tooltip: from a tooltip data post call
(LibKa0s-TooltipBlock-1.0's `HookType`), or on a client without one from `GameTooltip`'s `OnTooltipSetUnit`, never
both. Only `GameTooltip` gets them. The player is looked up by the GUID in the tooltip's data, else by the unit's GUID,
else by the unit's name; a creature and an unreadable name with an unreadable GUID get
nothing, and neither does a name whose stored GUID is another character's.

**Who gets lines.** Every player there is something to show of, one met just now too: their gear once an inspect has read
it, a role tag, a note. A line with nothing to show is left out, and with none there is no block. The block opens with the
header all Ka0s tooltip blocks share (LibKa0s-TooltipBlock-1.0's `Header`), the stars on its right. The lines under it are the game's
kind, a label in the client's true gray (its color for poor items) and its value, with no bullets, which are for Better Who's own windows; the tags keep their tones.

**Your own character** has a block too, without the lines about you and somebody else: when you last saw and grouped with them,
how their item level compares with yours, your history, the levels you saw and their guild from your side.

**Which lines, and in what order.** `modules/TipLines.lua` lists them all with their defaults and reads the player's order and
choices. A line is *Always*, *With Shift* or *Never*. Those that wait for Shift are counted on the block's last line, only the
ones with something to say. Every line belongs to a section, General, PvE, PvP or Social, always in that
order under a small heading; a drag moves a line within its section. What `modules/UnitTip.lua` cannot read off the person it asks of `modules/PersonFacts.lua`: how the item
level ranks among the people you inspected, how it compares with yours, empty slots and missing enchants, the guild's members
you met, and the bosses of the place you are in.

**The item level's color.** The share of inspected players of the same level whose item level is lower: gray under a tenth,
then white, green, yellow, orange, and red from 95 in a hundred. White while fewer than 20 were inspected. The counts are made
in slices outside a hover and kept up to date as inspects land (`FACTS_READY` when they are first there).

**Filled again, and what comes while it is up.** Each fill of the tooltip, whoever asks for it, runs the hook and gets
the block; a mark on a tooltip with fewer lines than the block left it with no longer counts. When something of the
player changes while their tooltip is up (`PERSON_UPDATED`: an inspect that landed, a note), the block or the lines it
lacks are added at once and the tooltip shown again, without a refill ([taint.md](taint.md)): out of combat, while the mouse
is on that player (`NS.Compat.PointedPlayer`) and while nothing stands under the block. A new value on a line already there
waits for the next fill.

**An encounter** (`modules/StoreEncounter.lua`) lasts while they keep being seen near you: a sighting from a unit less
than five minutes after the one before (`Store.ENCOUNTER`), or a nameplate that stays up. A `/who` row is no meeting.
`NS.Store.Record` keeps it per person for the session, with when they were last seen before it, so *Last seen* names
the last time before it, and someone new has no such line for as long as you stand together. After a `/reload` a running
encounter is picked up from the kept sightings. In a group it goes back to where the group began. *Grouped* counts every
group and names the last one that ended, or the open one when it is the first.

**Another character of the name.** A unit whose GUID is not the stored one took the name over. The store marks whose the
note, the stars, the tags and the groups are (`person.former`, [schema.md](schema.md)) and deletes none of them. The
tooltip shows the new character only what came after (`NS.Store.Bearer`), until the player rates, notes, tags or marks
*Always keep* under that name again.

**The lines kept.** The client fills a tooltip several times a second, so a person's lines are kept and only added
again. They are dropped when that person changes (`PERSON_UPDATED`; everyone's on nil), a Tooltip setting, the
profile or the skin does, after 60 seconds (`UnitTip.CACHE_S`), at 200 people (`UnitTip.CACHE_MAX`), and at the
stand-down and the stand-up. Nothing here writes to the history.

## The inspect cache

`NS.Inspect.Request(unit, manual)` queues one job per GUID: automatic ones from `modules/InspectWhen.lua` (only out of combat, with `capture.inspect` and `capture.world` on, and not within
`Inspect.TTL`, an hour, of the person's last inspect, or `Inspect.PARTIAL_TTL`, a minute, when that one
ended with slots still loading, unless the player's level has changed since), manual ones from the card ahead of them.
`NS.Inspect.Pump` sends one `NS.Compat.NotifyInspect` at a time, `Inspect.SPACING` (2 s) after the
last one anyone made (the `NotifyInspect` hook), never in combat and never while Blizzard's inspect
window is open; the job's unit is found again by GUID, and a job whose player has gone, cannot be
inspected or is out of range leaves the queue. `INSPECT_READY` is read `Inspect.READ_DELAY` later: the gear
slots' links (`NS.Inspect.GEAR_SLOTS`), the item level, the spec and the talent string where the client makes one go to
`NS.Store.SetInspect`, which keeps them on the person as `inspect` and sends `PERSON_UPDATED`. A slot
whose item has an id but no link yet is `pending`: the client is asked to load the item
(`NS.Compat.RequestItemData`), and the pending slots are read again every `Inspect.RETRY_EVERY` (0.6 s),
`Inspect.RETRIES` (5) times at most, while a unit still holds the GUID, each better read stored. After
the last read the client's inspect is
released. No reply within `Inspect.READY_TIMEOUT` (4 s) ends the flight. The stand-down releases an
inspect in flight and forgets the queue. `Store.Forget` and `Store.Purge` drop what was asked for of that
player, or of everyone (`Inspect.Forget`): one already sent is ignored when it is answered. A forgotten group member is
not inspected by itself again while the group lasts, and someone forgotten outside a group not before a sighting makes
them known again; a request by hand ends either. Turning *Inspect automatically* or *Record in the open world* off drops
the automatic jobs that wait, for inspects and for statistics (`Inspect.DropAutomatic`).

**When, by itself** (`NS.InspectWhen`). A new target at once; the group and the target a second after a roster change,
a ready check, the end of a fight, a won boss or a finished run; the other player of a trade or a duel request. A
target or member who is due but too far away, loading or queued is looked for again: ten seconds later
(`When.LOOK_EVERY`), then after twice as long each time nobody could be asked, a minute at most (`When.LOOK_MAX`).
It is one timer, and it stops once each is read or gone, in combat, with the switches off and at the stand-down. A
target is given up after `When.TARGET_LOOKS` (10), and a player whose inspects stored nothing or ended with an item still
loading `When.MISSES` (5) times running is left to the next of those moments. A look asks for inspects alone, never for
the statistics of someone whose inspect is fresh. A target the store does not know is not inspected by itself where a
target is not recorded, since the inspect would make them known. One made by hand makes them known, but in a zone never
recorded it goes to `NS.Store.ShowInspect`, which holds that one player in memory for the cards and saves nothing.

**Whose figures.** The talent trees and PvP figures come from calls that name no player: they answer for
the client's last inspect. The trees are read only while the last `INSPECT_READY` was this player's and
nobody has asked since. The PvP figures are read only for a flight of our own that nobody took over, once
`INSPECT_HONOR_UPDATE` has come since it was sent; the flight waits for that event `Inspect.HONOR_WAIT`
(1.5 s) at most. The event names nobody, so each inspect sent, by anyone, is counted as owed one for
`Inspect.HONOR_OWED` (10 s): a flight sent while some are owed passes over as many updates before it takes one.

**Nearby players** (`capture.inspectNearby`). A nameplate or the mouse notes a recorded player, the newest
`Inspect.NEARBY_QUEUE` (8), and one is inspected when nothing is queued, `Inspect.NEARBY_SPACING` (10 s)
after the last inspect, out of combat, inside the same TTL and never where `NS.Capture.IsExcludedFor` leaves out that nameplate or the mouse
(a zone never recorded, and by default a capital).
One who has gone is dropped. The inspect is stored with `nearby = true`; a target, group or manual request
takes it over. The prune keeps the newest `NS.Store.NEARBY_CAP` (500), and a session runs one after every
`Inspect.NEARBY_PRUNE` (250) stored.

**The talents one by one.** While the trees may be read, `NS.Talents.Begin` starts from
`NS.Compat.InspectTalentSource` and `NS.Talents.Step` reads 40 nodes a frame, driven by the inspect. The first
read of a class (WoW Forever) or a spec (Retail) also makes its layout, which every later one uses until the
game's build changes. The flight ends once the ranks are in, and `NS.Store.SetInspect` takes them with the rest.
PvP figures that come in between two of those frames are read at the next one. A player forgotten while the read
runs is not stored again by it.

**The statistics** (`capture.statistics`). When an inspect's flight ends, `NS.InspectStats.After(guid, unit)`
queues the player, a raid's worth at most (`IS.QUEUE_CAP`, 40), unless their figures were read within *Re-inspect
delay*. One asked for by hand goes before the others, is never pushed out and has no limit on the wait; the others wait
five minutes at most (`IS.KEEP`). One comparison
runs at a time, a second after the last: `NS.Compat.StartComparison(unit)`, then `INSPECT_ACHIEVEMENT_READY`
naming that GUID, while the unit still holds it. The figures are then read 40 a frame (WoW Forever's list takes three frames), each text turned into a number
(`IS.Parse`: grouped digits, coins as pictures or letters). What the client adds to a statistic is taken out
(`NS.Statistics.Untangle`: WoW Forever's First Aid has the Alchemy in it, BetterWho#13), and the rest is stored in one write
(`NS.Store.SetStatistics`, `PERSON_UPDATED`), unless the player was forgotten meanwhile. The boss kills' ids are a fixed list on
WoW Forever (`defaults/Statistics.lua`), where the client can mark one hidden, likely until your own character has the kill (not proven). On Retail they are listed from the client's
own category once a session, as its comparison window lists them, less the titles that name no place. Someone read with an
older list (`NS.STATISTICS_REV`) counts as not read, so they are asked for once more at the next chance, at the same pace
as anyone. Nothing is asked for in combat, with the achievement or statistics window open, or while
someone else's comparison is up (the comparison hook tells); a read those interrupt goes back into the
queue. An answer that does not come in 5 seconds is given up, and nothing but a request by hand asks that player again
for ten minutes (`IS.RETRY`). Afterwards the
comparison is let go, unless it is no longer ours. The stand-down drops the queue.

**Your own character** (`modules/Self.lua`) is stored as an inspected player is, through `NS.Store.SetInspect`,
`SetStatistics` and `Record`, but read from the client's own calls: no inspect is sent, and none of the switches above rule it.
A read starts `Self.DELAY` (2 s) after the first event and `Self.SPACING` (10 s) after the last read at least, waits out a fight, test
mode and a simulation, and takes the talents and the statistics 40 a frame. Items still loading are asked for again as an inspect's are.
Talents placed and not applied yet are not read. Opening its card, the full one or the window's, reads it again at once. A profession's
statistic keeps the skill of the last login (the owner, 2026-12-31), so the skill list's rank (`NS.Compat.OwnSkillRanks`) is taken where it is
higher. It has one sighting a day, and one for a new level or guild, none in a zone never recorded.
A `/who` row of yours is not recorded. Forgotten, it stays out until the next login, a **Rescan**, or its card is opened again. `NS.PartyRun` leaves
it out; the recruiting list leaves out all your characters.

## The /who search

`NS.WhoRunner.Start(textOrSpecs)` (a click or a typed line: `SendWho` needs a hardware event) parses
the text with `NS.WhoQuery.Parse`, fills in its words (below), asks for the reply on the list (`NS.Compat.SetWhoToUi(true)`) and
sends the first query with `NS.Compat.SendWho(NS.WhoQuery.Format(spec))`, arming a
`WhoRunner.TIMEOUT` (5 s) timer. `WHO_LIST_UPDATE` reads the rows (`NS.Compat.WhoCount`,
`NS.Compat.WhoInfo`), hands each to `NS.Capture.FromWho` and merges it into the results by
`NS.Store.Key`. A reply at the cap (50 rows, or a total above the rows shown) goes to
`NS.WhoPlanner.Split` with its rows: a level range is cut where the reply's own levels divide most evenly, a
single level split by race, then by class, and one level with a class and a race is the floor (`floorHit`). A race in
the reply that the client's list lacks means class first, and that race is asked for by name after it. The parts go to
the head of the queue; `NS.WhoRunner.Continue` (the Continue button, a click) sends the next once the reply is in and
`WhoRunner.GAP` (5 s) has passed since the last send. A search started inside the gap is set up, noted under Recent
and not sent: it waits for Continue too. The Search tab counts the seconds down (`State().wait`) with one timer that
lives only while there is something to count and the tab shows; no timer ever sends. No reply
within the timeout puts the query back, offers it again as **Try again** and says so in chat; a late reply before
that still counts. `State().noAnswer` names the part without an answer, after Stop and the stand-down too, and `State().notAsked` the
parts never sent; a search whose parts were all answered has neither. Once a query is settled (its reply taken, its timeout, Stop, Clear) the runner
puts the routing back where Blizzard keeps it (`NS.Compat.RestoreWhoToUi`: on the list while Blizzard's Who
list shows, in chat otherwise; BetterWho#1). The runner sends `WHO_PROGRESS(i, n, found)`, `WHO_RESULTS` and
`WHO_DONE(floorHit)`; the Search tab (`modules/SearchTab.lua`) hears all three and repaints its progress
line, its Continue and Stop buttons and its list, read from `NS.WhoRunner.State` and
`NS.WhoRunner.Results` (filtered, sorted and grouped there, never sent again). Seen and Info come from the
store: *new* is someone with no note, stars, tag of your own or group first seen after the search began. **Clear** drops the search,
even one waiting for a reply, its results and its filters, and shows the start page. A reply that cannot be the waiting query's (a row outside its levels, or of
another class or race when it names one) counts as one no search asked for. A reply no search asked for (Blizzard's Who list, another addon) is recorded
as sightings and never merged. The stand-down drops the search and keeps its results and what was missing.

### One's own guild

A search whose every query names the player's own guild by its whole name, with at most levels or a class besides
(`NS.GuildRoster.Covers`), sends no `/who`. The runner asks for the guild list (`NS.Compat.RequestGuildRoster`) and
waits up to the reply timeout for `GUILD_ROSTER_UPDATE`; a list updated in the last 10 seconds
(`WhoRunner.ROSTER_FRESH`) is taken on the next frame, since the client asks the server no sooner. `NS.GuildRoster.Read` answers every
member online, and each goes to `NS.Capture.FromWho` as a `/who` row does (source `who`, the same settings), the race and sex from
the history where it knows them. An update whose argument says the client may ask again is asked for again, and is
taken at the timeout when no other followed. No list, or one with a member that cannot be read, ends in
`State().lost`: the green button then sends the same search as a `/who`. The player's *show offline* choice is never touched.

## The /who hooks

`modules/WhoHook.lua` (spec §3.1, §3.6; the taint reasoning in [taint.md](taint.md)). `SlashCmdList.WHO`
is wrapped once (`NS.Compat.SetSlashWho`), the first time *Replace /who output* (`hooks.who`) is on
with the addon up. A typed `/who` with the setting on opens the window and calls `NS.WhoRunner.Start`
with the line (an empty one with Blizzard's default query, `NS.Compat.DefaultWhoQuery`); off, stood
down or refused by the runner, the wrapper sends the line itself (`NS.Compat.SendWho(text, "Chat")`;
an empty one sends the default with `SetWhoToUi(true)`, so Blizzard's list opens on its own reply)
and never calls Blizzard's handler; a word with nothing to fill in is said in chat and nothing is sent. With the game's Who list switched off it sends nothing. While the setting is on and
Blizzard's Who list is shut, the frame that hears `WHO_LIST_UPDATE` (`NS.Compat.WhoListFrames`) is
taken off the event, so a Better Who reply cannot pop it; the list's OnShow and OnHide hooks, the
stand-down, the stand-up and a profile change re-sync that (`NS.WhoHook.Sync`). Each `WHO_PROGRESS`
opens a quiet window (the reply timeout plus two seconds while a reply is awaited, two seconds after
one) in which one `CHAT_MSG_SYSTEM` filter drops the chat's `/who` result lines and total, matched
from the client's own GlobalStrings. The list's OnShow with `hooks.whoFrame` on opens Better Who
docked beside the list's window (`NS.Window.DockBeside`); the dock is never saved.

## The full card's ways in

`modules/Hooks.lua` (spec §3.2 to §3.5; the taint reasoning in [taint.md](taint.md)). Every hook
turns a name into a person key (`NS.Store.Key`) and calls `NS.Popup.Show(key)` (`modules/Popup.lua`; the main
window's card only on an install without it). The popup opens at the screen's center each time, in front of
the windows of its layer, and asks for one manual inspect when the person is a unit in range. A shift-clicked `player:` link with no chat edit box or name dialog open
(`hooks.shiftClick`) opens the card; the game's own exact-name `/who` from the same click is
recorded by the runner's `WHO_LIST_UPDATE` handler when its reply goes to the list, or, when it
prints in chat, from that result line (`CHAT_MSG_SYSTEM`, `Hooks.REPLY_WINDOW` seconds after the
click, through `NS.Capture.FromWho`). The chat-name menus (`hooks.chatMenu`) and the
unit-frame menus (`hooks.unitMenu`) carry a **Better Who** entry for a player, your own frame's menu included; on an
inspectable unit it also calls `NS.Inspect.Request(unit, true)`. On Retail each Group Finder
applicant row (`hooks.applicant`) carries a look-up button. Each of them asks about a real player, so it ends
test mode, or stops a running simulation, before the popup opens (`Hooks.Open`; confirmed by the owner,
2026-12-26). On a unit, the menu entry and the *Look up your target* key (`Hooks.LookUpTarget`) also record a
sighting (`NS.Capture.FromUnit`). On yourself, the menu entry and the key open your own card and read you again (`NS.Self.Rescan`).

Another addon has a way in too: `BetterWho.API.v1.OpenCard(name)` (`modules/API.lua`) goes through `Hooks.Open`, with no
`/who` and no sighting ([ARCHITECTURE.md](ARCHITECTURE.md#public-api)).

## The prune

Every stand-up (login included) arms `NS.Capture.SchedulePrune`: ten seconds later
`NS.Store.Prune(now, 4)` runs one slice a frame until it answers done (spec §6.5). The stand-down's
`CancelAllTimers` stops it; the next stand-up resumes the same pass. In combat no slice runs, the first or a
later one: the prune looks again every five seconds and goes on where it was.

The capital clean-up (`modules/StoreClean.lua`) is the player's own: Data > History's button counts first, asks,
then steps through everyone a slice a frame, waiting out combat, and says `PERSON_UPDATED(nil)` once at the end.
It refuses in combat, in test mode, in a simulation, while stood down and while one is already working. The
stand-down drops it where it is; running it again does the rest.

## The stand-down

Writing `enabled = false`, or a perf capture's hold, runs `NS.StandDown`: every event, timer and bus
registration dropped, the sim stopped and its panel closed, test mode ended, the window hidden, and
the open group entries stamped (`NS.Store.StampGroups`) and the session's open set forgotten, the party
summary closed and the group it followed stamped, the unit tooltip's post call taken out and its kept lines dropped, and
Blizzard's Who list given its `WHO_LIST_UPDATE` back, the chat filter taken out (the typed `/who` is sent to the game as typed, never through Blizzard's handler). The
stand-up replays the bus record and re-registers from current state (slash-commands-§7).

## Test mode and the simulator

`/bwho test` turns test mode on: `NS.TestData.Enter` builds the sample world into a scratch root,
lays it over the store (`NS.Store.Overlay`) and a sample search over the runner (`NS.WhoRunner.Preview`),
and says `PERSON_UPDATED(nil)`, so every tab re-reads; the window opens with the test strip under its
title bar. The full card and the windows over the cards show the same strip while they are open
(`NS.Window.AddStrips`, `ShowStrips`). The capture engine (`Record`, `SetInspect`, the group writes, `Prune`) keeps writing the
real root underneath. Combat, the stand-down, a second `/bwho test` or a real
player opened from chat or a menu ends it: `NS.TestData.Exit` takes
both layers away and the window it opened closes. Test mode refuses to start while a simulation runs.

`/bwho sim` opens the simulator's panel; `/bwho sim start who|guild|world|group|party|scan` (or the panel) starts a
scenario, which refuses while stood down, in test mode, in combat, in an instance or in a group. The
start attaches a fresh scratch root (`NS.Store.Attach`) and builds the session's world; each step
changes the world and fires the client's events through `NS.Sim:Fire`, which `NS.SimHost.Deliver`
hands to the `NS.FEATURE_EVENTS` handlers, so the real capture, runner, planner, groups and inspect
code records into the scratch. The stop attaches the real root again and clears the runner, the open
group set and the inspect queue. While one runs the sim strip docks under the title bar of the same windows. `party` moves the groups' clock on by 72
minutes (`NS.Groups.now`), and the stop puts the real one back and lets through a real group's summary that waited.
`group` ends on a tooltip of Better Who's own (`BetterWhoSampleTip`) with the tooltip's lines about the tank, since
the panel's buttons use the game's.

## The character card

`modules/CardData.lua` reads one person through `NS.Store.Person`, `NS.Store.SeenCount` (the *seen*
figure) and `NS.Store.Sightings` (Whereabouts' *Often in* and the last sub-zone), `NS.Groups.For` and `NS.Groups.Count` (Interactions, *Grouped N×*), `NS.Statistics.For` (Professions, Statistics, PvE, and PvP's battlegrounds and, where the inspect brought none, its kills), `NS.Talents.For` (Talents), `NS.SearchTab.Known`
(*New to you*: not seen before today) and, on Retail with Raider.IO loaded, `NS.Compat.RaiderIOProfile`; it writes nothing. The header's name wears
the stored title through `NS.Store.Titled`, the only reader of one, and falls back to the plain name where the
two do not fit. Under the guild stand five stars (`NS.Stars`, `core/Stars.lua`): a click saves that many through
`NS.Store.SetRating`, and a click on the last one lit clears them. Talents and the rest of PvP come from the last inspect's `trees`, `ranks`, `talents` and `pvp`, each with its own date when it was
kept from an older inspect than the gear (`treesT`, `pvp.t`); the M+ tag from
Raider.IO, else the person's own `mplus`.
`modules/CardView.lua` draws its pieces (the header, the tags, the four figures, the gear, the talents, the
whereabouts, the note) and `modules/CardSections.lua` stacks them: one column (`CS.ORDER`) in the window card and in a stranger's
full card, rows of two blocks (`CS.ROWS`) in everyone else's (`CS.IsWide`): Talents beside Professions, Statistics beside PvE,
Whereabouts beside PvP, the others across the card. Each block keeps its place, at least as high as
the most it usually holds; more than that moves the next row down. A new section goes in both lists. In one column: the gear, the
talents, the professions, the statistics, PvE, PvP, the whereabouts, Raider.IO, Interactions, the note, the actions.
`modules/Card.lua` shows them in the right pane, with the line that adds a tag and the mark that pops the card
out; `modules/Popup.lua` in the popup, its own Open in History among the actions. Both write only through the store's setters
(`SetRating`, `SetNote`, `AddTag`, `RemoveTag`, `SetKept`, `Forget`) and `NS.Inspect.Request(unit, true)`; each write fires
`NS.MSG.PERSON_UPDATED`, which repaints the shown card (`modules/MainWindow.lua`) and an open popup. A note or a tag is
saved by Enter or its Save button alone; until then it stays with the person it was typed for (`modules/Drafts.lua`), whoever
the card shows next, and both cards and the party summary show it alike. Whisper, Invite, Add
friend and Ignore go through `NS.Compat` and store nothing.

**What was read.** `NS.CardData.Build` hands the inspect, the statistics and the sections to `NS.ScanState.Of`, which says of
each part whether there is something to draw, it was read and is empty, it was not read, or it is turned off (`model.scan`).
A block with nothing to draw says which. `modules/ScanBar.lua` names what is missing in a bar under the header, or
what is being read (`NS.Inspect.IsReading`, `NS.InspectStats.IsAsked`, `NS.Self.IsReading`). Its Rescan is the card's own
(`NS.Card.Run`), there only while the player is the target, the focus or a group member and in range (`NS.Inspect.InReach`,
never asked in a fight). A one-second timer looks again while such a bar is on the screen; it paints on a change alone and
sends nothing. A stranger's card has the bar and no blocks. With *Read statistics when inspecting* off, the
professions, the statistics and PvE say that they are turned off, and the scan is complete without them.

The header stands still on both cards and the rest scrolls under it (`CardView.Scroller`'s `SetHead`).

**See talents** is a link the game opens itself (`modules/TalentLink.lua`) when `NS.CardData` has a stored build no older than
the trees shown, `NS.Compat.TalentBuildLink` finds it written in the version this client reads and for the talent trees of now (the hash it carries), and there is no fight. Otherwise,
as in test mode, a simulation, or for a build kept from an older inspect, it opens Better Who's own window.

**See all**, **See gear** and that **See talents** open a window over the cards (`modules/Modal.lua`), one at a time:
`modules/Interactions.lua`, `modules/Whereabouts.lua`, `modules/GearWindow.lua`, `modules/TalentWindow.lua`, `modules/StatsWindow.lua`.
The gear window draws `NS.CardData.Gear` and a picture: the player once they are a unit the client draws (target, focus or
group; never the mouse's), kept after they go; until then one's own character in the stored items. Each slot's level has the color of its rank
among that slot of the players inspected at the level (`modules/SlotRanks.lua`), counted in slices once the window is open; what the
client does not hold yet is looked at again each second, until five looks in a row bring nothing new. The statistics window
adds `NS.Statistics.Sheet`, what no card shows: WoW Forever's reputation, gear, collection, duels and battlegrounds. Each reads the same model whole,
repaints on `PERSON_UPDATED`, and closes when the person is gone from the history in view, or when the window
its card is in closes or folds (`NS.Modal.OwnerGone`).

**What `NS.PersonFacts` knows** is on both cards as in the tooltip: the item level's color and yours beside it, the gaps on the gear's
slots and counted in its heading, the guild's members met, the guild they left, the bosses of the place you are in first in
PvE, and your past in one line over the interactions. What has nothing to say takes no room. An open card is painted again on
`FACTS_READY`: when the counts are there, and when you enter another place.

## The History tab

`modules/HistoryTab.lua` lists one row per player, their newest sighting that passes the filters: Last seen,
Player, Lvl, Race, Class, Guild, Zone (the sub-zone after it), Rating (your stars), Seen (the lifetime count), Info (an eye once
inspected) and, in a window wide enough for both, Source and Seen by, the last in the class color `NS.Store.CharClass` has for that
character. It reads every sighting through `NS.HistoryView.NewGather`, which steps
`NS.Store.Walker` one slice a frame (*How a tab reads*, below), marks each
level-up before the filters, keeps each player's newest sighting the live view's filters pass, counts the rest, and collects what each filter
menu can offer (the Guild and Zone menus open by letter past twenty names, `NS.LetterMenu.Rows`); then the rows are sorted (`NewOrder`), grouped (`NewItems`) and the store sized
(`NS.Store.StatsWalker`) in steps of their own, and only then does the read land. A filter change starts
a new read; a sort, grouping or fold re-orders the rows in hand, a step a frame as well. The Rating filter takes that many stars
or more, or not rated, and the export has the stars as a number. Each
`NS.MSG.PERSON_UPDATED` marks the rows stale and, while the tab is on show, times one re-read two seconds
on, or three times as long as the last read took when that is longer. The row menu writes only through the store (`NS.Store.DeleteSighting`, then a new gather; Forget
player through the card's `BETTERWHO_FORGET` confirm) and `NS.Compat.SendTell`; Save and Reset write
`profile.savedViews.history` (`modules/HistoryView.lua`). Export hands LibKa0s-Export-1.0's modal the
players on show, or a stepped gather of everyone; nothing leaves the player's own clipboard.

## How a tab reads

The History, Insights and Guilds tabs read a large history through `NS.Reads.New` (`modules/Reads.lua`), over
LibKa0s-Stepper-1.0: one step of `NS.Store.CHUNK_MS` a frame, the first in the frame after the paint that asked.
What fits one step (`NS.Reads.FitsOneStep`, `NS.Store.CHUNK_PEOPLE` people) is read inside that paint. A pane with no
rows yet shows the library's loading state (`NS.SetLoading`, `W.LoadingState`), and the repaint with the rows takes it
down.

- **In a fight** no large read runs. `PLAYER_REGEN_DISABLED` and `PLAYER_REGEN_ENABLED` repaint an open window
  (`addon:OnReadsFight`, `OnReadsFightOver`). A tab whose rows answer its filters keeps them and puts any re-read off
  until after; one without them says "Paused while you are in combat" and what comes when the fight ends. A read under
  way when the fight starts goes on from where it was. History still sorts, groups and folds the rows in hand, and a
  sighting deleted or a player forgotten leaves them; the guild list still sorts, a guild that fits one step still opens,
  and a recruit just contacted leaves the recruits. Cards, the popup, tooltips, capture, `/who` results and the exports
  do not go through here and work as ever.
- **Off screen** nothing is read: a tab's pane going out of sight stops its read, and coming back goes on with it.
- **Test mode or a simulation** starting or ending changes what the store reads (`NS.Store.World`): each tab drops what
  it read from the other one at its next paint, so a fight that ends test mode leaves no sample rows behind.
- **The stand-down** cancels every read, the ones waiting out a fight too.

## The Insights tab

`modules/InsightsTab.lua` tallies the figures through `NS.Insights.NewFigures`, which walks the store with
`NS.Store.Walker` one slice a frame and hands each slice to a tally (`NS.Insights.NewTally`): the
person fields as the History gather reads them (`NS.HistoryView.Enrich`), then counters only for the sightings the tab's own view (`savedViews.insights`, the Rating filter included) keeps. The
tally keeps no rows. Sightings are counted one by one; what belongs to a person (their groups with you,
their trees or spec, the day first seen) counts once each. When it ends, the store's size is read a step a frame (`NS.Store.StatsWalker`); when
the figures land, the tab, which spans the window with no right pane, lays the tiles, the heatmap
and the bar sections out through
LibKa0s-Charts-1.0 (`NS.Charts`, `core/ChartsSetup.lua`; the heatmap is the
context's `renderHeatmap`). A filter change starts a new tally; each `NS.MSG.PERSON_UPDATED` marks the figures
stale and, while the tab is on show, times one re-read two seconds on, or three times as long as the last read took when that is longer. The most seen tile's and a most
grouped player's card opens on the History tab. The tab writes nothing but
`profile.savedViews.insights` (Save and Reset); Export hands the modal the figures on show.

## The Guilds tab

`modules/GuildsTab.lua` tallies the guilds through `NS.Guilds.NewWalk`, which walks the person summaries with
`NS.Store.PeopleWalker` one slice a frame: each guild's member keys, its first seen, how many of them grouped with you,
where most were last seen, and who joined and left in the last 30 days. The list, the selected guild's detail and the recruiting view's rows are read
from that tally and the members' live summaries once a paint asks, a step a frame (`NS.Guilds.NewList`, `NewDetail`, `NewRecruits`),
so a filter or a contacted mark repaints without a new tally; each `NS.MSG.PERSON_UPDATED` marks the
tally stale and, while the tab is on show, times one re-read two seconds on. Whisper and Guild invite
write the person's contacted mark through `NS.Store.MarkContacted`; Whisper hands the chat box the
recruit message (`profile.recruit.message`) and sends nothing. **/who all of <guild>** hands the Search
tab a `g-"<guild>"` search (`NS.SearchTab.Submit`, the `/who` runner; one's own guild comes from the guild list). Leaving the tab drops the selected
guild.

## The start page and the saved searches

With no search in hand the Search tab shows `modules/SearchStart.lua`'s page: `NS.Saved.List`
(`global.saved`, reached through `NS.Store.SavedSearches`) and `NS.Saved.Recent` (`global.recentSearches`:
`NS.WhoRunner.Start` notes every search that really started, a typed `/who` included, and stamps what it found when it is done). A search puts its
results in the page's place; Enter or Search on an empty box, or the box's clear mark, goes back
(`NS.SearchTab.ToStart`), never while one is running; the Clear button does at any time. A saved row runs, edits
and, asked first, deletes its search; a recent row runs, saves (the builder at its name question) and removes
it; Clear all asks. A saved row's click shows it in the right pane
(`modules/SavedDetail.lua`: Run now, Edit, Delete, the figures, the new names, the two options).

**Build…**, **Save** and a saved search's **Edit** open `modules/SearchBuilder.lua`'s window over the body.
Its fields become one spec, `NS.WhoQuery.Format` writes the text it sends on every key, and Search calls
`NS.WhoRunner.Start` straight from the press, closing the window only after the send. Save asks for the
name, then calls `NS.Saved.Create`, or `Rename` and `Edit`. The guild and zone suggestions are counted
from the people summaries, a step a frame, as the window opens. It closes with the window, on a fold, a
tab pick and the stand-down, and when the store's root is swapped under it.

**The words that fill themselves in** (`modules/SearchWords.lua`): `$myguild$`, `$myzone$`, `$mylevel$`, `$myclass$`,
`$myrace$`, and `$mylevel-3$` or `$mylevel+3$` with any number, held between 1 and the level cap; capitals do not matter.
`NS.WhoQuery` reads and writes them like any other value, so the box, the Build window and a saved search keep the words.
`NS.WhoRunner.Start` fills them in once, field by field, before anything is sent: the `/who` and Recent have the values
(`State().asSent`), the search in hand the words (`State().search`). A word with no value now, or a `$` that belongs to no
word, refuses the search and says why: in chat for a typed one, in the tooltip of a **Run** or **Search** that is off for
the others. A saved search with words keeps what its last run sent (`ran`) and on which realm and side (`ranAt`); a run that sends something else, or is sent elsewhere, is a first run.

The five default searches are put after the saved ones once per history (`NS.Saved.AddDefaults`): by the schema's step 7
for the real one, and as test mode and a simulation build theirs.

A Run (a click: a saved row's Run, the detail's Run now, a pinned row in the Search tab's Filter menu, or the login
reminder's chat link, which `modules/Hooks.lua`'s `SetItemRef` post-hook hands to `NS.Saved.OnItemRef`)
starts the terms in `NS.WhoRunner`, puts the saved filters on the Search tab and opens it; the rest of the
run is the Search tab's Continue clicks. On `WHO_DONE` for that run (`modules/Saved.lua`'s own bus target),
`NS.Saved.Commit` compares the results that pass the saved filters with the last run's people and stores
the delta, the count, the queries and the time on the entry. The login reminder prints one line per search
with the option on, at the first stand-up of the session, and sends nothing.
