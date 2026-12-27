# Better Who: test and sim data, coverage, 2026-12-28

T: test mode. S: a scenario. K: a suite alone. The state is the one before this pass; the last column says what changed.

| What a player sees | Before | After |
|---|---|---|
| Card sections: gear, talents, professions, statistics, PvE, PvP, whereabouts, interactions, note, actions | T, S:group | same |
| A stranger's card, a card with nothing known, an old inspect, an empty and a loading slot | T | same |
| Stars, notes, tags, role tags, Always keep, a contacted recruit | T | same |
| Contacts of all four kinds, both ways | T | same |
| Contacts as they happen: a whisper received, a trade | S:group | same |
| Contacts as they happen: an invite, a duel, a whisper you send | K | S:world, S:group (TS-1) |
| A level-up | T, S:world | same |
| A change of guild | T | T, S:world (TS-2) |
| Tooltip: class, gaps, professions, bosses, PvP, battlegrounds, duels, quests, kills, gold, compared with you, groups | S:group | same |
| Tooltip: levels since you met, guild changes, their guild from your side | K | S:world (TS-2) |
| Tooltip: tags and your note | K; S once the player rates or notes someone in the run | same |
| Tooltip and store: another character who took a known name | K | K (TS-4) |
| `/who`: a split search, Continue, a lost reply, one's own guild | S:who, S:guild | same |
| Party summary | T, S:party | same |
| Nameplates left out in a capital, the cooldown | S:world | same |
| Inspects: by hand, at a ready check, out of range | S:world, S:group | same |
| History, Insights, Guilds, Saved: menus by letter, heatmap, long names, changes since the last run | T | same |

## The three counts (preview-mode, *Kept current at every release*)

- **Coverage:** two gaps, closed (TS-1, TS-2). One left for later (TS-4).
- **Currency:** the ten sample items have the names WoW Forever's ForeverDB 2026.12.27.343 gives their ids. The statistic ids,
  enchant ids and talents were taken from the client's own tables on 2026-12-26 and 2026-12-27, and were not looked up again.
- **Fidelity:** all five scenarios play to their end. One case's name claimed more than it checked (TS-3).

No finding against preview-mode's rules on the marker, the refusals, sending nothing, writing nothing and sample names.
