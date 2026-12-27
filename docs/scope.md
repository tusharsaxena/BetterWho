# Scope — Ka0s Better Who

## What it answers

Better Who is a better `/who`. Three questions, one window:

- **Who is out there?** The Search tab runs the game's `/who` with its full syntax and splits a search
  past the 50 cap into narrower queries, one click each, into a list that sorts, filters and groups
  (BW-WHO, BW-SEARCH). A typed `/who` lands there too (BW-WHOHOOK). A form writes the syntax for
  those who do not know it, and the tab's start page keeps the searches to run again, with what changed
  since the last run (BW-SAVED), and the recent ones.
- **Have I met this player before?** An account-wide history of every sighting, from `/who` and from
  the open world (nameplates, target, mouseover, the group), one sighting per player per zone per hour
  (BW-STORE, BW-CAPTURE; in a capital city only a player looked up counts unless the player asks for more), with the groups you shared (BW-GROUPS) and the last inspect (BW-INSPECT). A unit in
  sight also gives its title, guild rank and faction; an inspect the gear, each talent's rank, the PvP figures
  and the statistics the game lets players compare (gold, kills, battlegrounds, boss kills; on WoW Forever also reputation, epic items, mounts and pets), of the target, the group and, when nothing else waits, the players nearby. The
  History tab lists it, one row a player (BW-HIST).
- **What do I know about them?** The character card (BW-CARD) and the full card opened from a
  shift-clicked name, a player menu or a Group Finder applicant (BW-POPUP, BW-HOOKS), with one to five stars, notes and
  tags; the Guilds tab reads the history by guild, with a recruiting view (BW-GUILDS); the Insights tab
  draws it as tiles, bars and a weekday-by-hour heatmap (BW-INS). History has the stars in a column, and both
  tabs can be filtered by them.

Two more features bring those answers to the player:

- **The party summary** (BetterWho#6). When a dungeon, a raid, a battleground or a group in the open world is
  done, a window (or a small notice that opens it) lists who was there, to give stars, a tag and a note. Each
  kind of group has its switch, and a group shorter than two minutes (a setting) is not asked about. It also tags
  each player Tank, Healer or DPS after the role they had, when that is known. `/bwho party` opens the last one of
  the session again.
- **The unit tooltip** (BetterWho#5). Pointing at another player adds what Better Who has on them under the
  game's own lines: stars, class with talents and item level, tags, note, last seen, groups together, boss kills, PvP, and on
  Retail the Raider.IO score. Others wait for Shift or are off until chosen, and the player sets the order. It only reads the history. Someone met just now has the lines there are, all but *Last seen*.

Stars count as the player's own words, as a note does: nobody rated is pruned or purged, and they are not *New to
you*; the *Always keep* mark counts the same. A role tag Better Who added by itself keeps nobody and makes nobody known.
Who else the clean-up never deletes is the player's choice, in Data > History's *Never delete*: Purge does not ask it.

## What it deliberately does not do

- **No coordinates.** A sighting records the zone and subzone, never a map position (the owner's
  ruling of 2026-12-24).
- **No addon-channel traffic.** Better Who learns only from what the client shows the player; it never
  sends or reads addon messages.
- **No secret values.** A 12.0 secret is skipped, never stored or compared (`NS.Compat`).
- **No achievements and no achievement points.** Better Who reads another player's *statistics* through the
  game's achievement comparison, after an inspect. This takes back the earlier ruling against it (the owner,
  2026-12-26). The client compares with one player at a time, so Better Who stands aside while the player's own
  achievement or statistics window is open, or another addon is comparing. It reads the statistics on its own
  list alone (`defaults/Statistics.lua`). Nor does it show a guild's member count.
- **No replacement of Blizzard's own Who list.** The list still works when opened by hand, and Better
  Who docks beside it. *Replace /who output* (on by default) only routes a typed `/who` into Better Who
  and keeps the list shut on Better Who's own replies; off, the game's `/who` is untouched (BW-WHOHOOK).
- **No sending on the player's behalf.** Whisper and the recruit message open the chat box with the
  text typed; the player presses Enter. Nothing runs a `/who` without a click, a saved search's login
  reminder included.

## Clients

WoW Forever only for now, the owner's decision of 2026-12-27 (`## Interface: 16001`, kept off Retail's list by the TOC's
load gating); a Retail port comes later. Every read that depends on the client goes through `core/Compat.lua` (clients-§3).
