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

Every event is registered from `NS.FEATURE_EVENTS` by the stand-up and dropped by the stand-down.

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
