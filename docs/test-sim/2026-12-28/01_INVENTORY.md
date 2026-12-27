# Better Who: test and sim data, inventory, 2026-12-28

Standard v2.148.0. Tree 5537c73, before 2.2.0, the first release. Client: WoW Forever only; the Retail data is dead code (#11) and was
left alone. Baseline: 1237 passed, 0 failed, 1 skipped; luacheck 0 / 0.

## The data and the scenarios

- **Test mode** (`modules/TestData.lua`, `modules/SampleTalents.lua`): 66 sample people laid over the store, a sample `/who` search,
  saved and recent searches, and a sample party summary. It is session-only, ends in combat, and has its strip on every window.
- **Simulator** (`core/SimSetup.lua`, `modules/Sim.lua`, `modules/SimScenario.lua`): five scenarios, `who`, `guild`, `world`,
  `group` and `party`, on LibKa0s-Sim-1.0, writing to a scratch store.
- **Suites:** `tests/test_testdata.lua`, `tests/test_sim.lua`. **Smoke rows:** TEST-1..21, SIM-1..11.
- **People:** all from the library (`Sim.Sample`, `Sim.SampleCrowd`); a case refuses a name written in the addon's own code.

## How the coverage was measured

A probe outside the repo played every scenario to its end with every tooltip line set to Always, wrote down what the sample
tooltip said and which contacts were kept, then turned test mode on and counted what each person's card has.
The rest was read from the code: the feature events of `docs/data-flow.md` against the events the steps fire.

## Combat and hidden values

Test mode and the simulator refuse in combat, so neither can show it. Suites cover both modes ending in combat, reads held in a
fight and hidden values; the COMBAT and CAPTURE smoke rows cover them in game.
