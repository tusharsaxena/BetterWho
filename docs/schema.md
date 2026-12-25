# Schema — Ka0s Better Who

`BetterWhoDB` (AceDB-3.0) and `BetterWhoPerfDB` (LibKa0s-Perf-1.0's captures). Every default lives in
`defaults/Profile.lua`; every write goes through `NS.SetByPath` (`settings/Schema.lua`).

## Profile

| Path | Default | Written by |
|---|---|---|
| `enabled` | `true` | the Enable row, `/bwho enable` and `/bwho disable`, the launcher's Enabled entry |
| `scale` | `1` | the Scale slider |
| `alpha` | `1` | the Opacity slider |
| `locked` | `false` | the Lock frame row, the lock mark, `/bwho lock` and `/bwho unlock`, the launcher |
| `general.fade`, `general.fadeIn`, `general.fadeOut` | `true`, `0.2`, `0.2` | the Window tab |
| `window.minimized` | `false` | the minimize mark (`modules/Window.lua`) |
| `window.tab` | `"search"` | the window's active tab, one of `NS.MainWindow.TABS`: a tab click and `NS.MainWindow.Open(tab)` (`modules/MainWindow.lua`, its only writer); an unknown value reads as Search |
| `search.sort`, `search.desc`, `search.groupBy` | `"name"`, `false`, `"none"` | the Search tab's column headers and its Group by menu (`modules/SearchTab.lua`, the only writer of these three): the sort column (one of `NS.SearchTab.COLUMNS`' keys), its direction, and the grouping (none, guild, zone or class); an unknown value reads as the default |
| `skin.*` | the library's per-client default | the Skin tab and the first-run picker |
| `search.replyTimeout` | `5` | Search > General's *Reply timeout (seconds)* (2 to 30); cached on `NS.WhoRunner.TIMEOUT` (seconds before a reply counts as lost) and `NS.Hooks.REPLY_WINDOW` (that plus 2) by `NS.PageRows.ApplyCache` |
| `recruit.message` | `"Hi {name}! My guild is recruiting. Would you like an invite?"` | Recruit > Message's *Recruit message*; read by `modules/Guilds.lua`: what the recruiting view's Whisper types into the chat box, `{name}` standing for the player's name; never sent by itself |
| `capture.cooldown` | `3600` | Capture > General's *Sighting cooldown (seconds)* (300 to 86400); read by `modules/Store.lua` |
| `capture.who`, `capture.world`, `capture.capitals` | `true`, `true`, `true` | Capture > General's three Record switches; read by `modules/Capture.lua`: record `/who` rows, every unit source, sightings in capital cities (`defaults/Capitals.lua`) |
| `capture.zones` | `{}` | Capture > Never record (`NS.PageRows.AddZone`, `AddCurrentZone`, `RemoveZone`, each a fresh list through the seam); the zones never recorded, by name, compared without case; read by `modules/Capture.lua` |
| `capture.inspect` | `true` | Card > Gear's *Inspect automatically*: the target and group members, out of combat; read by `modules/Inspect.lua` (the card's manual inspect ignores it) |
| `capture.reinspect` | `3600` | Card > Gear's *Re-inspect delay (seconds)* (300 to 86400); cached on `NS.Inspect.TTL` by `NS.PageRows.ApplyCache`: an automatic inspect inside this many seconds of the person's last one is not sent |
| `hooks.shiftClick`, `hooks.chatMenu`, `hooks.unitMenu`, `hooks.applicant` | `true` each | Hooks > Popup card's four rows (the applicant row on Retail only), each calling `NS.Hooks.Sync`; read by `modules/Hooks.lua`: a shift-clicked player name in chat opens the popup card, the **Better Who** entry on the chat-name menus and on the unit-frame menus, the look-up button on Group Finder applicants (Retail only) |
| `hooks.who`, `hooks.whoFrame` | `true`, `true` | Search > General's two switches, each calling `NS.WhoHook.Sync`; read by `modules/WhoHook.lua`: *Replace /who output* (a typed `/who` runs in Better Who, Blizzard's Who list and the chat's `/who` lines stay quiet while it searches) and *Open beside the Who list* |

## Named non-setting state

- `profile.window.point` and `profile.window.size`: the drop point and size, no default (the window
  opens centered at `C.WINDOW`'s size; either size is cut to the screen when it opens, and to the room right of Blizzard's
  Who list when it opens docked beside it, never in storage). Owner and only writer: `modules/Window.lua`
  (a title-bar drag's end, a resize's end, which stores only the axis it moved, Reset position).
- `profile.popup.point`: the popup card's place, `{ "TOPLEFT", "BOTTOMLEFT", x, y }` in its own scale, no
  default (no `popup` table: it opens at the screen's center). A place off the screen is moved onto it as
  the popup opens, never in storage. Owner and only writer: `modules/Popup.lua` (a title-bar drag's end,
  Reset position).
- `profile.savedViews[tab]`: the History and Insights tabs' saved views (`history`, `insights`), each
  `{ groupBy, sort, desc, date, source, zone, class, level = {lo, hi}, guild, noGuild, by, search }`, no
  default (a tab without one opens on the stock view: every sighting, newest first); `sort` is one of
  `NS.HistoryView.SORTS` (a stored `date` or `time` opens as `when`, `subzone` as `zone`); the table goes
  when its last slot does. Owner and only writer: `modules/HistoryView.lua` (Save and Reset; test mode
  writes nothing). The live views are session-only.
- `NS.State.debug` and `NS.State.testMode`: session-only, never saved (`core/State.lua`).

## Global

| Path | Default | Notes |
|---|---|---|
| `schemaVersion` | `0` | raised by the migration runner to `NS.SCHEMA_VERSION` (4) |
| `retention.sightingsDays`, `retention.peopleDays`, `retention.perPerson` | `30`, `365`, `50` | account-wide (the owner's ruling of 2026-12-25), so every character and profile prunes by the same limits; Data > History's three rows (1 to 365 days, 30 to 1825 days, 5 to 500; a lower value asks first, `BETTERWHO_SHORTEN`); read by `modules/Store.lua`'s prune and record. A profile reset or copy leaves them alone |
| `minimap.hide` | `false` | LibDBIcon's own table; the Minimap button row shows it inverted (launcher-§3) |
| `people`, `sightings`, `guids`, `intern`, `groupsOpen` | none (made by migration 2 and by `NS.Store` on first use) | the history store, below; owner and only writer: `modules/Store.lua`, with `modules/StoreInspect.lua`, its second file |
| `charClass` | none (made by `NS.Store.SetCharClass`) | the class token of each of the player's own characters, `charClass[name]` by its "seen by" name (`NS.Compat.CharacterKey`), stamped at login; read through `NS.Store.CharClass`; owner and only writer: `modules/Store.lua`. Not history: prune and purge leave it alone |
| `saved` | none (made by `NS.Store` on first use, `{ list = {}, nextId = 1 }`) | the saved searches, below; made and handed out by `modules/Store.lua` (`SavedSearches`), written by `modules/Saved.lua` alone |

## The history store (`BetterWhoDB.global`, account-wide)

`modules/Store.lua` owns these five tables; every other module goes through its API (`NS.Store`).

| Table | Shape |
|---|---|
| `people[key]` | the person summary: `key, guid, name, realm, class, race, sex, level, guild, firstSeen, firstLevel, lastSeen, lastZone, seen, levels = {{t, level}}, guilds = {{t, name}}, note, tags = {{text, tone}}, contacted, inspect, groups` |
| `sightings[key]` | an array of packed sighting strings, oldest first, at most `retention.perPerson` |
| `guids[guid]` | the key a GUID was last seen under |
| `intern.zones`, `intern.guilds`, `intern.chars` | the zone and sub-zone names, guild names and "seen by" character keys the packed strings index (1-based) |
| `groupsOpen[key]` | `true` for each person whose newest group entry is still open, so a new session closes the stale ones without walking everyone |
| `saved` | the saved searches (BW-SAVED): `nextId`, and `list` in the order made, each `{ id, name, terms = {text...}, filters = { level = {min, max}, class, race, zone, guild, noGuild }|nil, remind, pin, created, lastRun, found, queries, partial, last = { [key] = level }, delta = { new = {key...}, gone = {key...}, ups = {{ key, from, to }}, counts = { [list] = n }|nil } }` (each of the delta's lists holds at most `NS.Saved.DELTA_CAP`, 50, people; `counts` has the whole number of a list that was cut; the run fields absent before the first run; `delta` absent after a first run; `partial = true` only after a run that hit the planner's floor, which keeps the last full run's `last` and has no `delta`). Written by `modules/Saved.lua` alone; prune and purge never touch it |
| `recentSearches` | the recent searches, newest first, each `{ text, t }`: the search's text (its terms joined by `" + "`) and when it started, each text once, at most `NS.Saved.RECENT_CAP` (10). Absent until the first search. Every search that really starts is noted, a typed `/who` included; a search started over test mode's sample world is not. Written by `modules/Saved.lua` alone (`NoteRecent`); prune never touches it, and *Purge all history* empties it (`NS.Store.Purge`), since a search can hold a player's name |

**Times seen**, `seen`, is a lifetime count (`NS.Store.SeenCount`): one more each time a new sighting is
stored, none for a report inside the cooldown. The per-person cap, the prune and a deleted sighting
never lower it; *Forget player* and *Purge all history* take it. A person never seen (met only by an
inspect or a group, or bare with a note) has none.

**`tags`** is nil until the first tag.

**The inspect cache** lives on the person: `inspect = { t, ilvl, items = {[slot] = link}, slots =
{[slot] = "item"|"empty"|"pending"}, partial, spec, talents }`, the last inspect only. `t` is when it was read,
`ilvl` the client's equipped item level, `items` the item links that answered (slots 1-19), `slots` the
state of each gear slot (`NS.Inspect.GEAR_SLOTS`: sixteen on Retail, seventeen with the ranged slot on
WoW Forever; the shirt and the tabard have none): `item` has its link, `empty` holds nothing, `pending` holds an item
the client had not loaded. An inspect stored before the states were kept has no `slots`. `partial` is
`true` when a slot was still pending as it was read, a kept link or not: such an inspect is asked for
again after a minute, and keeps the last `ilvl`, `spec` and `talents` it had no answer for. `spec` is the
specialization id and `talents` the Retail loadout string (nil on WoW Forever). `modules/Inspect.lua`
decides when to inspect; `NS.Store.SetInspect` writes. Each read replaces the last, except that a pending
slot keeps the link already known for the same item (and is then `item`); a slot whose item changed or
went takes the new state. A secret field is dropped; a read with neither an item nor an item level stores
nothing. An inspect counts as meeting the person for *Keep people for*.

**Groups with you** (spec §6.6) live on the person: `groups = {{start, stop, seen, zone, instance,
difficulty, loot = {{t, link}}}}`, oldest first. `modules/Groups.lua` decides when an entry opens
and closes; the store writes it (`OpenGroup`, `CloseGroup`, `GroupPlace`, `GroupLoot`,
`StampGroups`). `stop` is nil while the entry is open, and at most one entry per person is open (the
newest). `seen` is the logout's or stand-down's stamp on an open entry: the next session closes the
entry there when the member is gone. `zone` is where the group was formed; `instance` and
`difficulty` the first instance the group went into. `loot` holds the item links the member
received while grouped. Caps (builder's call): the newest `NS.Store.GROUPS_CAP` (50) entries per
person and the first `NS.Store.LOOT_CAP` (30) items per entry. A group counts as activity for
*Keep people for*: a member grouped out of sight has no sighting, and the group alone keeps them.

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
(never one with a note or a tag), then the people cap (`NS.Store.PEOPLE_CAP`, 30,000 people, the least
recently met first, whole days, never one with a note or a tag; BetterWho#3) and the global cap
(`NS.Store.GLOBAL_CAP`, 150,000 sightings, kept at that by BW-PERF's scenarios,
[performance.md](performance.md)), dropping whole hours, oldest first, until the total fits (with both
caps over, a pass drops people and the next trims sightings), then the roster's compaction when a quarter of it is gone.

**The roster** is never saved: per root, an append-only list of every key with a person or a
sighting list, kept by the store's writes and built on the loading screen (`NS.Store.Warm`). Walks and
prune passes read it as their snapshot. *Purge
all history* empties `sightings`, `guids`, `intern`, `groupsOpen` and `recentSearches` and every summary (groups with
you included), and leaves the saved searches; a person with a note or
a tag keeps the note, the tags and their identity. The interned lists only grow between purges
(zone names are bounded; guild names grow slowly).

## Migrations

`core/Database.lua` runs every step above the stored version, in order, once. Version 1 is a no-op
that stamps a fresh store. Version 2 makes the history store's four tables (`NS.Store.EnsureTables`).
Version 3 moves the retention from every profile to `global.retention`: each value becomes the longest any
stored profile held (a profile with no stored value counts at the default), so the move deletes nothing,
and the profile copies are removed. Version 4 starts each person's `seen` from the sightings still kept (at
least 1 for a person with a `firstSeen` or a `lastSeen`; a count already there is never lowered), raises a
stored `window.size` under 1280 x 740 to it in every profile (each dimension on its own, a larger one
stays, and only once, so a window made smaller afterwards stays smaller), and turns a stored `window.tab`
of `"saved"` into `"search"`.
