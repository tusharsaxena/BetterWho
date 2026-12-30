# Better Who: test and sim data, fix list, 2026-12-30

| Id | Priority | Gap | Fix | Pinned by | Smoke |
|---|---|---|---|---|---|
| TS-1 | P1 | A session started in Stormwind City, where a target and a group are not recorded by default. So the steps of `scan`, `group` and `party` that say so recorded nobody | A session starts in Goldshire (`Host.NewWorld`) | `testsim_start_zone` | SIM-12 |
| TS-2 | P2 | Sightings are kept 90 days now, and every sample was seen in the last 30, so *Last 30 days* and *Last 90 days* looked like *Any time* | Three sample people last seen 40 to 65 days longer ago (`TD.AWAY`) | `testsim_long_ago` | TEST-25 |
| TS-3 | P2 | No scenario showed a player of the other faction. A session also asked the game for the side of your real target | `scan` ends with one; the world answers for everyone but you (`P.UnitFaction`) | `testsim_scan_otherside` | SIM-12 |
| TS-4 | P3 | *Nothing counted yet* was seen in no mode | The new character of `scan` has no figure in their statistics | `testsim_scan` | SIM-12 |
| TS-5 | P3 | Another character who took a known name was seen in no scenario. This is TS-4 of [2026-12-28](../2026-12-28/03_FIX_LIST.md), `SIM:2026-12-28:TS-4` | `scan` has one, and a unit that becomes someone else no longer keeps the gear of the one before | `testsim_scan_namesake` | SIM-12 |

Nothing is left for later. No side finding, nothing for LibKa0s.
