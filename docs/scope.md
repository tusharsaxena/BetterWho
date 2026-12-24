# Scope — Ka0s Better Who

## What it answers

Better Who is a better `/who`. Three questions, one window:

- **Who is out there?** A search over the game's `/who`, with the results in a sortable list instead of
  a chat scroll (BW-WHO, BW-WIN).
- **Have I met this player before?** A history of every sighting, from `/who` and from the open world,
  one row per player per zone per hour (BW-SIGHT, BW-HIST).
- **What do I know about them?** A character card and an insights view over that history (BW-CARD,
  BW-INSIGHT).

This scaffold (BW-SCAF) ships the shell those features land in: the window, the settings, the slash
commands, the launcher, test mode, the simulator's host and the diagnostics report. The window
(BW-WIN) carries the tab strip and the two panes; each tab shows a placeholder line until its feature
arrives.

## What it deliberately does not do

- **No coordinates.** A sighting records the zone and subzone, never a map position (the owner's
  ruling of 2026-12-24).
- **No addon-channel traffic.** Better Who learns only from what the client shows the player; it never
  sends or reads addon messages.
- **No secret values.** A 12.0 secret is skipped, never stored or compared (`NS.Compat`).
- **No replacement of Blizzard's own Who tab.** The Social frame's Who tab still works; Better Who opens
  beside it (BW-WHO).

## Clients

Retail and WoW Forever, from one codebase and one TOC (`## Interface: 120107, 16001`). Every client
difference goes through `core/Compat.lua` (clients-§3).
