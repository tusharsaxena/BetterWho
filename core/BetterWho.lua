local addonName, NS = ...
-- core/BetterWho.lua — AceAddon registration (NS promoted to the addon object), the lifecycle
-- callbacks, the stand-down / stand-up pair and test mode.
--
-- LOAD-BEARING: NewAddon(NS, ...) stamps AceConsole's :Print over NS.Print at FILE SCOPE, so this
-- follows core/CoreSetup.lua and reclaims the printer straight after.

local addon = LibStub("AceAddon-3.0"):NewAddon(NS, addonName, "AceEvent-3.0", "AceTimer-3.0", "AceConsole-3.0")
NS.addon = addon
NS.Print = NS.Util.print   -- the reclaim: the same object every settings file captured (architecture-§2)

-- ---------------------------------------------------------------------------------------------
-- The game events, declared once. Every module appends its rows `{ event, method }` (a method of
-- NS.addon) and its teardown and rebuild steps (NS.STAND_DOWN / NS.STAND_UP) at file load, so
-- OnEnable and every stand-up register exactly the same list and the stand-down takes exactly that
-- list down (slash-commands-§7). AceEvent keeps one handler per event per object, so an event two
-- modules declare is registered once, on the dispatcher, which calls every declared handler in row
-- order, each under pcall: one that raises costs only itself, and the first error is raised once
-- the loop is done.
-- ---------------------------------------------------------------------------------------------
NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_DISABLED", "OnEnterCombat" }
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_UP   = NS.STAND_UP or {}

local sharedHandlers = {}

--- The declared events, each once, in the order of their first row, with their handlers.
--- @return table names, table byEvent
function NS.FeatureEvents()
    local names, by = {}, {}
    for _, row in ipairs(NS.FEATURE_EVENTS) do
        local list = by[row[1]]
        if not list then
            list = {}
            by[row[1]] = list
            names[#names + 1] = row[1]
        end
        list[#list + 1] = row[2]
    end
    return names, by
end

function addon:OnSharedFeatureEvent(event, ...)
    local first
    for _, method in ipairs(sharedHandlers[event] or {}) do
        local ok, err = pcall(self[method], self, event, ...)
        if not ok then
            NS.Debug("Init", "%s: %s raised: %s", event, method, err)
            if first == nil then first = err end
        end
    end
    if first ~= nil then error(first, 0) end
end

--- Run every step of a stand-down or stand-up list. A step that raises is logged and the rest
--- still run, so one broken step cannot strand the addon half torn down; the first error
--- is answered for the caller to re-raise once its own remaining work is done.
local function runAll(list)
    local first
    for i, fn in ipairs(list) do
        local ok, err = pcall(fn)
        if not ok then
            NS.Debug("Init", "step %d raised: %s", i, err)
            if first == nil then first = err end
        end
    end
    return first
end

-- ---------------------------------------------------------------------------------------------
-- Test mode (preview-mode): session-only, on until turned off, ended by combat. Three surfaces,
-- one handler: the `test` verb, the launcher's Test mode entry and the Master-controls checkbox.
-- On, the Better Who window shows with its sample content under the test strip; off, the window
-- goes back to how the player left it. Nothing is stored. The sample content is modules/TestData.lua's,
-- laid over the store on and taken away off (by the switch, combat or the stand-down).
-- ---------------------------------------------------------------------------------------------

function NS.IsTestMode() return NS.State.testMode == true end

local openedForTest = false   -- test mode put the window up, so turning it off takes it down

-- The sample world follows the mode (modules/TestData.lua): laid over the store before the window
-- shows, taken away before it goes.
local function sampleWorld(on)
    local TD = NS.TestData
    if not TD then return end
    if on then TD.Enter() else TD.Exit() end
end

local function announceTestMode(on)
    if NS.bus and NS.MSG then NS.bus:SendMessage(NS.MSG.TEST_MODE_CHANGED, on) end
    if NS.Helpers and NS.Helpers.RefreshScalars then NS.Helpers.RefreshScalars() end
end

--- Flip test mode. Refuses while stood down (the one refusal helper) and refuses to START in
--- combat or while a simulation runs (Sim host contract H5), printed once, before anything flips,
--- so the verb, the launcher entry and the Master-controls box refuse alike and the box re-reads
--- unticked (preview-mode). Answers the new state.
function NS.ToggleTestMode()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return NS.IsTestMode() end
    if not NS.IsTestMode() and NS.Compat.InCombatLockdown() then
        NS.Print(NS.L["Test mode cannot start in combat."])
        NS.Debug("Test", "start refused (in combat)")
        return false
    end
    if not NS.IsTestMode() and NS.Sim and NS.Sim:IsActive() then
        NS.Print(NS.L["Test mode cannot start while a simulation runs."])
        NS.Debug("Test", "start refused (a simulation runs)")
        return false
    end
    NS.State.testMode = not NS.IsTestMode()
    NS.Debug("Test", "test mode %s", NS.State.testMode and "on" or "off")
    sampleWorld(NS.State.testMode)
    if NS.State.testMode then
        openedForTest = not NS.Window.IsShown()
        if openedForTest then NS.Window.Show() end
    elseif openedForTest then
        openedForTest = false
        NS.Window.Hide()
    end
    announceTestMode(NS.State.testMode)
    return NS.State.testMode
end

--- Combat ends test mode (preview-mode) and a running simulation (Sim host contract H6).
function addon:OnEnterCombat()
    local sim = NS.Sim
    if sim and sim:IsActive() then sim:Stop("combat") end
    if not NS.IsTestMode() then return end
    NS.State.testMode = false
    NS.Debug("Test", "test mode ended by combat")
    sampleWorld(false)
    if openedForTest then
        openedForTest = false
        NS.Window.Hide()
    end
    announceTestMode(false)
end

-- ---------------------------------------------------------------------------------------------
-- Runtime registrations, and the teardown the stand-down latch drives (slash-commands-§7).
-- ---------------------------------------------------------------------------------------------

--- Every game-event registration the running addon holds, made from CURRENT state.
function NS.RegisterRuntime()
    local names, by = NS.FeatureEvents()
    sharedHandlers = by
    for _, event in ipairs(names) do
        local list = by[event]
        local method = #list == 1 and list[1] or "OnSharedFeatureEvent"
        NS.SafeRegisterEvent(addon, event, method, NS.rejectedEvents)
    end
end

--- Disabled means not running: frames hidden, every event and message unregistered, every timer
--- canceled. The latch logs the edge; nothing here logs one of its own.
function NS.StandDown()
    NS.State.testMode = false
    openedForTest = false
    sampleWorld(false)
    local first = runAll(NS.STAND_DOWN)
    NS.Window.StandDown()
    if NS.SimStandDown then NS.SimStandDown() end
    NS.HideSkinPicker()
    addon:UnregisterAllEvents()
    addon:CancelAllTimers()
    NS.BusStandDown()
    if first ~= nil then error(first, 0) end
end

--- Rebuild from current state.
function NS.StandUp()
    NS.BusStandUp()
    NS.RegisterRuntime()
    local first = runAll(NS.STAND_UP)
    NS.Window.ApplySettings()
    if first ~= nil then error(first, 0) end
end

-- ---------------------------------------------------------------------------------------------
-- Profiles: a switch, copy or reset re-reads everything from the new profile.
-- ---------------------------------------------------------------------------------------------

local function reloadProfile()
    NS.HideSkinPicker()
    NS:RunMigrations()
    NS.SyncEnabledHold()
    NS.ApplySkinChoice()
    NS.ApplyDisplay(true)       -- the new profile's scale and opacity, on whatever is open (settings/General.lua)
    NS.WhoHook.Sync()           -- the new profile's *Replace /who output* (modules/WhoHook.lua)
    NS.Hooks.Sync()             -- the new profile's applicant button (modules/Hooks.lua)
    NS.PageRows.ApplyCache()    -- the new profile's cached settings (settings/PageRows.lua, options-ui-§29)
    NS.HistoryView.ForgetLive() -- each tab reopens on the new profile's saved view (modules/HistoryView.lua)
    -- under a view switch (LibKa0s#160): a shown page re-shows its kept body and runs its refreshers
    local H = NS.Helpers
    if H and H.DropSaveDrafts then H.DropSaveDrafts() end   -- what was typed for the old profile (options-ui-§36)
    if H and H.RefreshAllPanels then
        if H.ViewSwitch then H.ViewSwitch(nil, H.RefreshAllPanels) else H.RefreshAllPanels() end
    end
    NS.MaybeShowSkinPicker()
end

function addon:OnInitialize()
    NS:InitDB()
    NS:RunMigrations()          -- before anything reads NS.db.profile (savedvariables-§1)
    NS.Store.Warm()             -- the history's key roster, built on the loading screen (modules/Store.lua)
    NS.RegisterFadeConfig()     -- the General > Window tab drives every fade (core/WidgetsSetup.lua)
    NS.PageRows.ApplyCache()    -- the feature pages' cached settings (settings/PageRows.lua)
    local db = NS.db
    db.RegisterCallback(addon, "OnProfileChanged", function(_, _, key)
        NS.Debug("Set", "switched to profile '%s'", key)
        reloadProfile()
    end)
    db.RegisterCallback(addon, "OnProfileCopied", function(_, _, source)
        NS.Debug("Set", "copied profile '%s' into '%s'", source, db:GetCurrentProfile())
        reloadProfile()
    end)
    db.RegisterCallback(addon, "OnProfileReset", function()
        NS.Debug("Set", "reset profile '%s' to defaults", db:GetCurrentProfile())
        reloadProfile()
    end)
    -- A logout or /reload with a shorter retention still being asked about counts as No. AceDB's own event, not a
    -- PLAYER_LOGOUT row: it comes before the save while the addon is disabled too, with no event of ours registered.
    db.RegisterCallback(addon, "OnDatabaseShutdown", function() NS.PageRows.DeclineOpen() end)
    NS.ApplySkinChoice()
    NS.RegisterSlash()
    NS.CreateOptionsPanel()     -- eager category, lazy body (options-ui-§1, §5)
end

function addon:OnEnable()
    local stepError
    -- /bw is claimed here, at PLAYER_LOGIN, once every addon's file load has run: only now can the
    -- claim check see whether another addon (BigWigs) registered it first (settings/Slash.lua).
    NS.ClaimBW()
    NS.Launcher:Register()
    NS.SyncEnabledHold()
    if not NS.IsStoodDown() then
        NS.RegisterRuntime()
        stepError = runAll(NS.STAND_UP)
    end
    NS.Window.ApplySettings()
    NS.MaybeShowSkinPicker()
    if stepError ~= nil then error(stepError, 0) end
end
