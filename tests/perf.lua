-- tests/perf.lua — offline perf scenarios (performance-§9) and the frame-budget checks
-- (performance-§13). OUTSIDE the green gate: timings are for orientation within one run, never
-- across machines. Run: lua tests/perf.lua [--out path.json] [--label text].

local Loader     = dofile("tests/_kit/loader.lua")
dofile("tests/client_pin.lua")(Loader)   -- Forever-only (clients-§9)
local PB         = dofile("tests/_kit/perf_budget.lua")
local buildMocks = dofile("tests/wow_mock.lua")
Loader.addonName = "BetterWho"

local opts = { out = nil, label = "offline" }
do
    local i = 1
    while arg and arg[i] do
        if arg[i] == "--out" then opts.out = arg[i + 1]; i = i + 2
        elseif arg[i] == "--label" then opts.label = arg[i + 1] or opts.label; i = i + 2
        else
            io.stderr:write("usage: lua tests/perf.lua [--out path] [--label text]\n")
            os.exit(2)
        end
    end
end

local mocks, NS = buildMocks(), {}
Loader.loadAll(Loader.libKa0sFiles(), NS, mocks)
Loader.loadAll(Loader.tocFiles("BetterWho.toc"), NS, mocks)
NS.addon:OnInitialize()
NS.db.profile.skin.pickerSeen = true
NS.addon:OnEnable()

-- THE FRAME BUDGETS (performance-§13), on the fresh state: the window's first open, a repaint, the
-- fold, test mode's start and end, and the diagnostics report. CEILINGS: the figures measured when
-- the scenarios were added (2026-12-24, both client profiles, the same figures each run) plus about
-- 2%, bytes rounded up to the next 100 and API calls up. A figure that has to grow moves its row in
-- the same commit, and the commit says why. Re-pinned 2026-12-25 (BW-PERF): the window grew its five
-- tabs and the card in M3 to M5 (windowOpen 835974 / 904134 bytes and 297 / 282 calls, Retail / WoW
-- Forever), the repaint and the fold their tab paint (1720, 2991), and test mode now lays the sample
-- world over the store (960973 / 883603 bytes, 694 calls); the larger plus about 2%.
-- All five re-pinned 2026-12-26 (the UX redesign and the second feedback round), the larger client plus
-- about 2%. windowOpen: 81 frames where there were 51, the start page's two tables with their headers and
-- bands, more results columns and the Clear button (1312092 / 1370540 bytes, 444 / 436 calls, most of them
-- the skin's GetLocale for each new text). windowRepaint: those tables painted (1840); windowFold fell to 2542,
-- a paint building the runner's state once. testModeToggle: 65 sample people and 239 sightings where there
-- were 45 and 162, with titles, ranks, talents and PvP figures (1514257 / 1481436 bytes, 1043 calls).
-- testModeToggle re-pinned again 2026-12-26: the sample world has statistics, every talent's rank over four
-- classes' layouts, and places on the loot (2150047 / 1834178 bytes, 1389 / 1146 calls). That is the session's first
-- start, which makes the layouts, the ranks and the statistics; the ones after it take them as they are, for
-- about 1.3 MB. Re-pinned again the same day (feedback 3): contacts in the loot's place (2244505 on Retail, no call more).
-- Re-pinned 2026-12-27 (feedback 5): sample people for each color of the item level, with gaps in their gear and enchants
-- (2313176 / 2165631 bytes, 1447 / 1206 calls).
-- reportDiagnostics: the nearby inspects and statistics lines (68176 / 68187).
-- windowRepaint and windowFold re-pinned 2026-12-27 (feedback 4): NS.WhoRunner.State() passed 16 fields with the
-- wait, the guild list and the missing parts, and Lua then makes its table 640 bytes larger (2480 and 3184).
-- windowOpen re-pinned 2026-12-27 (feedback 6, every piece of data has a tooltip): a hover over each footer line, each table's
-- count and the search's bar, and each filter choice's words (1370277 / 1428725 bytes, 448 / 440 calls). A repaint is as it was.
local api = PB.countCalls(mocks)
local B = PB.new{ counters = { api = api.count } }
B:open("windowOpen", function() NS.Window.Show() end, { ceilings = { bytes = 1457300, api = 457 } })
B:repaint("windowRepaint", function() NS.Window.Render() end, { iters = 50, ceilings = { bytes = 2600, api = 1 } })
B:transition("windowFold", function() NS.Window.ToggleFold() end, { iters = 50, ceilings = { bytes = 3300, api = 3 } })
B:transition("testModeToggle", function() NS.ToggleTestMode() end, { iters = 50, ceilings = { bytes = 2359500, api = 1476 } })
-- reportDiagnostics: re-pinned 2026-12-26 for the party summary's and the tooltip's lines (measured 70,457).
-- Re-pinned 2026-12-28 for the search's, the typed /who's and the reads' lines (DC-21; measured 75,815 bytes and 7 calls, the
-- seventh the clock NS.WhoHook.State() reads). Re-pinned again at the LibKa0s v1.148.0 re-vendor (RV-BW): the header names
-- the library's six new files (measured 80,020 bytes). Re-pinned 2026-12-31 for the lines on your own character and on the
-- history's size (docs/debug-coverage/2026-12-30, DC-3 and DC-8; measured 82,163 bytes, no call more).
B:frame("reportDiagnostics", function() NS.DebugLog:BuildDiagnostics() end, { iters = 20, ceilings = { bytes = 83000, api = 8 } })
-- unitTipHover: one fill of the unit tooltip of a player whose lines are kept (modules/UnitTip.lua), which the
-- client asks for several times a second. No line is made again: a figure that grows is a table or a text made at
-- every fill. The tooltip stands in for the client's and allocates nothing. Measured 2026-12-26: 640 bytes and 13 calls on
-- both clients, the library's reads of each line's color, plus a little.
do
    local tip = { NumLines = function() return 3 end, GetName = function() return nil end }
    for _, name in ipairs({ "AddLine", "AddDoubleLine", "HookScript" }) do tip[name] = function() end end
    local key, data = NS.Store.Key("Sampletip", "Samplerealm"), { guid = "Player-0-0000TIP" }
    NS.Store.Record({ name = "Sampletip", realm = "Samplerealm", guid = data.guid, class = "WARRIOR", zone = "Westfall",
        source = "target", t = os.time() - 3 * 86400 })
    NS.Store.SetRating(key, 4)
    NS.Store.SetNote(key, "Steady tank.")
    assert(NS.UnitTip.OnUnit(tip, data), "the sample person has a block")
    local clear = mocks.LibStub("LibKa0s-TooltipBlock-1.0").__clearTip
    -- The figure is the worst of the 500, so the clock is held: a minute passing or the machine's clock set back
    -- mid-run makes the lines again, once, which is not a repeat hover.
    local now, held = NS.CardData.now, NS.CardData.now()
    NS.CardData.now = function() return held end
    NS.UnitTip.ApplySettings()
    local function hover() clear(tip); NS.UnitTip.OnUnit(tip, data) end
    -- Five first that no figure counts, a full collection between: the library's tables reach their steady size, and Lua's
    -- call stack the depth it has under the check's own calls (its one growth is 2,112 bytes, and no hover's).
    PB.new{ print = function() end }:frame("unitTipHover warm-up", hover, { iters = 5 })
    B:frame("unitTipHover", hover, { iters = 500, ceilings = { bytes = 700, api = 15 } })
    -- unitTipHoverFull: the same hover with every line there is on, of someone inspected with statistics, groups and a past.
    -- No byte more than the short one (640), so nothing is made for a line. The calls grow with the lines drawn, three or
    -- four a line, the library's reads of its colors: 69 for 20 lines (measured 2026-12-27), plus a little.
    local TD, tooltip = NS.TestData, NS.db.profile.tooltip
    local sampled = TD.People(8)[5]
    local who = { name = "Sampletip", realm = "Samplerealm", guid = data.guid, class = "WARRIOR", level = 60 }
    NS.Store.OpenGroup(who, held - 7200, { zone = "Westfall" })
    NS.Store.CloseGroup(key, held - 3600)
    NS.Store.SetInspect(who, { t = held, ilvl = 61, items = {}, slots = { [1] = "empty" }, pvp = TD.Figures(sampled).pvp })
    NS.Store.SetStatistics(who, { t = held, rev = NS.STATISTICS_REV, values = TD.Statistics(sampled) })
    for _, line in ipairs(NS.TipLines.CATALOG) do tooltip.when[line.id] = "always" end
    NS.UnitTip.ApplySettings()
    local fullLines = 0
    tip.AddLine = function() fullLines = fullLines + 1 end
    tip.AddDoubleLine = tip.AddLine
    hover()
    print(("unitTipHoverFull: %d lines"):format(fullLines))
    tip.AddLine, tip.AddDoubleLine = function() end, function() end
    PB.new{ print = function() end }:frame("unitTipHoverFull warm-up", hover, { iters = 5 })
    B:frame("unitTipHoverFull", hover, { iters = 500, ceilings = { bytes = 700, api = 75 } })
    for _, line in ipairs(NS.TipLines.CATALOG) do tooltip.when[line.id] = nil end
    NS.UnitTip.ApplySettings()
    NS.CardData.now = now
end
if NS.IsTestMode() then NS.ToggleTestMode() end
if NS.Window.IsFolded() then NS.Window.ToggleFold() end

-- THE 150K SCENARIOS (BW-PERF): tests/perf_bigdata.lua, on the same budget run.
local checksFailed = 0
local function check(name, ok, detail)
    print(("%s  %s%s"):format(ok and "PASS" or "FAIL", name, detail and ("  (" .. detail .. ")") or ""))
    if not ok then checksFailed = checksFailed + 1 end
end
print("")
local Big = dofile("tests/perf_bigdata.lua")
Big.Run{ NS = NS, mocks = mocks, B = B, Loader = Loader, buildMocks = buildMocks,
    check = check }

-- THE OTHER WINDOWS, a person's card, a simulation's start and the settings bodies the addon draws itself:
-- tests/perf_windows.lua, on an instance of its own, on the same budget run.
print("")
dofile("tests/perf_windows.lua").Run{ B = B, PB = PB, Loader = Loader, buildMocks = buildMocks, settle = Big.Settle }
local budgetsOver = B:finish(true) + checksFailed
print("")

-- api/iter: calls of the client's global functions (and C_* members) per iteration, through the
-- budget checks' own counter (PB.countCalls, still wrapping the mock). Frame methods are not counted.
local function measure(name, iters, fn)
    collectgarbage("collect")
    local kb0, t0, c0 = collectgarbage("count"), os.clock(), api.count()
    for _ = 1, iters do fn() end
    local ms = (os.clock() - t0) * 1000 / iters
    local bytes = math.max(0, (collectgarbage("count") - kb0) * 1024 / iters)
    return { name = name, iters = iters, ms = ms, api = (api.count() - c0) / iters, bytes = bytes }
end

NS.Window.Show()
local rows = {
    -- The window's repaint with capture off: the gated bracket must cost one boolean test.
    measure("windowRenderOff", 1000, function() NS.Perf.on = false; NS.Window.Render() end),
    -- The same pass with capture on: the bracket's clock reads and note.
    measure("windowRenderOn", 1000, function() NS.Perf.on = true; NS.Window.Render() end),
    -- A settings read through the seam, the shape every per-pass read takes.
    measure("settingsRead", 10000, function() return NS.GetSetting("scale") end),
}
NS.Perf.on = false

print(("Ka0s Better Who — offline perf  (v%s, label '%s')"):format(NS.Version(), opts.label))
print("")
print(("%-22s %8s %12s %12s %12s"):format("scenario", "iters", "ms/iter", "api/iter", "bytes/iter"))
for _, r in ipairs(rows) do
    print(("%-22s %8d %12.5f %12.1f %12.1f"):format(r.name, r.iters, r.ms, r.api, r.bytes))
end
print("")
print("timings are for orientation only — compare scenarios within a run, never across machines")

if opts.out then
    local parts = {}
    for i, r in ipairs(rows) do
        parts[i] = ('{"scenario":"%s","iters":%d,"msPerIter":%.6f,"apiPerIter":%.1f,"bytesPerIter":%.1f}')
            :format(r.name, r.iters, r.ms, r.api, r.bytes)
    end
    local f = assert(io.open(opts.out, "w"))
    f:write('{"label":"' .. opts.label .. '","scenarios":[' .. table.concat(parts, ",") .. "]}\n")
    f:close()
end

if budgetsOver > 0 then
    io.stderr:write(("perf: %d frame-budget checks over\n"):format(budgetsOver))
    os.exit(1)
end
