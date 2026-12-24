# Data flow — Ka0s Better Who

## Lifecycle

- **File load.** Each setup file builds its module or its degradation stub. `modules/Window.lua`
  creates the binding button and publishes `NS.BINDINGS`. `core/SimSetup.lua` wraps every
  `NS.Compat` function member that is not a fact of the install.
- **`OnInitialize` (ADDON_LOADED).** The store, the migrations, the skin, the slash commands
  (`/bwho`, `/betterwho`) and the settings category.
- **`OnEnable` (PLAYER_LOGIN).** The `/bw` claim (`NS.ClaimBW`), the launcher, then the latch: the
  `disabled` hold follows the stored `enabled`.

## Event subscriptions

| Event | Handler | Why |
|---|---|---|
| `PLAYER_REGEN_DISABLED` | `addon:OnEnterCombat` | Combat stops a simulation, then ends test mode |
| `NAME_PLATE_UNIT_ADDED` | `addon:OnCaptureNameplate` | A player's nameplate is a sighting (`modules/Capture.lua`) |
| `PLAYER_TARGET_CHANGED` | `addon:OnCaptureTarget` | The player's target, when another player |
| `UPDATE_MOUSEOVER_UNIT` | `addon:OnCaptureMouseover` | The player under the mouse |
| `GROUP_ROSTER_UPDATE` | `addon:OnCaptureRoster` | One pass over the group's members, a second after a burst settles |
| `INSPECT_READY` | `addon:OnCaptureInspect` | The inspected player, found among target, focus, mouseover and the group by GUID |

Every event is registered from `NS.FEATURE_EVENTS` by the stand-up and dropped by the stand-down.

## Capture

Each capture event becomes one `NS.Capture.FromUnit(unit, source)`: the unit's facts through
`NS.Compat.UnitPlayer` (nil for a non-player, the player themself, or a secret name or GUID, which
skips the sighting), the player's zone and sub-zone through `NS.Compat.ZoneText`, the exclusions
(`NS.Capture.IsExcluded`: capitals while *Record in capital cities* is off, the never-record list),
then one `NS.Store.Record` stamped with the character that saw it (`NS.Compat.CharacterKey`). A unit
out of sight (a group member in another zone) is skipped rather than placed in the player's zone. The
`/who` runner hands each row to `NS.Capture.FromWho`, which tests the row's own zone. `capture.who`
and `capture.world` switch the two families off; a stood-down addon records nothing. Each handler is
O(1): nothing walks the store (`tests/test_capture.lua` `capture_handler_o1` counts the VM
instructions at 10 and at 20,000 people).

## The prune

Every stand-up (login included) arms `NS.Capture.SchedulePrune`: ten seconds later
`NS.Store.Prune(now, 4)` runs one slice a frame until it answers done (spec §6.5). The stand-down's
`CancelAllTimers` stops it; the next stand-up resumes the same pass.

## The stand-down

Writing `enabled = false`, or a perf capture's hold, runs `NS.StandDown`: every event, timer and bus
registration dropped, the sim stopped and its panel closed, test mode ended, the window hidden. The
stand-up replays the bus record and re-registers from current state (slash-commands-§7).

## Test mode and the simulator

`/bwho test` turns test mode on: the window opens with the test strip under its title bar. Combat or
a second `/bwho test` ends it and closes the window it opened. Sample players arrive with BW-TESTSIM.

`/bwho sim` opens the simulator's panel. A scenario (none yet; BW-TESTSIM) refuses to start while
stood down, in test mode, in combat, in an instance or in a group. While one runs the sim strip docks
under the title bar.
