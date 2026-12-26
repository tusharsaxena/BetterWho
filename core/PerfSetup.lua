local addonName, NS = ...
-- core/PerfSetup.lua — NS.Perf from LibKa0s-Perf-1.0 (performance): the declared buckets, the
-- capture ring BetterWhoPerfDB, and the `perf` verb's act. No `decorate` hook: the library draws
-- the panel's close control from addonName.
--
-- LOAD-BEARING: before any module that takes `local Perf = NS.Perf` as a load-time upvalue
-- (modules/Window.lua, with NS.PerfParent beside it).
--
-- OBSERVED PARENTS (performance-§3). NS.PerfParent.key is the open Shape A bracket's key, set only
-- when that bracket took a stamp and cleared to false on the same exit. A table field rather than an
-- upvalue, so every reader shares one table read.

NS.PerfParent = { key = false }

local lib = LibStub and LibStub("LibKa0s-Perf-1.0", true)
if not lib then
    NS.Perf = {
        on        = false,
        suspended = false,
        Note      = function() end,
        OnCommand = function()
            return { NS.L["%s, so performance measurement is unavailable."]:format(NS.LIBKA0S_MISSING) }
        end,
    }
    return
end

NS.Perf = lib:New({
    name      = addonName,
    addonName = addonName,
    title     = NS.Constants.BRAND_SHORT,   -- the perf window's title: the bare addon name
    -- /bwho, never the claimed /bw: /bwho is registered on every install (settings/Slash.lua's
    -- ClaimBW), so the perf panel's commands always work as printed.
    slash     = "/bwho",
    version   = NS.version,
    sv        = addonName .. "PerfDB",
    -- Declared in report order. Each is reached by a real bracket (tests/test_perf.lua):
    buckets = {
        { key = "windowRender" },   -- modules/Window.lua Refresh, one repaint of the window
        { key = "unitTip" },        -- modules/UnitTip.lua's block (its Guard), one fill of a unit tooltip
    },
    -- The stand-down latch: a capture holds `perf`, which is the same teardown as `disabled`.
    lifecycle = NS.Lifecycle,
    log = function(line)
        if NS.DebugLog and NS.DebugLog.Add then NS.DebugLog:Add("Perf", line) else NS.Print(line) end
    end,
    print   = function(line) NS.Print(line) end,
    showLog = function()
        if NS.DebugLog and NS.DebugLog.Show and not NS.DebugLog:IsShown() then NS.DebugLog:Show() end
    end,
})
