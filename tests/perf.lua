-- tests/perf.lua — offline perf scenarios (performance-§9) and the frame-budget checks
-- (performance-§13). OUTSIDE the green gate: timings are for orientation within one run, never
-- across machines. Run: lua tests/perf.lua [--out path.json] [--label text] (either client profile).

local Loader     = dofile("tests/_kit/loader.lua")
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
-- the same commit, and the commit says why.
local api = PB.countCalls(mocks)
local B = PB.new{ counters = { api = api.count } }
B:open("windowOpen", function() NS.Window.Show() end, { ceilings = { bytes = 261300, api = 80 } })
B:repaint("windowRepaint", function() NS.Window.Render() end, { iters = 50, ceilings = { bytes = 100, api = 1 } })
B:transition("windowFold", function() NS.Window.ToggleFold() end, { iters = 50, ceilings = { bytes = 1600, api = 3 } })
B:transition("testModeToggle", function() NS.ToggleTestMode() end, { iters = 50, ceilings = { bytes = 700, api = 2 } })
B:frame("reportDiagnostics", function() NS.DebugLog:BuildDiagnostics() end, { iters = 20, ceilings = { bytes = 64600, api = 6 } })
if NS.IsTestMode() then NS.ToggleTestMode() end
if NS.Window.IsFolded() then NS.Window.ToggleFold() end
local budgetsOver = B:finish(true)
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
