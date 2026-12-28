# Better Who: debug coverage, plan, 2026-12-28

Status: building

## The rulings

**2026-12-28. These rulings are Claude's, not the owner's own.** The owner asked for this run and told the lead to take the
calls. The lead's instruction was to take every missing and unsafe row that is recommended, and the noise rows whose removal
loses no information, and to leave the rest. The owner can overrule any row.

- **Built:** DC-1 to DC-24.
- **Left as it is:** DC-25. Without its line, how long a read of a large history took is in no log.
- **Not traced on purpose:** the five flows under *Better left untraced* in [03_FIX_LIST.md](03_FIX_LIST.md), listed in
  `docs/debug.md`.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:unsafe:modules/WhoRunner.lua:onTimeout` | build |  |  |  |
| DC-2 | `DEBUG:unsafe:modules/Inspect.lua:store` | build |  |  |  |
| DC-3 | `DEBUG:unsafe:core/BetterWho.lua:OnSharedFeatureEvent` | build |  |  |  |
| DC-4 | `DEBUG:missing:modules/WhoRunner.lua:Start` | build |  |  |  |
| DC-5 | `DEBUG:missing:modules/Capture.lua:FromUnit` | build |  |  |  |
| DC-6 | `DEBUG:missing:modules/Store.lua:Prune` | build |  |  |  |
| DC-7 | `DEBUG:missing:modules/Store.lua:Forget` | build |  |  |  |
| DC-8 | `DEBUG:missing:modules/Window.lua:Show` | build |  |  |  |
| DC-9 | `DEBUG:missing:modules/HistoryTab.lua:landRead` | build |  |  |  |
| DC-10 | `DEBUG:missing:settings/Schema.lua:format:capture.zones` | build |  |  |  |
| DC-11 | `DEBUG:missing:modules/StoreNotes.lua:SetRating` | build |  |  |  |
| DC-12 | `DEBUG:missing:modules/Saved.lua:Run` | build |  |  |  |
| DC-13 | `DEBUG:missing:modules/Inspect.lua:Request` | build |  |  |  |
| DC-14 | `DEBUG:missing:modules/InspectStats.lua:pump` | build |  |  |  |
| DC-15 | `DEBUG:missing:modules/PartyRun.lua:ask` | build |  |  |  |
| DC-16 | `DEBUG:missing:modules/Groups.lua:Sync` | build |  |  |  |
| DC-17 | `DEBUG:missing:modules/Contacts.lua:keep` | build |  |  |  |
| DC-18 | `DEBUG:missing:modules/WhoHook.lua:OnSlashWho` | build |  |  |  |
| DC-19 | `DEBUG:missing:modules/Reads.lua:setFight` | build |  |  |  |
| DC-20 | `DEBUG:missing:modules/Hooks.lua:LookUpTarget` | build |  |  |  |
| DC-21 | `DEBUG:missing:diagnostics:who` | build |  |  |  |
| DC-22 | `DEBUG:missing:core/LifecycleSetup.lua:StoodDownRefusal` | build |  |  |  |
| DC-23 | `DEBUG:missing:modules/UnitTip.lua:OnUnit` | build |  |  |  |
| DC-24 | `DEBUG:noise:modules/Inspect.lua:store` | build |  |  |  |
| DC-25 | `DEBUG:noise:modules/Reads.lua:New` | left as it is | none | none | none |
