# Better Who: test and sim data, fix list, 2026-12-28

| Id | Priority | Gap | Fix | Pinned by | Smoke |
|---|---|---|---|---|---|
| TS-1 | P2 | No scenario played an invite, a duel or a whisper you send | `world`: the target asks for a duel, you invite the mouseover. `group`: the tank invites you, you whisper back | `testsim_world`, `testsim_group` | SIM-4, SIM-5 |
| TS-2 | P2 | No scenario changed a guild, so three tooltip lines could not be seen | `world`: the one who leveled up joins another guild, and a last step points at them | `testsim_world` | SIM-4 |
| TS-3 | P3 | The case `testsim_tooltip` said "every line" and checked the lines of an inspected player | Its name says what it checks | itself | none |
| TS-4 | P3 | Another character who took a known name is seen in no scenario | Left for later: rare in play, and the suites cover it | `tests/test_unittip.lua` and the store's suites | none |

No P1. No side finding, nothing for LibKa0s.
