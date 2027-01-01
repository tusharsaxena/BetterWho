# Schema — Ka0s Better Who

`BetterWhoDB` (AceDB-3.0) and `BetterWhoPerfDB` (LibKa0s-Perf-1.0's captures). Every default lives in
`defaults/Profile.lua`; every setting is written through `NS.SetByPath` (`settings/Schema.lua`); state a
module owns is written by the owner named below.

## Profile

| Path | Default | Written by |
|---|---|---|
| `enabled` | `true` | the Enable row, `/bwho enable` and `/bwho disable`, the launcher's Enabled entry |
| `scale` | `1` | the Master scale slider |
| `alpha` | `1` | the Master opacity slider |
| `locked` | `false` | the Lock frame row, the lock mark, `/bwho lock` and `/bwho unlock`, the launcher |
| `general.fade`, `general.fadeIn`, `general.fadeOut` | `true`, `0.2`, `0.2` | the Window tab |
| `general.toolScale` | `1` | the Window tab's *Tool window scale* (0.5 to 2), read by the library for the size of its own windows (LibKa0s#167) |
| `window.minimized` | `false` | the minimize mark (`modules/Window.lua`) |
| `window.tab` | `"search"` | the window's active tab, one of `NS.MainWindow.TABS`: a tab click and `NS.MainWindow.Open(tab)` (`modules/MainWindow.lua`, its only writer); an unknown value reads as Search |
| `search.sort`, `search.desc`, `search.groupBy` | `"name"`, `false`, `"none"` | the Search tab's column headers and its Group by menu (`modules/SearchTab.lua`, the only writer of these three): the sort column (one of `NS.SearchTab.COLUMNS`' keys), its direction, and the grouping (none, guild, zone or class); an unknown value reads as the default |
| `skin.*` | `source` `"ka0s"`, `skin` the library's per-client default, `ignorePanel` `true`, `ignoreFonts` `false`, `font` `""`, `texture` `""`, `outline` `"hud"`, `pickerSeen` `false` | the Skin tab and the first-run picker |
| `search.replyTimeout` | `5` | Search > General's *Reply timeout (seconds)* (2 to 30); cached on `NS.WhoRunner.TIMEOUT` (seconds before a reply counts as lost) and `NS.Hooks.REPLY_WINDOW` (that plus 2) by `NS.PageRows.ApplyCache` |
| `recruit.message` | `"Hi {name}! My guild is recruiting. Would you like an invite?"` | Recruit > Message's *Recruit message*; read by `modules/Guilds.lua`: what the recruiting view's Whisper types into the chat box, `{name}` standing for the player's name; never sent by itself |
| `party.enabled`, `party.show` | `true`, `"window"` | Party Summary > General's *Show the party summary* and *Show as* (`"window"` or `"notice"`); read by `modules/PartyRun.lua` as a summary is asked for, and by `modules/PartySummary.lua` as it shows |
| `party.dungeon`, `party.raid`, `party.world`, `party.battleground` | `true` each | Party Summary > General's four switches under *For these groups*; read by `modules/PartyRun.lua` as a summary is asked for |
| `party.minMinutes` | `2` | *Shortest group (minutes, 0 = any)* (0 to 30): a shorter group is not asked about, and a player who was in the group for less is left off the list |
| `party.roleTags` | `true` | *Tag Tank, Healer and DPS*: the members a summary lists get an automatic tag for their role (`NS.Store.AddRoleTag`) |
| `tooltip.enabled`, `tooltip.combat`, `tooltip.modifier` | `true`, `true`, `"none"` | Tooltip > General's *Show in unit tooltips*, *Show in combat* and *Only while holding* (`"none"`, `"shift"`, `"ctrl"` or `"alt"`); read by `modules/UnitTip.lua` at each tooltip |
| `tooltip.rating` | `true` | Tooltip > General's *Show rating*: the stars beside the block's title |
| `tooltip.order` | `{}` | the order of the tooltip's lines, a list of the ids of `NS.TipLines.CATALOG` (`modules/TipLines.lua`), written by a drag in the list on Tooltip > General. The sections (General, PvE, PvP, Social) stand in a fixed order whatever the list says: it orders the lines inside each. Empty is the catalog's own order. An unknown id is skipped, and a line not in the list stands after the one it follows in the catalog. A line one client lacks keeps its place for the other |
| `tooltip.when` | `{}` | when each line shows, `{ [id] = "always" / "shift" / "never" }`, only where it is not the line's default; `NS.TipLines.SetWhen` writes a fresh table through the seam. Both rows have no control of their own (`skipRender`): the list is theirs. Every `tooltip.*` row calls `NS.UnitTip.ApplySettings()` after a change, and so does `NS.PageRows.ApplyCache` on a profile event: it forgets the lines kept |
| `capture.cooldown` | `3600` | Capture > General's *Sighting cooldown (seconds)* (300 to 86400); read by `modules/Store.lua` |
| `capture.who`, `capture.world` | `true`, `true` | Capture > General's two Record switches; read by `modules/Capture.lua`: record `/who` rows, every unit source |
| `capture.cities` | `"lookups"` | Capture > General's *In capital cities* (`"all"` Everyone, `"skipPlates"` Everyone but nameplates, `"lookups"` Only players you look up); read by `NS.Capture.IsExcludedFor` for the zones of `defaults/Capitals.lua`. A `/who` row, a look-up and an inspect by hand are recorded there whatever it says; in a zone never recorded none of them records anybody new. Contacts do not ask it |
| `capture.zones` | `{}` | Capture > Never record (`NS.PageRows.AddZone`, `AddCurrentZone`, `RemoveZone`, each a fresh list through the seam); the zones never recorded, by name, compared without case; read by `modules/Capture.lua`. There no sighting is stored, no contact is kept (`modules/Contacts.lua`), and an inspect of a stranger is shown from memory and not kept (`NS.Store.ShowInspect`). Someone already known is still updated by an inspect, and groups with you are kept |
| `capture.inspect` | `true` | Card > Inspecting's *Inspect automatically*: the target and group members, out of combat; read by `modules/Inspect.lua` (the card's manual inspect ignores it) |
| `capture.inspectNearby` | `true` | Card > Inspecting's *Inspect nearby players*, under *Inspect automatically*: the players on nameplates and under the mouse too, when no other inspect waits; with `capture.inspect` and `capture.world` cached as one flag, `NS.Inspect.NEARBY_ON`, by `NS.PageRows.ApplyCache` (each row's onChange), which `NS.Inspect.Nearby` reads |
| `capture.statistics` | `true` | Card > Inspecting's *Read statistics when inspecting*, under *Inspect automatically*: after each inspect, the player's statistics through the game's achievement comparison; read by `modules/InspectStats.lua` |
| `capture.reinspect` | `3600` | Card > Inspecting's *Re-inspect delay (seconds)* (300 to 86400); cached on `NS.Inspect.TTL` by `NS.PageRows.ApplyCache`: an automatic inspect inside this many seconds of the person's last one is not sent |
| `hooks.shiftClick`, `hooks.chatMenu`, `hooks.unitMenu`, `hooks.applicant` | `true` each | Card > Opening the card's four rows (the applicant row on Retail only), each calling `NS.Hooks.Sync`; read by `modules/Hooks.lua`: a shift-clicked player name in chat opens the full card, the **Better Who** entry on the chat-name menus and on the unit-frame menus, the look-up button on Group Finder applicants (Retail only) |
| `hooks.who`, `hooks.whoFrame` | `true`, `true` | Search > General's two switches, each calling `NS.WhoHook.Sync`; read by `modules/WhoHook.lua`: *Replace /who output* (a typed `/who` runs in Better Who, Blizzard's Who list and the chat's `/who` lines stay quiet while it searches) and *Open beside the Who list* |

## Named non-setting state

- `profile.window.point` and `profile.window.size`: the drop point and size, no default (the window
  opens centered at `C.WINDOW`'s size, 1200 x 660, which is also its least; a stored size under that opens at the least and is
  left as it is in storage; either size is cut to the screen when it opens, and the width to the room right of
  Blizzard's Who list when it opens docked beside it, never in storage; with less than 1200 of room there it
  opens at its own place). Owner and only writer: `modules/Window.lua`
  (a title-bar drag's end, a resize's end, which stores only the axis it moved, Reset position).
- `profile.party.point`: the party summary's place, `{ "TOPLEFT", "BOTTOMLEFT", x, y }` in its own scale, no default (it opens at
  the screen's center). Owner and only writer: `modules/PartySummary.lua` (a title-bar drag's end, Reset
  position). `core/Place.lua` reads and applies both places.
- `profile.party.noticePoint`: the place of the party summary's small notice, `{ point, relativePoint, x, y }` in the
  screen's own units, no default (it comes up at the top center, 160 px down, the library's place for a toast). Owner and only
  writer: `modules/PartySummary.lua` (a drag's end, Reset position).
- `profile.savedViews[tab]`: the History and Insights tabs' saved views (`history`, `insights`), each
  `{ groupBy, sort, desc, date, source, zone, class, level = {lo, hi}, guild, noGuild, by, seen, info,
  rating, search }`, no default (a tab without one opens on the stock view: every sighting, newest first); `seen` is
  Times seen (`"once"`, or 2, 5, 10 or 20 for that many and more) `info` Inspected (`"yes"` or `"no"`) and `rating` the least number of stars (5 to 1, or `"none"` for not rated), a
  damaged value of any of them dropped; `sort` is one of `NS.HistoryView.SORTS` (a stored `date` or `time` opens as
  `when`, `subzone` as `zone`); `groupBy` is `none`, `guild`, `zone`, `day` or `source` (a stored `player`, from
  before the list had one row a player, opens as `none`); the table goes
  when its last slot does. Owner and only writer: `modules/HistoryView.lua` (Save and Reset; test mode
  writes nothing). The live views are session-only.
- `NS.State.debug` and `NS.State.testMode`: session-only, never saved (`core/State.lua`).

## Global

| Path | Default | Notes |
|---|---|---|
| `schemaVersion` | `0` | raised by the migration runner to `NS.SCHEMA_VERSION` (12) |
| `retention.sightingsDays`, `retention.peopleDays`, `retention.perPerson` | `90`, `365`, `50` | account-wide (the owner's ruling of 2026-12-25), so every character and profile prunes by the same limits; Data > History's three rows (1 to 365 days, 30 to 1825 days, 5 to 500; a lower value asks first, `BETTERWHO_SHORTEN`); read by `modules/Store.lua`'s prune and record. A profile reset or copy leaves them alone |
| `retention.keep.grouped`, `.groupedMin`, `.contact`, `.guild`, `.inspected`, `.often`, `.oftenMin` | `true`, `1`, `true`, `false`, `false`, `false`, `10` | who the prune never deletes, however long unseen (the owner's ruling of 2026-12-27), account-wide like the limits; Data > History's *Never delete* (1 to 50 groups, 2 to 200 times seen; keeping fewer asks first when it would delete someone, `BETTERWHO_KEEP_LESS`); read by `modules/StoreKeep.lua`. Added with defaults alone, no migration |
| `minimap.hide` | `false` | LibDBIcon's own table; the Minimap button row shows it inverted (launcher-§3) |
| `sides` | none (made by `NS.StoreSides`) | the faction of each of the player's characters, by the key a sighting's `by` has; a character listed has had its clean-up of the other faction |
| `people`, `sightings`, `guids`, `intern`, `groupsOpen` | none (made by migration 2 and by `NS.Store` on first use) | the history store, below; owner and only writer: `modules/Store.lua`, with its other files `modules/StoreInspect.lua`, `modules/StoreStats.lua` (statistics), `modules/StoreNotes.lua` (stars, notes, tags, contact), `modules/StoreEncounter.lua` (`former`), `modules/StoreContacts.lua` (`contacts`), `modules/StoreKeep.lua` (who is kept, and `charGuild`), `modules/StoreClean.lua` (the capital clean-up's removals) and `modules/StoreSides.lua` (the clean-up of the other faction's players) |
| `partyRun` | none (made while in a group) | the group each of the player's characters is followed in for the party summary, below; owner and only writer: `modules/PartyRun.lua`. A character's is gone once its group is over and no summary waits, or at the first login more than ten minutes after its last |
| `talentLayouts` | none (made by the first inspect that reads one) | where each talent stands, shared by every player of a class: below; owner and only writer: `modules/StoreStats.lua` (`SetTalentLayout`, from `modules/Talents.lua`). Not history: prune and purge leave it alone |
| `charClass` | none (made by `NS.Store.SetCharClass`) | the class token of each of the player's own characters, `charClass[name]` by its "seen by" name (`NS.Compat.CharacterKey`), stamped at login; read through `NS.Store.CharClass`; owner and only writer: `modules/Store.lua`. Not history: prune and purge leave it alone |
| `charGuild` | none (made by `NS.StoreKeep`) | the guild of each of the player's own characters, `charGuild[name]` by the same name as `charClass`, for the *In your guild* rule; none for a character in no guild, or not logged in since. Written at login and at `PLAYER_GUILD_UPDATE`; a guild that cannot be read leaves the known one, and it goes only once `IsInGuild` says no a few seconds later. Owner and only writer: `modules/StoreKeep.lua`. Not history: prune and purge leave it alone |
| `saved` | none (made by `NS.Store` on first use, `{ list = {}, nextId = 1 }`; the default searches are put in by step 7) | the saved searches, below; made and handed out by `modules/Store.lua` (`SavedSearches`), written by `modules/Saved.lua` alone |

## The history store (`BetterWhoDB.global`, account-wide)

`modules/Store.lua` owns these tables; every other module goes through its API (`NS.Store`).

| Table | Shape |
|---|---|
| `people[key]` | the person summary: `key, guid, name, realm, class, race, sex, level, guild, firstSeen, firstLevel, lastSeen, lastZone, seen, levels = {{t, level}}, guilds = {{t, name}}, note, tags = {{text, tone, auto}}, noAuto, rating, kept, contacted, inspect, stats, groups, contacts, title, guildRank, faction, mplus = {score, t}, former = {guid, t, seen}` |
| `sightings[key]` | an array of packed sighting strings, oldest first, at most `retention.perPerson` |
| `guids[guid]` | the key a GUID was last seen under |
| `intern.zones`, `intern.guilds`, `intern.chars` | the zone and sub-zone names, guild names and "seen by" character keys the packed strings index (1-based) |
| `groupsOpen[key]` | `true` for each person whose newest group entry is still open, so a new session closes the stale ones without walking everyone |
| `saved` | the saved searches (BW-SAVED): `nextId`, `defaults` (true once the five default searches were put in, so one deleted stays away), and `list` in the order made, each `{ id, name, terms = {text...}, filters = { level = {min, max}, class, race, zone, guild, noGuild, seen, info }|nil, remind, pin, created, lastRun, found, queries, partial, ran, ranAt, last = { [key] = level }, delta = { new = {key...}, gone = {key...}, ups = {{ key, from, to }}, counts = { [list] = n }|nil } }` (each of the delta's lists holds at most `NS.Saved.DELTA_CAP`, 50, people; `counts` has the whole number of a list that was cut; the run fields absent before the first run; `delta` absent after a first run; `ran`, only on a search with words that fill themselves in such as `$myguild$`, is what its last run sent, its terms joined by `" + "`, and `ranAt` where, `"realm/faction"`: `last` and `delta` belong to that search there alone; `partial = true` only after a run that hit the planner's floor, which keeps the last full run's `last` and has no `delta`). Written by `modules/Saved.lua` alone; prune and purge never touch it |
| `recentSearches` | the recent searches, newest first, each `{ text, t, found|nil, partial|nil }`: the search's text (its terms joined by `" + "`), when it started, how many people it found, and `partial = true` when it was stopped or ended at the planner's floor (the last two stamped when it is done; an older entry has neither), each text once, at most `NS.Saved.RECENT_CAP` (10). Absent until the first search. Every search that really starts is noted, a typed `/who` included; a search started over test mode's sample world is not. Written by `modules/Saved.lua` alone (`NoteRecent`, `StampRecent`, `RemoveRecent`, `ClearRecent`); prune never touches it, and *Purge all history* empties it (`NS.Store.Purge`), since a search can hold a player's name |

**Times seen**, `seen`, is a lifetime count (`NS.Store.SeenCount`): one more each time a new sighting is
stored, none for a report inside the cooldown. The per-person cap, the prune and a deleted sighting
never lower it; *Forget player* and *Purge all history* take it. A person never seen (met only by an
inspect or a group, or bare with a note) has none.

**`tags`** is nil until the first tag. `auto` on one is the role token (`"TANK"`, `"HEALER"`, `"DAMAGER"`) of a tag
Better Who added from a role: one a role, never beside a tag that already says it. Removing it by hand sets
`noAuto[token]`, and it is not added again.

**`kept`** is `true` while the player marked them *Always keep* (a card's More, the History tab's row menu), nil
otherwise. `NS.Store.SetKept` writes it; it outlives the prune, the caps and *Purge all history*, and goes with
*Forget player*. As with a note, someone new who takes the name does not show it.

**`rating`** is 1 to 5, one a person, the last one given, nil for none. `modules/StoreNotes.lua` writes it
(`NS.Store.SetRating`) and reads it (`NS.Store.Rating`). An older person has none, so there is no migration.

**`former`** is there once the name was found on another GUID than the stored one: `guid`, whose the note, the stars, the
tags and the groups are; `t`, since when the name is another character's; `seen`, the times seen by then (nil after a
purge). `modules/StoreEncounter.lua` writes it, with every fact left in place, and the unit tooltip reads the person
through it (`NS.Store.Bearer`). A new rating, note, tag or *Always keep* mark of the player's removes it, and so does the earlier GUID
coming back. Nil for everyone else, so there is no migration.

**The group followed**, `partyRun[character] = { run, match, pending, seen }`, by `NS.Compat.CharacterKey`:
- `run` is the group now: `start`, `kind` (`"dungeon"`, `"raid"`, `"battleground"` or `"world"`), `map`, `place`,
  `members = { [key] = { joined, left, role, asked } }`, the bosses killed on each visit (`bosses`) and what tells a
  way out from a corpse run and a reset from a pause (`entered`, `visit`, `out`, `since`, `done`, `completed`, `asked`,
  `alone`, `stop`).
- `match` is the battleground the player is in or just left, the same shape; `run` waits meanwhile.
- `pending` is a summary that waits for combat, death or test mode to end: `{ start, stop, kind, place, members }`.
- `seen` is the stamp of the logout, the stand-down or a simulation's start. A session's first roster pass drops every
  character's entry with a stamp more than ten minutes old, or with none, unasked.

A person purged or forgotten meanwhile is not listed. Which summary was last shown is not saved.

**What a unit shows** (the UX redesign's X1): `title`, `guildRank`, `faction` and `mplus` come from units
the client shows (a target, a nameplate, the mouse, a group member, an inspect); a `/who` row knows none
of them and leaves them alone. All four are optional, so an older person simply has none and there is no
migration. An answer the client does not give, or a secret one, never clears what is known.
- `title` is a pattern with one `%s` where the name stands (`"Sergeant %s"`), nil for none or unknown; a
  unit known to wear no title clears it. Only `NS.Store.Titled(person[, name])` fills it in: it takes the
  stored text for data, so a damaged pattern gives the bare name.
- `guildRank` is stored only with the guild it belongs to, and goes when the guild changes or is known to
  be none.
- `faction` is the client's token (`"Alliance"`, `"Horde"`).
- `mplus` is the season's Mythic+ rating and when it was read, from a target, a group member or an inspect
  only (Retail); 0 is taken for unknown.

They are refreshed by a sighting inside the cooldown too, which then says `PERSON_UPDATED` only when one of
them, the level, the guild or the last seen changed.

**The inspect cache** lives on the person: `inspect = { t, ilvl, items = {[slot] = link}, slots =
{[slot] = "item"|"empty"|"pending"}, partial, spec, talents, talentsT, trees, unspent, ranks, ranksT, treesT, pvp, level, nearby, guid }`, the last inspect only. `t` is when it was read,
`ilvl` the client's equipped item level, `items` the item links that answered (slots 1-19), `slots` the
state of each gear slot (`NS.Inspect.GEAR_SLOTS`: sixteen on Retail, seventeen with the ranged slot on
WoW Forever; the shirt and the tabard have none): `item` has its link, `empty` holds nothing, `pending` holds an item
the client had not loaded. An inspect stored before the states were kept has no `slots`. `partial` is
`true` when a slot was still pending as it was read, a kept link or not: such an inspect is asked for
again after a minute, and keeps the last `ilvl`, `spec` and `talents` it had no answer for. `spec` is the
specialization id and `talents` the loadout string (on WoW Forever only where the client makes one), read at `talentsT`. One stored before
`talentsT` was kept has no known age, so **See talents** does not open it in the game's window until the next inspect. `modules/Inspect.lua`
decides when to inspect; `NS.Store.SetInspect` writes. Each read replaces the last, except that a pending
slot keeps the link already known for the same item (and is then `item`); a slot whose item changed or
went takes the new state. A secret field is dropped; a read with neither an item nor an item level stores
nothing. The player's own character has the same record, written by `modules/Self.lua`. An inspect counts as meeting the person for *Keep people for*.
`trees` is the points spent in each talent tree, `{{name, icon, points}}` in tree order: WoW Forever's
class trees; Retail's class, specialization and active hero trees (`icon` nil for the class and the hero
tree, whose art is an atlas). `pvp` is `{ honor, kills, ratings = {v2, v3, rbg, shuffle, blitz}, t }`: the
honor level, the honorable kills and Retail's ratings, a zero rating left out and `ratings` nil with none.
A read that could not ask for them keeps the last ones; the trees go when the specialization changes. `unspent`
is `true` when the client answered the talents and no point is spent (believed below level 10 only, but for your own
character: the client may answer that before the talents are in), which an absent `trees` cannot tell from talents
never read. A read with points clears it; one without an answer keeps it at the same level and specialization. An
absent `pvp` was not read; a read with nothing has its zeros. `treesT`
and `pvp.t` are when each was read, so the card dates one older than `t`.
`level` is the player's level at the read, nil when the client hid it: at another level the inspect counts as old.
`nearby` is `true` while only the nearby pass has inspected the person; an inspect of the target, the
group or by hand clears it for good. All of these are absent from an older inspect. At most
`NS.Store.NEARBY_CAP` (500) nearby inspects are kept: see **Retention**.

`ranks` is the rank of each talent with a point in it, `"node:rank"` or `"node:rank:entry"` for a choice, in
decimal and joined by commas. An inspect that could not read them keeps the last ones only while the
specialization, the split and the loadout string (where both reads have one) are the same. The same split can still
be another build, so `ranksT` is when the ranks themselves were read, and the talents are dated by it. An inspect
from before the ranks were read has none. Ranks naming a node or a choice the layout does not hold (a patch
renumbered them) are not drawn.

An inspect made by hand of a stranger in a zone never recorded is in no table here: the store holds the last such player
in memory (`NS.Store.ShowInspect`, `modules/StoreInspect.lua`), with their statistics, and `NS.Store.Person` answers them
to the cards until the next one, *Forget player*, *Purge all history* or the end of the session.

`guid` is the character the inspect was read from. A sighting or a read of another GUID under the
same name drops the inspect and the statistics, so a new character never shows the old one's. Absent from an older inspect, which is taken for the same character's.
An inspect stored by an earlier version may also hold `first`, which nothing reads; the next read drops it.

**`talentLayouts[key]`** (`key` the class token on WoW Forever, `class:specID` on Retail) is
`{ build, trees = {{name, icon}}, nodes = {{id, tree, col, row, max, spell, icon, entries}} }`: where each talent
stands and what it is, the same for everyone, so a person stores only ranks. It is read again when the game's
build changes.

**Statistics** live on the person: `stats = { t, p, guid, rev }`, `t` when they were last read, `rev`
with which list (`NS.STATISTICS_REV`; none on an older read, which is asked for again at the next chance) and `p` the figures,
`"id:value"` in base 36 joined by commas and sorted by id, money in copper (empty for a player who was read and has none). `modules/InspectStats.lua` reads
them after an inspect, `NS.Store.SetStatistics` writes and `NS.Store.Statistics` reads. A figure the client gave
as none, or in words the reader does not know, is not stored, and a read never removes a figure already
known, unless it was another character's (`guid`, as for the inspect). Only someone with an inspect gets any, so an
answer that comes after *Forget player* or *Purge all history* stores nothing. They go with an inspect the prune's nearby cap drops, and with *Forget player* and *Purge all history*.
Optional, so there is no migration. A figure not stored is a 0 when the read's `rev` is at least the number that first
asked for it (a row's `since` in `defaults/Statistics.lua`; none means the first list), and not known when it is older. `rev` 2
brought the boss kills, 3 WoW Forever's reputation, gear, collection and battlegrounds one by one.

**Groups with you** (spec §6.6) live on the person: `groups = {{start, stop, seen, zone, sub, instance,
difficulty}}`, oldest first. `modules/Groups.lua` decides when an entry opens
and closes; the store writes it (`OpenGroup`, `CloseGroup`, `GroupPlace`,
`StampGroups`). `stop` is nil while the entry is open, and at most one entry per person is open (the
newest). `seen` is the logout's or stand-down's stamp on an open entry: the next session closes the
entry there when the member is gone. `zone` is where the group was formed; `instance` and
`difficulty` the first instance the group went into. `sub` is the sub-zone the group was formed in, or, once
an instance names the entry, the sub-zone there. An entry from before the places were
kept has none; there is no migration. Cap (builder's call): the newest `NS.Store.GROUPS_CAP` (50) entries per
person. A group counts as activity for
*Keep people for*: a member grouped out of sight has no sighting, and the group alone keeps them.

**Contacts with you** live there too: `contacts`, an array of strings `t,kind,sent,received,span,zone,sub`, oldest
first, written by `NS.Store.AddContact` (`modules/StoreContacts.lua`) and read by `NS.Store.Contacts`. The numbers are
base 36; `kind` is `w` whisper, `i` group invite, `t` trade or `d` duel; `sent` and `received` count each way (a trade
tells no way and counts as sent); `span` is the seconds from the first to the last; `zone` and `sub` are ids into
`intern.zones`, empty when unknown. What follows within `NS.Store.CONTACT_BURST` (300 seconds) of the last is the same
entry: any whisper, another kind only when it goes the same way. The words are never stored. Cap (builder's call): the
newest `NS.Store.CONTACTS_CAP` (50) per person. A contact is no activity for *Keep people for*. The first with someone
never seen, one it made or one known by a note alone, sets their `firstSeen` (the start of an earlier group when there
is one), with no `lastSeen` or `seen`, and they are counted from that. Optional, so there is no migration. `contacted`
is another thing: the recruiting view's own mark.

**The key** is an identity, never shown. On a realm client (Retail) it is `Name-realm`: the name with
its first letter a capital and the rest lower case, the realm with spaces and hyphens removed and
lowercased, and the player's own realm (`NS.Compat.RealmKey`) filled in when a source gives none, so
a unit (`"Dae'gun"`, `"Argent Dawn"`), a `/who` row and a chat link (`"Dae'gun-ArgentDawn"`) and a
typed `"dae'gun"` all key `Dae'gun-argentdawn`. With regional names (WoW Forever,
forever-quirks-§4) a character is its whole name, so the key is that name, each word folded the same
way, and any realm is ignored. ASCII letters and the Latin-1 letters (U+00C0 to U+00FE) fold. The
GUID is not the key: it is stored on the person and indexed, so a name-only `/who` result and a
GUID-bearing unit with the same name are one person, and a GUID-only report finds them. A renamed
or transferred character is a new person (spec §6.2).

**A packed sighting** is `t,zone,sub,level,guild,src,by`: `t` (seconds) and `level` in base 36,
`zone`, `sub` and `by` as base-36 ids into `intern.zones` and `intern.chars`, `guild` a base-36 id
into `intern.guilds` or `0` for no guild, `src` one letter (`w` who, `n` nameplate, `t` target,
`m` mouseover, `g` group, `i` inspect). An empty field is unknown. A typical sighting is about 20
bytes. Race, class and sex live on the person. No coordinates are ever stored.

**`sex`** uses `UnitSex`'s numbering: 2 male, 3 female, 1 unknown. A `/who` row's `gender` is
`Enum.UnitSex` (0 male, 1 female, 2 none); `NS.Compat.WhoInfo` maps it onto that scheme, and "none"
reads as unknown (nil), which never overwrites a known value.

**Unknown is not a change.** A nil level or guild (a source that cannot read it, or a Retail secret
value skipped) never breaks the cooldown and never overwrites a known value; a guild of `""` is a
known "no guild" and does.

**Retention.** `NS.Store.Prune(now, budgetMs)` runs in slices: sightings older than
`retention.sightingsDays`, then the per-person cap, then people not seen for `retention.peopleDays`
(never one who is kept, below), the oldest inspects only the nearby pass made past
`NS.Store.NEARBY_CAP` (500; the person stays, their statistics go with the inspect, and whatever keeps the person, or a group with you, keeps both), then the people cap (`NS.Store.PEOPLE_CAP`, 30,000 people, the least
recently met first, whole days, never one who is kept; BetterWho#3) and the global cap
(`NS.Store.GLOBAL_CAP`, 150,000 sightings, kept at that by BW-PERF's scenarios,
[performance.md](performance.md)), dropping whole hours, oldest first, until the total fits (with both
caps over, a pass drops people and the next trims sightings), then the roster's compaction when a quarter of it is gone.

**The budget of constants.** The client loads `BetterWhoDB` as one Lua chunk, and Lua 5.1 lets a chunk hold 262,143
different constants (each different string or number in the file counts once). A bigger file does not load: the addon would
start empty and write that over the history at logout. The two caps together would pass it (about 270,000), so the prune
also keeps the history to `NS.Store.CONSTANT_BUDGET`, 200,000, by an estimate it adds up as it goes:

| What | Constants, by the estimate | Measured on the owner's history (2026-12-30) |
|---|---|---|
| A sighting | 1 | 0.95 |
| A person | 4 (key, GUID, first and last seen) | 3.1 |
| Their inspect | 20 more | 11.9 |
| Their statistics | 2 more | 1.9 |
| A group, a contact, a tag, a note | 3, 1, 1, 1 | |
| A level or guild stamp of someone who leveled | 1 | |
| A name in `intern` | 1 | 1 |

The sightings go first: what the people leave of the budget is this pass's cap on them, when that is under
`GLOBAL_CAP`, and never under `NS.Store.SIGHTINGS_FLOOR` (10,000). Only when the people alone leave less than that does the
people cap come down the same way, the least recently met first. The estimate is higher than the file for most
histories (23,800 for the owner's 17,800). Someone who is kept is never dropped for it, so with
about 7,200 people inspected by hand and kept, nobody else stays past a prune, and the prune ends over its budget
with a line in the debug log. The file itself fails to load only at about 10,000 of them if no two shared an item link,
or about 15,000 with the sharing measured above. Unkeeping, forgetting or purging is then the player's choice.

**Who is kept** (`NS.StoreKeep`). Two questions. What *Purge all history* leaves is the player's own words: a rating, a
note, a tag they typed, the *Always keep* mark. The prune, the people cap, the cap on nearby inspects and the capital
clean-up pass over those and everyone a rule of `retention.keep` keeps: grouped with the player at least
`groupedMin` times (at most the 50 groups kept are counted); any contact, `contacted` too; last seen in the guild of any of
the player's characters (`charGuild`, by name alone, since a person's guild is stored with no realm); an inspect that is not
marked `nearby`; at least `oftenMin` Times seen. A kept person keeps the summary; their single
sightings still expire. A pass reads the rules once (`Keep.Rules`) and starts over when one changes under it.

**The roster** is never saved: per root, an append-only list of every key with a person or a
sighting list, kept by the store's writes and built on the loading screen (`NS.Store.Warm`). Walks and
prune passes read it as their snapshot. *Purge
all history* empties `sightings`, `guids`, `intern`, `groupsOpen` and `recentSearches` and every summary (groups with
you included), and leaves the saved searches; a person the player
rated, noted, tagged or marked *Always keep* keeps that and their identity, unless the question's box deletes them too. An automatic tag (`auto`, the role token they had in a group with
you) keeps nobody; one the player removed is listed in `noAuto` and never added again. The interned lists only grow between purges
(zone names are bounded; guild names grow slowly).

**The capital clean-up** (`NS.StoreClean`, Data > History's *Clean up capital nameplates…*, run by hand only)
removes the sightings made from a nameplate in a capital city (`defaults/Capitals.lua`, by zone name). It steps
through the roster a slice a frame and waits while the player is in combat. A person's `seen` drops by the number
removed, never under what is left or under 1. `firstSeen` moves only when the first meeting was one of those
removed, `lastSeen` and `lastZone` only while `lastZone` is a capital. A person left with no sighting goes, unless
they have a rating, a note, a tag of your own, a group with you, a contact, an inspect or a contacted mark, or are kept (above).

## Migrations

`core/Database.lua` runs every step above the stored version, in order, once. Version 1 is a no-op
that stamps a fresh store. Version 2 makes the history store's tables (`NS.Store.EnsureTables`: `people`, `sightings`, `guids`, `groupsOpen`, `saved`, `intern`).
Version 3 moves the retention from every profile to `global.retention`: each value becomes the longest any
stored profile held (a profile with no stored value counts at that build's default: 30, 365 and 50), so the move deletes nothing,
and the profile copies are removed. Version 4 starts each person's `seen` from the sightings still kept (at
least 1 for a person with a `firstSeen` or a `lastSeen`; a count already there is never lowered), raises a
stored `window.size` under 1280 x 740, the first size of that version, to it in every profile (each dimension
on its own, a larger one stays, and only once, so a window made smaller afterwards stays smaller), and turns a stored `window.tab`
of `"saved"` into `"search"`. Version 5 deletes the `loot` list of every group entry of every person (the owner's
ruling of 2026-12-26); it cannot be brought back.
Version 6 puts `capture.cities` in the place of two checkboxes, in every profile:
`capture.capitals` off becomes `"lookups"`, `capture.skipCapitalPlates` off (with the first on) `"all"`, and anything
else stores nothing, so the default rules; the two old keys are removed.
Version 7 puts the five default searches after the saved ones (`NS.Saved.AddDefaults`, once: `saved.defaults`). Nothing saved before is
touched, and a search saved before has no `ran`, so its next run compares as ever.
Version 8 puts `tooltip.when` in the place of the unit tooltip's switches, in every profile: `tags`, `note`, `groups`, `seen` and
`raiderio` stored as off become *Never* for the line of that name, and `gear` off *Never* for the line of the class, talents and item
level (`class`). A choice already in `when` stands, the six old keys are removed, and `rating`, `modifier`, `enabled` and `combat` stay as
they were. A line that was on takes the new default.
Version 9 removes the full card's stored place (`popup`) from every profile. Version 10 puts `dungeons`, `raids` and `otherbosses`
in the place of the unit tooltip's one line `bosses`, in every profile: each takes its choice in `tooltip.when` unless it has one, and
they stand where it stood in `tooltip.order`.
Version 11 writes 90 over a stored `retention.sightingsDays` of 30, the default until 2026-12-30 (version 3 writes one, on a fresh
install too). Any other value stays, and so does a 30 chosen afterwards.
Version 12 takes the Alchemy skill out of every stored First Aid figure (`NS.Store.UntangleStatistics`), because WoW Forever's
First Aid statistic has it added. A figure below the player's Alchemy is left as it is, and one equal to it is removed.
