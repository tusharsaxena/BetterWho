# Architecture — Ka0s Better Who

The engineer brief and the hub of the doc set (documentation-§3). Topic detail lives in the pages the
Documentation map lists; this file keeps a summary and one link per topic.

## Overview

Ka0s Better Who is a better `/who` for Retail and WoW Forever: a search window over the game's `/who`,
a history of every player sighting (from `/who` and the open world, one per player per zone per hour,
pruned after 30 days by default), a character card and an insights view. This first release (BW-SCAF)
is the shell those features land in: the window, the settings, the slash commands, the launcher, test
mode, the simulator's host and the diagnostics report.

It is an Ace3 addon (AceAddon, AceDB, AceConsole, AceEvent, AceTimer) on LibKa0s v1.141.0, vendored
whole into `libs/LibKa0s/`, each major reached through a `core/*Setup.lua` descriptor with a
degradation stub (library-stack-§7). One codebase and one TOC serve both clients
(`## Interface: 120107, 16001`); every client difference goes through `core/Compat.lua` (clients-§3,
[compat-layer.md](compat-layer.md)).

Templates: the infrastructure files come from Ka0s Item Search, the dual-client Compat and the
simulator host from Ka0s Bank Ledger, each adapted rather than copied.

## Module Map

`core/` holds the setup files, the addon object, the AceDB setup and Compat; `modules/` the history
store (`modules/Store.lua`), the sighting sources (`modules/Capture.lua`), groups with you (`modules/Groups.lua`), the inspect cache (`modules/Inspect.lua`), the `/who` query, planner and runner (`modules/WhoQuery.lua`, `modules/WhoRunner.lua`), the window, the simulator and the diagnostics sections; `settings/` the schema, the slash dispatcher and the pages;
`defaults/` the one defaults tree and the per-client capital cities; `locales/` the enUS strings. Load order and every file's job:
[module-map.md](module-map.md).

## Settings Schema

`BetterWhoDB` (AceDB) holds the profile (enabled, scale, alpha, locked, the fade, the window's fold,
the skin, the capture switches (*Inspect automatically* among them), cooldown and never-record zones, and the retention rules) and a global part (`schemaVersion`, the
minimap table and the account-wide history store `modules/Store.lua` owns: people, packed
sightings, the GUID index, the interned names and the open-group index; each person carries their groups with you and their last inspect). Every write goes through
`NS.SetByPath`. The window's drop point and size are named non-setting state written by
`modules/Window.lua` alone. Every key, writer and migration: [schema.md](schema.md).

## Message Bus

Five messages. `NS.MSG.TEST_MODE_CHANGED` = `Ka0s_BetterWho_TestModeChanged`, sent by
`NS.ToggleTestMode` and heard by the window's own bus target. `NS.MSG.PERSON_UPDATED` =
`Ka0s_BetterWho_PersonUpdated` (the execution plan's `BW_PERSON_UPDATED`, architecture-§4), sent by
`modules/Store.lua` on any change to a person with the key, or with nil after a prune or a purge
that changed many. `NS.MSG.WHO_PROGRESS` (`Ka0s_BetterWho_WhoProgress`; payload i, n, found),
`NS.MSG.WHO_RESULTS` (`Ka0s_BetterWho_WhoResults`) and `NS.MSG.WHO_DONE` (`Ka0s_BetterWho_WhoDone`;
payload floorHit) are the plan's `BW_WHO_PROGRESS`, `BW_WHO_RESULTS` and `BW_WHO_DONE`, sent by
`modules/WhoRunner.lua` for the Search tab. `NS.MSG` is strict, so a misspelled constant raises.

## Slash Commands

`/bwho` and `/betterwho` on every install, and `/bw` when nothing else holds it at login
(`NS.ClaimBW`, `settings/Slash.lua`). Twenty-one verbs over one LibKa0s-Slash-1.0 dispatcher; every
printed example names `/bwho`. Verbs and the claim: [slash-dispatch.md](slash-dispatch.md).

## Event Subscriptions

Eleven, through `NS.FEATURE_EVENTS`: `PLAYER_REGEN_DISABLED` (combat stops a simulation and ends test
mode), the five sighting sources `modules/Capture.lua` declares (`NAME_PLATE_UNIT_ADDED`,
`PLAYER_TARGET_CHANGED`, `UPDATE_MOUSEOVER_UNIT`, `GROUP_ROSTER_UPDATE`, `INSPECT_READY`) and the
group record's `GROUP_ROSTER_UPDATE` (shared through the dispatcher), `PLAYER_ENTERING_WORLD`,
`CHAT_MSG_LOOT` and `PLAYER_LOGOUT` (`modules/Groups.lua`), and the inspect cache's
`INSPECT_READY`, `PLAYER_TARGET_CHANGED` and `GROUP_ROSTER_UPDATE` (shared) and
`PLAYER_REGEN_ENABLED` (`modules/Inspect.lua`), and the `/who` runner's `WHO_LIST_UPDATE`
(`modules/WhoRunner.lua`). The stand-down drops them and the
stand-up re-registers them (slash-commands-§7); every stand-up also arms the chunked retention prune
and a group pass. The lifecycle, capture and the prune: [data-flow.md](data-flow.md).

## Taint Notes

Nothing secure. The window, the key binding's button (a plain `Button`, no secure template) and the
settings pages are insecure frames. The one hook is `hooksecurefunc("NotifyInspect")`
(`NS.Compat.HookNotifyInspect`, installed once by `modules/Inspect.lua`): a post-hook that only
reads the time, so anyone's inspect restarts the cache's spacing; it cannot be removed and does
nothing while stood down. The settings panel and Reset
all settings refuse in combat through the library (options-ui-§2). The simulator never answers a
protected call: it wraps only `NS.Compat`'s world reads.

## Known Limitations

- The `/who` runner (builder's calls, BW-WHO): it asks for every reply on the Who list
  (`SetWhoToUi(true)`, probe P-WHO4) before each send; until BW-WHOHOOK, a search may pop
  Blizzard's Who list. A reply that arrives while a search waits is taken as the search's: another
  addon's `/who` answered in that window is merged into the results. A lost reply is retried by
  Continue after five seconds. A single level, class and race still at the cap is the floor: the
  search ends with `floorHit` and lists the first fifty. The planner's parts run depth first.
  There is no Search tab yet (BW-SEARCH): the runner has no caller until BW-WHOHOOK and BW-SEARCH.
- The capture switches and the never-record list have no settings rows yet (BW-SETTINGS); they hold
  their defaults (everything on, no zone listed).
- Zone names are compared as the client reports them, enUS in `defaults/Capitals.lua`: on a client in
  another language *Record in capital cities* off excludes nothing until the list carries that
  language's names.
- Groups with you are recorded whatever the sighting exclusions say (capitals, the never-record
  list, *Record in the open world*): those gate sightings, not groups (builder's call, BW-GROUPS).
  A loot line is matched with the client's own `LOOT_ITEM*` strings, so a chat addon that rewrites
  them into a shape the strings no longer describe stops the loot list until it puts them back.
  A member's group entry names the first instance the group entered; a second dungeon in the same
  group is not a second entry.
- The inspect cache (builder's calls, BW-INSPECT): an automatic inspect runs only out of combat,
  with *Inspect automatically* (`capture.inspect`, no settings row until BW-SETTINGS) and *Record
  in the open world* on, and not again within an hour of the person's last inspect; a job whose
  player has left, cannot be inspected or is out of range is dropped rather than retried (the next
  target change or roster pass asks again). It is stored whatever the sighting exclusions say, and
  an inspect keeps the person for *Keep people for* as a sighting does. Talents are a Retail loadout
  string; WoW Forever stores none (probe P-TALENTS).
- The window is a shell. Search, history, the character card and insights arrive with BW-SEARCH,
  BW-SIGHT, BW-HIST, BW-CARD and BW-INSIGHT.
- Test mode's strip promises sample players, but the window shows only its placeholder line until
  BW-TESTSIM fills the sample data and the simulator's scenarios.
- `/bw` is claimed at PLAYER_LOGIN. An addon that registers `/bw` later (a load-on-demand addon
  loaded after login) is shadowed by whichever registration the client resolves last; `/bwho` always
  works.

## Documentation map

### Required (documentation-§3, Tier 1)

| Doc | Covers |
|---|---|
| `ARCHITECTURE.md` | This file: the hub, the registers and the deviations |
| `scope.md` | What Better Who answers, and what it deliberately leaves alone |
| `module-map.md` | Every non-vendored file, its responsibility, the load order and the per-client table |
| `schema.md` | The SavedVariables shape, every default, its writers and the migrations |
| `settings-panel.md` | The `Page \| Covers` table and the page, tab and row tree |
| `data-flow.md` | Lifecycle, events, the stand-down, test mode and the simulator |
| `common-tasks.md` | Recipes: a setting, a slash verb, a message, a locale string, a perf bucket |

### Conditional (documentation-§3, Tier 2)

| Doc | Status | Trigger |
|---|---|---|
| `debug.md` | Present | The diagnostics dump is a debug surface (debug-logging-§14) |
| `midnight-quirks.md` | Present | Clients includes Retail; holds the vendored Retail catalog |
| `forever-quirks.md` | Present | Clients includes Forever; holds the vendored Forever catalog |
| `slash-dispatch.md` | Present | Eight verbs or more in `NS.COMMANDS` (21 on 2026-12-24) |
| `profiles.md` | Present | The Profiles page ships in the options UI |
| `compat-layer.md` | Present | `core/Compat.lua` holds more than three function members (25 on 2026-12-24) |
| `perf-analysis/README.md` | Present | The performance harness is wired (`core/PerfSetup.lua`) |
| `forever-probes.md` | Present | Clients includes Forever and the `/who`, menu, inspect and sighting probes are unanswered (BW-PROBES) |
| `message-bus.md` | Not applicable | Two messages, not more than ten |
| `known-limitations.md` | Not applicable | Known Limitations is under 60 lines |
| `taint.md` | Not applicable | Taint Notes is under 60 lines |

### Verification and record (documentation-§3)

| Doc | Covers |
|---|---|
| `testing.md` | How to run the harness under both profiles and lint; the green commit gate |
| `smoke-tests.md` | The in-game smoke-test suite, on Retail and WoW Forever |
| `test-cases.md` | The generated case inventory (authoritative pass count) |
| `performance.md` | The addon performance page: buckets, brackets, budgets, the capture workflow |
| `automated-tests/README.md` | What the automated-test record is and how to produce it |
| `automated-tests/RESULTS.md` | One row per run; generated by the runner, never hand-edited apart from the watch list's `Disposition` column (automated-tests-§4) |

### Addon-specific (documentation-§3, Tier 3)

None yet.

Frozen and generated material is out of the map and named once per directory (documentation-§3):
`docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`, `docs/perf-analysis/<run>/`,
`docs/revendor/<date>-v<tag>/`, `docs/seed-research/<date>-<flavor>/`, `docs/test-sim/<date>/`,
`docs/settings-rework/<date>/`, `docs/superpowers/` and `docs/investigations/`. Only
`docs/automated-tests/<run>/` exists today.

## Documented deviations

| Rule | What differs | Why | Decided | Re-check trigger |
|---|---|---|---|---|
| slash-commands-§1 (2-3 lowercase characters as the primary verb) | When another addon holds `/bw` at login (BigWigs, on most raiders' installs), the primary is `/bwho`, four characters. `/bw` is claimed only when free (`NS.ClaimBW`, `settings/Slash.lua`; `tests/test_slash.lua` `slash_bw_claim_free` and `slash_bw_claim_taken`) | The owner's ruling of 2026-12-24 ("/bw /bwho and /betterwho"), with `/bw` known to clash with BigWigs: taking `/bw` over another addon would break that addon, and no free 2-3 character verb was chosen | 2026-12-24 | The standard adds a clash rule for a taken short verb, or the owner picks another short verb |

### Files over the 1500-line cap

Nothing is over the cap today.
