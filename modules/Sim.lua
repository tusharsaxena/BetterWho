local addonName, NS = ...
-- modules/Sim.lua — the simulator's session host, on LibKa0s-Sim-1.0 (preview-mode, *The in-game
-- simulator*; the host contract H1-H10 is in libs/LibKa0s's docs/api/Sim/). Binds NS.SimSeam
-- (core/SimSetup.lua) to one session with Sim:New and publishes it as NS.Sim. Everything that is
-- Better Who's own lives on NS.SimHost, never on the library's instance.
--
-- SCAFFOLD. The scenario list is empty: the scenarios themselves (a /who reply arriving, a crowd
-- passing by, a group forming) are BW-TESTSIM's (the execution plan), filled into Host.SCENARIOS,
-- which Start reads at call time (Sim minor 2), so nothing here changes when they land.
--
-- THE THREE SURFACES (H7): the `sim` verb (settings/Slash.lua), the launcher's Sim mode entry and the
-- Master controls Sim mode checkbox, all through core/SimSetup.lua's one pair.
--
-- WHAT REFUSES A START (H1): stood down, test mode on, in combat, in an instance, in a group. The
-- library reads the refusal inside the seam's Live, so the live world answers, never a simulated one.
--
-- WHAT ENDS IT (H6): combat (core/BetterWho.lua addon:OnEnterCombat), the stand-down
-- (NS.SimStandDown), and /reload trivially: nothing is saved.

NS.SimHost = NS.SimHost or {}
local Host = NS.SimHost
local L = NS.L

-- The scenarios (BW-TESTSIM fills both). Read by the library at call time.
Host.SCENARIOS = { names = {}, defs = {} }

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

--- A session's preparation: nothing to build yet, so it is ready at once.
function Host.Prepare(_, _, _, ready) ready() end

--- One step's play: nothing to play yet.
function Host.Play() end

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
    deliver = function() return 0 end,   -- BW-TESTSIM routes the simulated events to the capture
    isStoodDown = function() return NS.IsStoodDown ~= nil and NS.IsStoodDown() end,
    scenarios = Host.SCENARIOS,
    prepare = function(...) return Host.Prepare(...) end,
    play = function(step) return Host.Play(step) end,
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
local wasActive = false
NS.Sim:AddListener(function(sim)
  local active = sim:IsActive()
  if active == wasActive then return end
  wasActive = active
  if NS.Window and NS.Window.RefreshStrips then NS.Window.RefreshStrips() end
  Host.RepaintSettings()
end)
