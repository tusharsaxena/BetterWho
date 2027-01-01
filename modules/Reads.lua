local _, NS = ...
-- modules/Reads.lua: NS.Reads, what the window's tabs read a large history through: a stepped read over
-- LibKa0s-Stepper-1.0 (New), a read made of stages (Chain), and whether the player is in a fight (InFight).
--
-- A READ IS STEPPED BY THE LIBRARY (performance-§13): one step a frame, never in the frame that asked, no
-- step in a fight, and nothing left armed at the stand-down. A small history (FitsOneStep), or the members of one
-- small guild, the tab reads at once instead, in a fight too; what its one step leaves over (many sightings each, a
-- slow machine) is stepped on through the fight, so a small history never waits (Held).
--
-- IN A FIGHT a large read waits for the end. A tab with rows in hand keeps them and starts no re-read; one
-- without says that it waits (WaitText). Both edges of the fight repaint an open window, which is how the
-- words change. Work on rows already in hand (the Search tab's sort, groups and folds) takes `combat = "run"`: it
-- reads no history, and the player just asked for it.
--
-- OFF SCREEN nothing is read. FollowPane stops a read when its tab goes off screen and goes on, from where it
-- stopped, when it is back. The job in hand is the tab's own, so nothing already read is lost.
--
-- WITHOUT THE LIBRARY a read runs to its end at once: there is nothing here to step it with.
--
-- LOAD ORDER. After core/BetterWho.lua (NS.addon, NS.FEATURE_EVENTS, NS.STAND_UP, NS.STAND_DOWN),
-- core/LifecycleSetup.lua (NS.Lifecycle) and modules/Store.lua (NS.Store), and before the three tabs,
-- which make their reads at FILE SCOPE.

NS.Reads = NS.Reads or {}
local R = NS.Reads
local L = NS.L

local Lib = LibStub and LibStub("LibKa0s-Stepper-1.0", true)
local fight = false   -- between the two edges of a fight (setFight)
local all = {}        -- every read made, for the stand-down

--- Whether the player is in a fight, so a large read waits.
--- @return boolean
function R.InFight() return fight end

--- Whether work over `n` people is small enough for one step, and so is done at once.
--- @param n number|nil
--- @return boolean
function R.FitsOneStep(n) return (n or 0) <= NS.Store.CHUNK_PEOPLE end

--- Whether a fight holds the reads of the whole history: it is on, and the history is not a small one.
--- @return boolean
function R.Held() return fight and not R.FitsOneStep((NS.Store.RosterStats())) end

--- Whether an export's own read, a step at a time with its parts in `st`, still reads the world it started
--- in (NS.Store.World: the player's own history, or the samples of test mode or a simulation). The first call
--- notes it. Once it does not, what is in `st` is of the other world and under its strip: refuse the export.
--- @param st table
--- @return boolean same, string|nil why
function R.SameWorld(st)
    st.world = st.world or NS.Store.World()
    if st.world == NS.Store.World() then return true end
    NS.Debug("UI", "export refused: test mode or a simulation came or went under it")
    return false, L["The rows changed while this export was being made. Export again."]
end

--- One debug line for a read that landed, the first for its filters (`stamp`): the timed re-reads behind an open
--- view say nothing. `state` is the tab's own, which keeps the filters told of.
function R.Trace(state, stamp, ...)
    if not NS.State.debug or state.told == stamp then return end
    state.told = stamp
    NS.Debug("Reads", ...)
end

--- What a pane with no rows yet says: that it reads, or in a fight that it waits (`paused`, the tab's words).
--- @param paused string|nil
--- @return string
function R.WaitText(paused)
    if R.Held() then return paused or L["Paused while you are in combat."] end
    return L["Reading your sightings..."]
end

--- Make a stepped read. `d`: { name; step = fn(budgetMs) -> done, one step of the tab's own job (a nil budget
--- runs it to its end); done = fn(now)|nil, once it is finished (`now`: inside Start, so inside a paint);
--- combat = "run"|nil, to step in a fight whatever the history's size }. Start arms the first step for the next frame, or goes on
--- after a Cancel; Cancel stops it and keeps the job.
--- @param d table
--- @return table { Start, Cancel, IsRunning }
function R.New(d)
    local read, waits, runs = {}, nil, nil
    local function finished(now) if d.done then d.done(now) end end
    local function stepper(name, combat)
        return Lib:New({
            name = "BetterWho." .. name, budget = NS.Store.CHUNK_MS, combat = combat, lifecycle = NS.Lifecycle,
            step = function() return d.step(NS.Store.CHUNK_MS) end,
            onDone = function() finished(false) end,
            debug = function(tag, message) NS.Debug(tag, "%s", message) end,
        })
    end
    if Lib then
        runs = stepper(d.name .. ".small", "run")
        waits = d.combat == "run" and runs or stepper(d.name, d.combat)
    end
    function read.Start()
        if NS.IsStoodDown() then return end
        local st = R.FitsOneStep((NS.Store.RosterStats())) and runs or waits
        if st and st:Start() then return end
        d.step(nil)
        finished(true)
    end
    function read.Cancel()
        if not Lib then return end
        waits:Cancel()
        runs:Cancel()
    end
    function read.IsRunning() return Lib ~= nil and (waits:IsRunning() or runs:IsRunning()) end
    all[#all + 1] = read
    return read
end

--- Stop `stop` when `pane` goes off screen, and call `resume` when it is back on (the client hides and shows it
--- with its window, with a tab switch and with the whole interface).
--- @param pane table
--- @param stop function
--- @param resume function
function R.FollowPane(pane, stop, resume)
    pane:HookScript("OnHide", function() stop() end)
    pane:HookScript("OnShow", function() resume() end)
end

--- A job of stages run in turn: each stage is { name, make = fn(ctx) -> job } and its job's Result() lands in
--- ctx[name]; `land(ctx)` once the last is done. A stage that finishes leaves the rest of the step's budget to
--- the next.
--- @param kind string the job's `kind`
--- @param stages table[]
--- @param land function
--- @param ctx table|nil
--- @return table { kind, Step = fn(budgetMs) -> done }
function R.Chain(kind, stages, land, ctx)
    local Clock = NS.HistoryView.Clock
    local i, cur = 1, nil
    ctx = ctx or {}
    local job = { kind = kind }
    function job.Step(budgetMs)
        local start = Clock()
        while i <= #stages do
            if budgetMs and Clock() - start >= budgetMs then return false end
            cur = cur or stages[i].make(ctx)
            -- what is left once the stage is made (a gather's make snapshots the keys, BW-PERF)
            local left = budgetMs and math.max(0, budgetMs - (Clock() - start))
            if left == 0 then return false end
            if not cur.Step(left) then return false end
            ctx[stages[i].name], cur, i = cur.Result(), nil, i + 1
        end
        land(ctx)
        return true
    end
    return job
end

-- ── the fight ───────────────────────────────────────────────────────────────────────────────

local function setFight(on)
    if fight == on then return end
    fight = on
    if NS.State.debug then NS.Debug("Combat", "%s: large reads held=%s", on and "entered" or "left", R.Held()) end
    if NS.Window.IsShown() then NS.Window.Render() end
end

function NS.addon.OnReadsFight() setFight(true) end
function NS.addon.OnReadsFightOver() setFight(false) end
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_DISABLED", "OnReadsFight" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_ENABLED", "OnReadsFightOver" }

-- A /reload or a re-enable in the middle of a fight hears no first edge: the client is asked.
NS.STAND_UP[#NS.STAND_UP + 1] = function() fight = NS.Compat.InCombatLockdown() end
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    for _, read in ipairs(all) do read.Cancel() end
    fight = false
end
