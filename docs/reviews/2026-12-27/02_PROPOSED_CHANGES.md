# Better Who review, 2026-12-27: proposed changes

Standard: Ka0s WoW Addon Standard v2.144.0 (2026-12-26), read from the sibling `WowAddonStandards` at `a369c5c`.

## Design

**A. A question carries its own record (F-001, F-003).** The fault is one shared variable that the client's hide-then-show order overwrites. Blizzard already hands `data` back to `OnAccept` and `OnHide`, so each question can own its record.

- *Clear the old question first with `StaticPopup_Hide`:* rejected. For the same limit changed twice, the old question's No would overwrite the value just set.
- *Store the value only on Yes:* safest, but the settings library writes before it calls `onChange`. That would be a library change.
- *One dialog per limit:* rejected. Two changes of the same limit would still collide.

**B. Ask the runner the right question (F-002).** `run` counts the runner's own searches and `serial` counts what is on show. The saved run is about the first.

**C. Bring complexity back under the gate (F-004).** Split by decision, not by length.

**D. One home for small helpers (F-006, F-010).** Only those with the same meaning everywhere and no options.

**E. Docs and the performance ceiling (F-005, F-007 to F-009).**

## Upstream change-set

**U-1 (F-011), WowAddonStandards, `standards/ADDONS.md`.** Add Better Who's row: Clients `Retail · Forever`, and its launcher, skin preview and Sim mode cells. This is not an edit in this repo. No library change and no re-vendor is needed.

## Changes

### C-1: one record per question (F-001)

`settings/PageRows.lua`, `:142` and `:161-211`.

```lua
local asks = {}   -- [path] = the open question about it, { path, value, old }

OnAccept = function(_, ask) PR.AcceptShorten(ask) end,
OnHide   = function(_, ask) PR.DeclineShorten(ask) end,

-- True once, and only for the newest question about its limit.
local function take(ask)
    if not ask or asks[ask.path] ~= ask then return false end
    asks[ask.path] = nil
    return true
end

function PR.AcceptShorten(ask)
    if not take(ask) then return end
    confirmed[ask.path] = ask.value
    prune()
end

function PR.DeclineShorten(ask)
    if not take(ask) then return end
    restoring = true
    NS.SetByPath(ask.path, ask.old)
    restoring = false
end

-- retentionChanged: the branch that asks nothing also drops an open question
confirmed[path], asks[path] = value, nil
-- and the branch that asks
local ask = { path = path, value = value, old = old }
asks[path] = ask
StaticPopup_Show("BETTERWHO_SHORTEN", retentionLabel(path), tostring(value), ask)
```

A second limit now declines the first question, as a dismissed dialog should. The same limit changed twice keeps the newest value.

- **Tried** in a scratch clone on both profiles: Yes gives 10 with 365 kept, No gives 50 and 365, the same limit twice gives 20 on Yes and 50 on No, and the 100-day-old person survives the prune. `luacheck` clean.
- **One existing case must change with it.** `settings: a shorter retention asks first…` calls the handlers with no `data` and failed in the trial. C-3 makes it answer through the dialog. Its assertions stay.
- **Risk:** the first limit goes back to its old value while the second question shows. That is the safe direction, but the player may not notice. A chat line would help and is the owner's call.
- **Open:** a lowered value is stored before the answer. If smoke test S-1c shows it survives a reload, also decline open questions at `PLAYER_LOGOUT`.
- **Standards:** keeps the single write seam (architecture-§5). The dialog's `Yes` has no combat check today; options-ui-§2 (*A host confirmation is refused in combat too*) covers dialogs a settings control opens, so settle that here with `refusedInCombat`, as Purge does, and decline on refusal.

### C-2: stamp by run (F-002)

`modules/Saved.lua:558`: `run = NS.WhoRunner.State().run`. `:572`: `if st.run ~= p.run or st.stopped then return end`. The root check at `:575` stays, so a reply that lands *during* test mode is still not stamped. Tried on both profiles: the run is stamped.

### C-3: a dialog stand-in that behaves (F-003)

`tests/wow_mock.lua`: `StaticPopup_Show` keeps the visible dialog and its `data`, hides it first on reuse (`OnHide` with the old `data`), and still fills `__popups`. Add an answer helper that calls `OnAccept` and then `OnHide`. New cases:

1. two limits, answered Yes and No
2. the same limit twice
3. Defaults while a question is up
4. a saved search across a test-mode visit (C-2)
5. the start of the day on both clock-change days (C-5)

**Moves the test count:** 913 to 918 cases in the inventory. `docs/test-cases.md` and the README badge move in the same commit (testing-§5).

### C-4: seven functions under CCN 15 (F-004)

- `B.Open`: take out the choice of what to edit (`savedId`, `spec`, box text) and the building of `state`. The rest is the window opening.
- `countMember`: take the test "is counted" out from the counting. This runs per person, so check `guilds*` in `tests/perf.lua` before and after.
- `P.InspectTalentSource`: build one tree in its own function.
- The four in `tests/`: split the cases by what they assert. No assertion is dropped.

Each shipping function keeps its behavior, and existing cases cover all three (`test_searchbuilder`, `test_guilds`, `test_sim`). No commit gate is proposed (performance-§10, automated-tests-§3). Where a case does not already pin the behavior, add one first (testing-§13).

### C-5: shared helpers and the day's start (F-006, F-010)

One `dayStart` that sets `d.isdst = nil`, one `barInset`, one `trim`, on a small file that loads before its users. Better Who's own source only. Do not add options to them; a caller that needs something else keeps its own.

### C-6: the step ceiling (F-005)

`tests/perf_bigdata.lua:99`: check steps for a runaway only, for example at three times the slowest quiet run, and leave bytes and calls as they are. State the new figure's source in the comment above it.

### C-7: docs and comment (F-007, F-008, F-009)

- `docs/ARCHITECTURE.md:121`: "sending the line to the game itself, never through Blizzard's handler, when *Replace /who output* is off".
- `docs/ARCHITECTURE.md:209`: name the folders that exist, or drop the sentence.
- `modules/WhoHook.lua:79`: move `local wrap` above the comment.

## Standards conformance

| Change | New deviation? | Rule that shaped it |
|---|---|---|
| C-1 | None | architecture-§5, options-ui-§2 |
| C-2 | None | |
| C-3 | None | testing-§5, testing-§12 |
| C-4 | None | automated-tests-§3, performance-§10, performance-§11, testing-§13 |
| C-5 | None, if `core/` load order and `docs/module-map.md` are updated | layout-§1 |
| C-6 | None | performance-§9 |
| C-7 | None | documentation-§3 |

No change touches `libs/` or `tests/_kit/`.
