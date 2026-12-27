local addonName, NS = ...
-- modules/Sim.lua — the simulator's session host, on LibKa0s-Sim-1.0 (preview-mode, *The in-game
-- simulator*; the host contract H1-H10 is in libs/LibKa0s's docs/api/Sim/). Binds NS.SimSeam
-- (core/SimSetup.lua) to one session with Sim:New and publishes it as NS.Sim. Everything that is
-- Better Who's own lives on NS.SimHost, never on the library's instance.
--
-- THE SCENARIOS (who, guild, world, group, party) and the world they play in are modules/SimScenario.lua's, filled
-- into Host.SCENARIOS, which Start reads at call time (Sim minor 2).
--
-- SAVED DATA STAYS UNTOUCHED (H4). Prepare attaches a fresh scratch root to the store
-- (NS.Store.Attach), so everything the session records (sightings, group entries, contacts, gear) lands
-- there; the stop attaches the real root again. The scratch starts empty (builder's call): the real
-- history is never copied, so a simulated person never meets a real one and a large history costs
-- the start nothing. The runner's search, the open group set and the inspect queue are cleared at
-- the start and again at the stop, so neither the real ones nor the simulated ones cross the line, and
-- the Search tab drops its filters and selected saved search and repaints (NS.SearchTab.WorldChanged).
-- Purge history… refuses while a session runs (settings/PageRows.lua, H5). A note being typed at either
-- edge is saved first, into the history it was typed over, and a card left on a simulated person closes, one
-- forgotten during the session too (`touched`).
--
-- REAL INPUT DURING A SESSION. The seam answers every world read from the session's world, and a
-- unit the world does not hold answers nil, so a real nameplate or roster change mid-session records
-- nothing. modules/Contacts.lua takes only what the session fires. A real /who reply mid-session is read as the scripted reply. Nothing real is sent: every
-- outward member is guarded (core/SimSetup.lua).
--
-- THE THREE SURFACES (H7): the `sim` verb (settings/Slash.lua), the launcher's Sim mode entry and the
-- Master controls Sim mode checkbox, all through core/SimSetup.lua's one pair.
--
-- THE CLOCK. The group's (NS.Groups.now) and the /who runner's (NS.WhoRunner.UseClock) run `ahead` of the real one
-- by what the scenario let pass, so an hour in a dungeon takes no hour and a step never waits for the gap between
-- two /who. The stop gives the real ones back.
--
-- WHAT REFUSES A START (H1): stood down, test mode on, in combat, in an instance, in a group. The
-- library reads the refusal inside the seam's Live, so the live world answers, never a simulated one.
--
-- WHAT ENDS IT (H6): combat (core/BetterWho.lua addon:OnEnterCombat), the stand-down
-- (NS.SimStandDown), and /reload trivially: nothing is saved.

NS.SimHost = NS.SimHost or {}
local Host = NS.SimHost
local L = NS.L

-- The scenarios, filled by modules/SimScenario.lua (loaded before this file). Read at call time.
Host.SCENARIOS = Host.SCENARIOS or { names = {}, defs = {} }

--- The start's refusal line, or nil to allow it (H1).
--- @return string|nil
function Host.Refusal()
  local stood = NS.StoodDownRefusal()
  if stood then return stood end
  if NS.IsTestMode() then return L["The simulator cannot start while test mode is on."] end
  if NS.Compat.InCombatLockdown() then return L["The simulator cannot start in combat."] end
  if (NS.Compat.IsInInstance()) then return L["The simulator cannot start in an instance."] end
  if NS.Compat.IsInGroup() then return L["The simulator cannot start while you are in a group."] end
  return nil
end

-- Forget the runner's search, the open group set and the inspect queue (the start and the stop).
local function clearEngine()
    NS.WhoRunner.Clear()
    NS.Groups.Reset()
    NS.Inspect.Reset()
    NS.InspectStats.Reset()
end

local function storeChanged()
    if NS.bus and NS.MSG then NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, nil) end
    NS.SearchTab.WorldChanged()
end

-- { [key] = true }: everyone the store changed while the scratch root was attached, and so everyone a
-- session made up, the ones since forgotten included. On this file's own bus target (architecture-§4).
local touched
Host.__ev = NS.NewBusTarget()
if Host.__ev then
    Host.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, function(_, key)
        if touched and key ~= nil then touched[key] = true end
    end)
end

--- A session's preparation (the seam is already on): the scratch root attached, the world built from
--- the scenario's people, the engine cleared, the window shown, then ready at once.
--- @param session table
--- @param def table
function Host.Prepare(session, def, _, ready)
    local scratch = {}
    NS.CardView.SettleDrafts()
    NS.PartyRun.Stamp()   -- the real root's: a logout in the session stamps the scratch
    session.bwHome = NS.Store.Attach(scratch)
    session.bwAttached = true
    touched = {}
    session.bwScratch = scratch
    NS.Saved.AddDefaults(NS.Store.SavedSearches())   -- as every history has (modules/Saved.lua's THE DEFAULTS)
    local w = Host.NewWorld(def and def.people and def.people() or {})
    if def and def.fill then def.fill(w) end
    session.bwWorld = w
    session.bwNow = NS.Groups.now
    NS.Groups.now = function() return session.bwNow() + w.ahead end
    session.bwClock = NS.WhoRunner.UseClock({ now = function() return GetTime() + w.ahead end })
    clearEngine()
    storeChanged()
    if NS.Window and NS.Window.Show then NS.Window.Show() end
    ready()
end

--- One step's play: modules/SimScenario.lua's op for it. Answers the step's detail.
--- @param step table
function Host.Play(step)
    return Host.PlayStep(step)
end

--- Fire `event` at exactly the handlers the client's registration calls (H3): the NS.FEATURE_EVENTS
--- rows for it, in row order, each under pcall; an event the client rejected at registration runs
--- nothing. Answers how many handlers ran.
--- @param event string
--- @return number
function Host.Deliver(event, ...)
    for _, rejected in ipairs(NS.rejectedEvents or {}) do
        if rejected == event then return 0 end
    end
    local _, by = NS.FeatureEvents()
    local n, addon = 0, NS.addon
    for _, method in ipairs(by[event] or {}) do
        local fn = addon[method]
        if type(fn) == "function" then
            n = n + 1
            local ok, err = pcall(fn, addon, event, ...)
            if not ok then NS.Debug("Sim", "%s: %s raised: %s", tostring(event), tostring(method), NS.SafeToString(err)) end
        end
    end
    return n
end

--- The stop (the seam is off): the real root attached again, the engine cleared, the window re-read.
--- @param session table|nil
function Host.Cleanup(session)
    NS.UnitTip.HideSample()
    if session and session.bwAttached then
        NS.CardView.SettleDrafts()
        NS.Groups.now = session.bwNow
        NS.WhoRunner.UseClock(session.bwClock)
        NS.Store.Attach(session.bwHome)
        session.bwAttached = false
        local people, changed = session.bwScratch.people or {}, touched or {}
        touched = nil
        NS.Card.CloseSamples(function(key)
            return (people[key] ~= nil or changed[key] == true) and NS.Store.Person(key) == nil
        end)
    end
    clearEngine()
    storeChanged()
    NS.PartyRun.Settle()   -- a real group's summary that waited
end

--- The window the panel docks beside: the Better Who window while it is shown, else nil (it floats).
function Host.PanelAnchor()
  local f = NS.Window and NS.Window.Frame and NS.Window.Frame()
  if f and NS.FadeShown(f) then return f end
  return nil
end

--- An open settings page re-reads the Sim mode box (anti-pattern #112).
function Host.RepaintSettings()
  local H = NS.Helpers
  if H and H.RefreshScalars then H.RefreshScalars() end
end

-- The stop lines for the host's own reasons.
local STOP_TEXT = {
  combat    = L["Simulation stopped: you entered combat."],
  standDown = L["Simulation stopped: the addon stood down."],
}

-- The library's lines in this addon's words. STARTED makes the saved-data claim the library leaves to
-- its host (H4).
local LINES = {
  STARTED = L["Simulation started (%s): nothing here is saved."],
}

local Lib = LibStub and LibStub("LibKa0s-Sim-1.0", true)
if Lib then
  NS.Sim = Lib:New({
    name = addonName,
    seam = NS.SimSeam,
    slash = "/bwho sim",
    deliver = function(event, ...) return Host.Deliver(event, ...) end,
    isStoodDown = function() return NS.IsStoodDown ~= nil and NS.IsStoodDown() end,
    scenarios = Host.SCENARIOS,
    prepare = function(...) return Host.Prepare(...) end,
    play = function(step, session) return Host.Play(step, session) end,
    refusal = function(opts) return Host.Refusal(opts) end,
    stopText = STOP_TEXT,
    L = LINES,
    print = function(line) NS.Print(line) end,
    debug = function(_, fmt, ...) NS.Debug("Sim", fmt, ...) end,
    panel = {
      title = NS.Constants.BRAND_SHORT .. " - SIM",
      anchorTo = function() return Host.PanelAnchor() end,
      onShown = function() Host.RepaintSettings() end,
      check = NS.Icon and NS.Icon("confirm") or nil,
      -- Pinned while a session runs (Sim minor 8): the panel is the session's marker.
      close = "session",
    },
  })
end
-- Library absent: NS.Sim is core/SimSetup.lua's inert stub.

-- The window's sim strip and the Master controls box follow the session: a listener runs on every
-- transition, and only a change in IsActive repaints.
NS.Sim:OnStop(function(session) Host.Cleanup(session) end)

local wasActive = false
NS.Sim:AddListener(function(sim)
  local active = sim:IsActive()
  if active == wasActive then return end
  wasActive = active
  if NS.Window and NS.Window.RefreshStrips then NS.Window.RefreshStrips() end
  Host.RepaintSettings()
end)
