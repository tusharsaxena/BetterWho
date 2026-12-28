local _, NS = ...
-- modules/InspectWhen.lua: NS.InspectWhen, what makes an automatic inspect of the target and the group happen
-- (modules/Inspect.lua sends and reads it, and decides whether it may).
--
-- THE MOMENTS.
--   * a new target: asked for at once.
--   * the group: every member, SOON seconds after a roster change, a ready check, the end of a fight, a won boss
--     (ENCOUNTER_END or BOSS_KILL) or a finished run (LFG_COMPLETION_REWARD, CHALLENGE_MODE_COMPLETED,
--     PVP_MATCH_COMPLETE). One pass however many of these come together. The target is asked for with them.
--     A boss dies in combat: the pass finds it so and does nothing, and the fight's end makes the next.
--   * a trade that opens and a duel someone asks the player for: that player.
-- Each goes through NS.Inspect.Request, so the switches, the re-inspect delay, combat, the spacing, one inspect at
-- a time and Blizzard's own window hold for all of them, and one asked for by hand goes first.
--
-- THE LOOKS. Someone who is due but too far away, still loading or waiting in the queue is looked for again: LOOK_EVERY
-- seconds later, then twice as long each time nobody could be asked, LOOK_MAX at most. It is one timer, it asks only
-- who is in range, and it stops once each is read or gone, when the settings are off and in combat (the fight's end
-- starts over). Three things keep it from going on for nothing: a target who never comes near is given up after
-- TARGET_LOOKS, a player whose inspects brought nothing or not every item MISSES times running is left to the moments
-- above, and so are the statistics of one whose inspect is fresh.
--
-- COSTS. A handler asks for one player or arms one timer. A pass and a look walk the group, forty units at most.
--
-- LOAD ORDER. LOAD-BEARING: after core/BetterWho.lua (NS.addon, NS.FEATURE_EVENTS) and modules/Inspect.lua, both
-- read at FILE SCOPE. The stand-down's step is Inspect.Reset, which calls When.Reset.

NS.InspectWhen = NS.InspectWhen or {}
local When = NS.InspectWhen
local Inspect, addon = NS.Inspect, NS.addon

When.SOON         = 1    -- seconds: a burst of events becomes one pass
When.LOOK_EVERY   = 10   -- seconds to the first look for those still due
When.LOOK_MAX     = 60   -- seconds between two looks at most
When.TARGET_LOOKS = 10   -- looks for one target
When.MISSES       = 5    -- inspects of one player that brought nothing or not every item, after which the looks leave them

local passTimer, lookTimer, lookAt
local wait, targetLooks, looks = When.LOOK_EVERY, 0, 0

--- For the diagnostics report: { looks (made this session), waiting (whether one is due) }.
--- @return table
function When.State() return { looks = looks, waiting = lookTimer ~= nil } end

--- Forget the timers (Inspect.Reset: the stand-down, a simulation's start and stop, the suites).
function When.Reset()
    if passTimer then addon:CancelTimer(passTimer) end
    if lookTimer then addon:CancelTimer(lookTimer) end
    passTimer, lookTimer, lookAt = nil, nil, nil
    wait, targetLooks = When.LOOK_EVERY, 0
end

-- The debug line for a target not asked for by itself: refused, or out of reach. None for a look `again`, nor for the group.
local function traceTarget(who, unit, refusal, again)
    if again or unit ~= "target" or not NS.State.debug then return end
    if refusal or not (Inspect.IsAsked(who.guid) or Inspect.InReach(unit)) then
        Inspect.TraceTarget(who, refusal)
    end
end

-- Ask for `unit` when they are due; `again` in a look. Answers "asked", or "later" for one to look for again, or
-- "unrecorded" (NS.Inspect.Request's), or nil for nobody, a creature, the player, one just inspected or given up.
local function ask(unit, again)
    local who = NS.Compat.UnitPlayer(unit)
    if not who then return NS.Compat.UnitLoading(unit) and "later" or nil end
    local refusal = Inspect.Refusal(who, unit)
    traceTarget(who, unit, refusal, again)
    if refusal == nil then
        if again and Inspect.Misses(who.guid) >= When.MISSES then return nil end
        if Inspect.IsAsked(who.guid) or not Inspect.InReach(unit) then return "later" end
    end
    if refusal == nil or not again then Inspect.Request(unit, false) end   -- a fresh one may still be without statistics
    if refusal == nil then return "asked" end
    return refusal == "unrecorded" and refusal or nil
end

-- Ask for the whole group and the target. Answers whether someone is still due, and whether anyone was asked for. A
-- member the store does not know yet is about to be (modules/Groups.lua); such a target is a stranger, and stays one.
local function askAll(again)
    local due, asked = false, false
    for _, unit in ipairs(NS.Compat.GroupUnits()) do
        local answer = ask(unit, again)
        due, asked = due or answer ~= nil, asked or answer == "asked"
    end
    if again then targetLooks = targetLooks + 1 else targetLooks = 0 end
    if targetLooks <= When.TARGET_LOOKS then
        local answer = ask("target", again)
        due, asked = due or answer == "asked" or answer == "later", asked or answer == "asked"
    end
    return due, asked
end

local function mayAsk()
    return not NS.IsStoodDown() and Inspect.IsAuto() and not NS.Compat.InCombatLockdown()
end

local look

-- Look again LOOK_EVERY seconds from now, or when a look already due comes first.
local function lookSoon()
    wait = When.LOOK_EVERY
    look()
end

local function runLook()
    lookTimer, lookAt = nil, nil
    if not mayAsk() then return end
    looks = looks + 1
    local due, asked = askAll(true)
    if not due then return end
    wait = asked and When.LOOK_EVERY or math.min(wait * 2, When.LOOK_MAX)
    look()
end

look = function()
    local at = Inspect.now() + wait
    if lookTimer then
        if lookAt <= at then return end
        addon:CancelTimer(lookTimer)
    end
    lookAt, lookTimer = at, addon:ScheduleTimer(runLook, wait)
end

-- One pass over the group and the target, SOON.
local function askSoon()
    if passTimer or NS.IsStoodDown() then return end
    passTimer = addon:ScheduleTimer(function()
        passTimer = nil
        if mayAsk() and askAll(false) then lookSoon() end
    end, When.SOON)
end

-- ── the events (NS.FEATURE_EVENTS rows; methods of NS.addon) ─────────────────────────────────

addon.OnInspectTarget = function()
    if NS.IsStoodDown() then return end
    targetLooks = 0
    local answer = ask("target", false)
    if answer == "asked" or answer == "later" then lookSoon() end
end

addon.OnInspectRoster = function()
    if not NS.IsStoodDown() then Inspect.OnRoster() end
    askSoon()
end
addon.OnInspectSoon = askSoon
addon.OnInspectAfterCombat = askSoon

-- ENCOUNTER_END: encounterID, name, difficultyID, groupSize, success.
addon.OnInspectEncounter = function(_, _, _, _, _, _, success)
    if not NS.Compat.IsSecret(success) and success == 1 then askSoon() end
end

-- The other side of a trade is the unit "npc" while the window is open (Blizzard's TradeFrame).
addon.OnInspectTrade = function() Inspect.Request("npc", false) end

-- DUEL_REQUESTED, DUEL_TO_THE_DEATH_REQUESTED: the challenger's name, whom one of the units in sight may hold.
addon.OnInspectDuel = function(_, _, name)
    local unit = not NS.IsStoodDown() and Inspect.UnitNamed(name)
    if unit then Inspect.Request(unit, false) end
end

local EV = NS.FEATURE_EVENTS
EV[#EV + 1] = { "PLAYER_TARGET_CHANGED", "OnInspectTarget" }
EV[#EV + 1] = { "GROUP_ROSTER_UPDATE", "OnInspectRoster" }
EV[#EV + 1] = { "PLAYER_REGEN_ENABLED", "OnInspectAfterCombat" }
EV[#EV + 1] = { "ENCOUNTER_END", "OnInspectEncounter" }
for _, event in ipairs({ "READY_CHECK", "BOSS_KILL", "LFG_COMPLETION_REWARD", "CHALLENGE_MODE_COMPLETED",
    "PVP_MATCH_COMPLETE" }) do
    EV[#EV + 1] = { event, "OnInspectSoon" }
end
EV[#EV + 1] = { "TRADE_SHOW", "OnInspectTrade" }
EV[#EV + 1] = { "DUEL_REQUESTED", "OnInspectDuel" }
EV[#EV + 1] = { "DUEL_TO_THE_DEATH_REQUESTED", "OnInspectDuel" }
