# Compat layer — Ka0s Better Who

Every client call this addon makes outside LibKa0s's majors goes through `NS.Compat`
(`core/Compat.lua`, compat).

## The rules

- Globals are read bare at call time, never cached at file load.
- A value that may be a 12.0 secret is checked with the library's `IsSecret` (else one
  `issecretvalue` rung) and never answered, stored or joined.
- A missing API answers its documented absent value and never raises.
- `core/Compat.lua` is the one file that reads a `WOW_PROJECT_*` constant or
  `RegionalUniqueNamesEnabled`; every other file asks `NS.Compat` (clients-§3).

## The members

| Member | Answers | Source |
|---|---|---|
| `IsForever`, `IsRetail`, `ClientKey`, `ForClient` | the client | LibKa0s-Compat-1.0, with a stub |
| `RegionalNames` | whether names are unique per region (WoW Forever) | LibKa0s-Compat-1.0, with a stub |
| `UnitCharacterName(unit)` | the whole character name and its realm | LibKa0s-Compat-1.0, else `UnitName` |
| `CharacterKey`, `RealmKey` | AceDB's character and realm keys | LibKa0s-Compat-1.0; nil without it |
| `InCombatLockdown` | the combat lockdown | the client |
| `IsInInstance` | inside, and the instance type | the client |
| `IsInGroup` | whether the player is in a group | the client |

The client and name members are pure: the simulator never wraps them. The three world reads are
wrapped by `core/SimSetup.lua`, so a simulation can answer them. The `/who`, inspect and menu seams
are BW-PROBES' and land here.
