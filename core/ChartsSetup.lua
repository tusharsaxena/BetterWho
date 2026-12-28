local addonName, NS = ...
-- core/ChartsSetup.lua — NS.Charts from LibKa0s-Charts-1.0, and NS.ChartsHost(), the Insights tab's
-- host table for that major (BW-INS, spec §7). modules/InsightsTab.lua draws its tiles, its bar
-- sections and its heatmap (the context's renderHeatmap, LibKa0s#169) through both.
--
-- A seam, nothing else (library-stack-§7): one file leases the major. The skin owner is this addon's
-- folder, the owner core/SkinSetup.lua registers, so the colors, faces, panels and bar textures come
-- from the skin in force, and the context reskins itself on the owner's OnLooksChanged; its
-- `onReskin` marks the tab for a fresh layout, because a class bar's color is the host's, read when
-- the row is bound. NS.Pool is the pool. A mark's tooltip opens beside the Better Who window.
--
-- DEGRADED (the library absent): NS.Charts is nil and there is no drawing stub (anti-pattern #73).
-- The Insights tab keeps its filter bar and its footer and says the charts are unavailable.

--- The major, or nil without the library.
NS.Charts = LibStub and LibStub("LibKa0s-Charts-1.0", true)

--- The host table for the Insights tab's chart context (Charts:New's `host`).
--- @return table
function NS.ChartsHost()
    return {
        owner = addonName,
        pool = NS.Pool,
        group = function() return NS.Window.Frame() end,
        -- a mark's lines, its title first, in the one style (core/Tip.lua)
        tip = function(owner, tip)
            local lines = {}
            for i = 2, #tip do lines[i - 1] = tip[i] end
            NS.Tip.Show(owner, lines, tip[1], nil, NS.Window.Frame())
        end,
        onReskin = function() if NS.InsightsTab then NS.InsightsTab.MarkLayout() end end,
    }
end
