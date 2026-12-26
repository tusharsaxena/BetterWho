# UX redesign: design

Owner feedback of 2026-12-26, answered the same day. The look is
`2026-12-26-ux-redesign-mockups.html` (approved: "looks good"; option B for saved searches).

## Intent

The windows were sparse where players wanted facts (the popup), cramped where they wanted room
(History), and unclear about how a search is made, saved and run again.

## Owner decisions

1. Saved searches fold into the Search tab (option B). There is no Saved tab. Tabs: Search, Guilds,
   History, Insights.
2. "Times seen" is a lifetime count. People already stored start from the sightings still kept.
3. No line under a tab strip in an addon window: Better Who, Combat Trail and Bank Ledger lose theirs,
   and the standard gains the rule. The settings panel's hairlines are out of scope.
4. Not part of the release in progress. Branch from master, no merge without the owner's word.
5. The mockups stand as drawn.

## What changes

**Everywhere.** No line under the tabs. Picking a tab clears the right pane to its pick text. The window
opens at 1280 x 740, clamped to the screen; a stored size smaller than that is raised once. Every
control has a tooltip. A button that is the next step is a primary button; Continue is green and Stop
red while they can be pressed. Player names take their class color in every list.

**Popup card.** Opens at the screen's center, or where it was last dropped (account profile, across
sessions). Shows the header (class mark, name, level race class, guild), tags, four figures (times seen,
last seen, known for, item level), gear, whereabouts, note (editable) and buttons: Open full card
(primary), Whisper, Invite, More. A missing fact is left out. Opening it asks for an inspect when the
person is a unit in range.

**Full card.** The same header, figures, gear and whereabouts, then Raider.IO, With you, note and tags,
actions. The specialization is not repeated when its name is the class name.

**Gear.** Sixteen slots (shirt and tabard are not gear). A slot is an item, known empty, or not loaded
yet, and the heading says "12 of 16 slots" while some are not loaded. The read retries the slots that
hold an item with no link yet, and a partial read never replaces links already known for the same item.
An incomplete read does not start the re-inspect delay.

**Search.** The box hint is "Name, guild, zone or level range". Build… opens a modal with Name, Guild,
Class, Race, Zone, Level from and to (with My level), Other words, a live line of the text it sends, and
Clear, Save… and Search. With no search in hand the list area is the start page: saved searches (name,
what it finds, last run, found with new, Run) and recent searches (search, when, Run). A saved row's
click shows its detail on the right: Run now, Edit (the Build modal), Delete, new / not online / leveled
up figures, the new names (click opens the card), and the two options as plain checkboxes. Clearing the
box and pressing Enter, or the box's clear mark, returns to the start page.

**Guilds.** With no guild picked the right pane is the pick text alone.

**History.** When (date and time) is one column; the sub-zone joins Zone in the muted color; rows are
taller. A filter in force has a gold outline.

**Menus.** Guild and zone filters group by first letter into submenus once a list is longer than 20;
neighboring letters share a group while together they hold at most 12. Class and Seen by rows
use class colors.

**Insights.** No right pane; the tab spans the window. Eight tiles in one row, class and level charts
side by side, the heatmap shaded by count.

## Approaches considered

Saved searches: keep a tidied tab (A), or fold into Search (B, chosen: one place to type, build, save,
run and read results). Popup: its own drawing, or the full card's builders (chosen: one look, one place
to fix). Tooltips: a script per control, or one helper every button builder takes (chosen).

## Constraints

Retail and WoW Forever. The Ka0s standard. `libs/` and `tests/_kit/` untouched. A /who is sent only
straight from a click or a key press. Secret values are never compared or stored.

## More from every sighting and inspect (owner's request, 2026-12-26)

The owner asked for "additional info like titles, talent points etc as well as part of the inspect wherever
possible (group inspect, nameplates, etc)". What the clients give was read from Blizzard's own inspect and
talent windows (Gethe/wow-ui-source, branches `live` and `forever`) and the API documentation beside them.

**From any unit in sight, no inspect needed** (nameplate, target, mouseover, group, inspect; both clients):

- Title: `UnitPVPName(unit)`, the name with its title. Stored as a pattern with `%s` for the name, `false`
  when the client plainly answers the bare name. Secret while the unit's identity is restricted.
- Guild rank: the second answer of `GetGuildInfo(unit)`. Faction: `UnitFactionGroup(unit)`'s token.
- Mythic+ rating, Retail: `C_PlayerInfo.GetPlayerMythicPlusRatingSummary(unit).currentSeasonScore`, read for
  the target, the group and an inspect only (the answer carries a table of runs).

**From an inspect:**

- Talent points by tree. WoW Forever: the inspect config `Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID`, its
  `GetConfigInfo(...).treeIDs[1]`, `C_Traits.GetGroupDisplayInfoByTreeID` (name, icon, order) and
  `C_Traits.GetGroupCurrencyInfo` (`spent`), when `C_Traits.HasValidInspectData()`. This is what the client's
  own talent window does for an inspected player, so probe P-TALENTS' assumption (nothing readable) is
  reopened. Retail: the class, specialization and hero points of the same config
  (`GetTreeCurrencyInfo`, `GetSubTreeInfo` with `isActive`), besides the loadout string kept today.
- PvP: `GetInspectHonorData()` (lifetime kills, honor level; on WoW Forever the level is the PvP rank) and, on
  Retail, the 2v2, 3v3, rated battleground, solo shuffle and blitz ratings. These take no unit, so they are read
  only for the flight in progress, after `INSPECT_HONOR_UPDATE`.

**Nearby players.** *Inspect nearby players* (`capture.inspectNearby`, on by default, under *Inspect
automatically*) inspects players on nameplates and under the mouse when nothing else waits: last in the queue,
at least 10 seconds apart, never where recording is excluded, and at most 500 such inspects are kept.

**Interfaces.** Compat.UnitPlayer gains `title` (pattern, `false` or nil), `guildRank`, `faction`. The person
gains `title`, `guildRank`, `faction`, `mplus = { score, t }`. The inspect gains `trees = { { name, icon,
points } }` in tree order, `pvp = { honor, kills, ratings = { v2, v3, rbg, shuffle, blitz } }` (absent when
unknown, a zero rating left out), `treesT` and `pvp.t`, when each was read, and `nearby = true` for one only a nearby pass asked for.

**On screen.** The header's name wears its title when it fits, the plain name when it does not (the tooltip has
all of it); the guild line adds the rank. A Talents section: the split ("31 / 20 / 0") and each tree with its
points and a bar. A PvP section on the full card. The popup shows the talent split on one line. The M+ tag
uses the client's rating when Raider.IO has none.

**Left out:** achievement points (they need the client's one achievement comparison, which the player's own
achievement window uses) and the guild's member count.
