# Smoke tests — review 2026-12-25

These are in-client checks only. Before running them, re-run the gate after the changes land:
`lua tests/run.lua`, `KA0S_KIT_CLIENT=forever lua tests/run.lua` and `ka0s-bounded luacheck .`. The checks
below are mirrored in the addon's own `docs/smoke-tests.md` as TEST-6 and SAVED-7. Record results there.

## Pre-flight

- Both clients: Retail (Interface 120107) and WoW Forever (16001), with BetterWho symlinked into each
  `Interface/AddOns`.
- `/console scriptErrors 1`.
- Use a character in a capital city with other players around. Have at least one real saved search.

## C-01: a sighting captured in test mode keeps its own zone, guild and seen-by (TEST-6)

- **Setup:** pick a real guilded player you have never seen.
- **Steps:**
  1. `/bwho test`.
  2. Target the player, or `/who` their name.
  3. `/bwho test` again to end test mode.
  4. Open the player's card, then the History tab.
- **Expect:** the sighting shows the city's zone and the player's guild. "Seen by" names your own character.
  No blank zone, and no sample zone, guild or name.
- **Pass / Fail:** pass only if all three fields are right on both clients.

## C-02: a sample saved run that outlives test mode stamps nothing real (SAVED-7)

- **Setup:** a real saved search with a known Last run.
- **Steps:**
  1. `/bwho test`.
  2. On the Saved tab, press Run on a sample search that needs Continue.
  3. End test mode with `/bwho test` or by entering combat.
  4. Press Continue until the search ends.
- **Expect:** your real search's Last run, Found and what-changed lines are unchanged.
- **Pass / Fail:** pass only if nothing about the real search moved.

## Regression

- `/reload` cleanly, with no Lua error.
- Test mode on and off twice. TEST-1 to TEST-5 still hold.
- Run a real saved search to the end, both with test mode off throughout and on a second character. SAVED-1
  to SAVED-6 still hold.

## Sign-off

| ID | Tested? | Pass/Fail | Notes |
|---|---|---|---|
| C-01 | | | |
| C-02 | | | |
| Regression | | | |
