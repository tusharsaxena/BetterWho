# Better Who review, 2026-12-27: in-game checks

What the headless suites cannot show. Run on Retail and on WoW Forever unless a step says otherwise.

## Pre-flight

1. Outside the game: `lua tests/run.lua` and `KA0S_KIT_CLIENT=forever lua tests/run.lua` pass, and `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` is 0/0.
2. **Back up `BetterWhoDB` with the game closed.** S-1 changes how long history is kept.
3. In game: `/console scriptErrors 1`, `/reload`, `/bwho debug on`.
4. Note the figures on Settings > AddOns > Ka0s Better Who > Data > History, and the three limits.

## Per change

### S-1: the shorter-retention question (C-1, F-001)

**Setup:** *Keep people for* 365, *Maximum sightings per person* 50. Never press Yes in S-1a.

**S-1a, two limits, No**
1. Lower *Keep people for* to 360. The question appears. Do not answer it.
2. Lower *Maximum sightings per person* to 45. The question now names that limit.
3. Press **No**.

**Expected:** the limits read 365 and 50.
**Fail:** either limit reads 360 or 45. Set it back to its old value at once, before you reload.

**S-1b, same limit twice, Yes**
1. Lower *Maximum sightings per person* to 45, then to 40, without answering in between.
2. Press **Yes**. This deletes sightings past the newest 40 of each player.

**Expected:** the limit reads 40. **Fail:** any other value.

**S-1c, reload with the question up (unverified)**
1. Lower *Keep people for* to 360, do not answer, and `/reload`.
2. Read the limit.

**Pass:** 365. **Fail:** 360, and C-1 then needs the logout step. Set it back to 365.

### S-2: a saved search across test mode (C-2, F-002)

1. Save a search that needs at least two queries, such as `1-60`. Note its *Last run*.
2. Press Run. When Continue shows, type `/bwho test` twice.
3. Press Continue until the search ends, then go back to the list with Clear.

**Pass:** *Last run* says now and *Found* matches. **Fail:** *Last run* did not change.

### S-3: the search builder (C-4)

1. Open Build… empty, from Edit on a saved search, and from Save on a recent one.
2. Press Escape each time.

**Pass:** the right fields are filled each time, Escape closes only the builder, and a second Escape closes the window. **Fail:** anything else.

C-3, C-5, C-6 and C-7 have nothing to see in the game.

## Unverified points

### S-4: tooltip with a key held, in combat

1. Tooltip page: *Only while holding* Shift, *Show in combat* on.
2. In combat, point at a player you have a record of. Press and release Shift five times.

**Pass:** the lines come and go, with no Lua error and no "action blocked" message. **Fail:** either one.

### S-5: login inside a group

1. Join a group with a player and note *Grouped n×* on their card.
2. Log out to character select, log back in while still grouped, and wait 10 seconds.

**Pass:** the figure is the same. **Fail:** it went up by one.

### S-6: whisper from a card

1. Press Whisper on a card, send the message, then use an ability from the action bar in combat.

**Pass:** no "action blocked" message naming Better Who. **Fail:** one appears.

## Regression

1. Fresh login: no errors, window opens with `/bwho`.
2. In a capital with default settings, stand still for a minute: no new sightings. Shift-click a name in chat: that player is recorded.
3. Inspect a player with the achievement window closed, then open it and compare achievements yourself: no error.
4. `/bwho disable`, `/bwho enable`: the window, tooltip lines and `/who` stop and come back.
5. `/bwho sim`: run one scenario to the end, stop it, and check the figures from pre-flight are unchanged.
6. Combat, a boss kill, leaving the group: the party summary shows once, after combat.

## With the rest of the collection

1. Enable every Ka0s addon for this client and `/reload`.
2. Type `/bwho`, `/betterwho` and, unless another addon has it, `/bw`: each opens Better Who.
3. Type each other addon's first command: each opens its own addon.
4. Settings > AddOns lists each addon once.

**Pass:** all four hold with no error.

## Sign-off

| Check | Client | Tested? | Pass/Fail | Notes |
|---|---|---|---|---|
| S-1a two limits | Both | | | |
| S-1b same limit | Both | | | |
| S-1c reload | Both | | | |
| S-2 saved search | Both | | | |
| S-3 builder | Both | | | |
| S-4 tooltip key | Both | | | |
| S-5 login in group | Both | | | |
| S-6 whisper | Both | | | |
| Regression | Both | | | |
| Collection | Both | | | |
