# Scope — Ka0s Better Who

## What it answers

Better Who is a better `/who`. Three questions, one window:

- **Who is out there?** The Search tab runs the game's `/who` with its full syntax and splits a search
  past the 50 cap into narrower queries, one click each, into a list that sorts, filters and groups
  (BW-WHO, BW-SEARCH). A typed `/who` lands there too (BW-WHOHOOK). A form writes the syntax for
  those who do not know it, and the tab's start page keeps the searches to run again, with what changed
  since the last run (BW-SAVED), and the recent ones.
- **Have I met this player before?** An account-wide history of every sighting, from `/who` and from
  the open world (nameplates, target, mouseover, the group), one row per player per zone per hour
  (BW-STORE, BW-CAPTURE), with the groups you shared (BW-GROUPS) and the last inspect (BW-INSPECT). The
  History tab lists it (BW-HIST).
- **What do I know about them?** The character card (BW-CARD) and the popup card opened from a
  shift-clicked name, a player menu or a Group Finder applicant (BW-POPUP, BW-HOOKS), with notes and
  tags; the Guilds tab reads the history by guild, with a recruiting view (BW-GUILDS); the Insights tab
  draws it as tiles, bars and a weekday-by-hour heatmap (BW-INS).

## What it deliberately does not do

- **No coordinates.** A sighting records the zone and subzone, never a map position (the owner's
  ruling of 2026-12-24).
- **No addon-channel traffic.** Better Who learns only from what the client shows the player; it never
  sends or reads addon messages.
- **No secret values.** A 12.0 secret is skipped, never stored or compared (`NS.Compat`).
- **No replacement of Blizzard's own Who list.** The list still works when opened by hand, and Better
  Who docks beside it. *Replace /who output* (on by default) only routes a typed `/who` into Better Who
  and keeps the list shut on Better Who's own replies; off, the game's `/who` is untouched (BW-WHOHOOK).
- **No sending on the player's behalf.** Whisper and the recruit message open the chat box with the
  text typed; the player presses Enter. Nothing runs a `/who` without a click, a saved search's login
  reminder included.

## Clients

Retail and WoW Forever, from one codebase and one TOC (`## Interface: 120107, 16001`). Every client
difference goes through `core/Compat.lua` (clients-§3).
