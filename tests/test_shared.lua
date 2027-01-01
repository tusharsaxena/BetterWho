-- tests/test_shared.lua: core/Shared.lua, the small helpers more than one module needs, and the start of the day
-- on the two days a year the clocks change.
local T = _G.BW_TEST
local NS = T.NS
local test, assertEqual = T.test, T.assertEqual
local Loader = dofile("tests/_kit/loader.lua")

-- ── the helpers ─────────────────────────────────────────────────────────────────────────────────

test("shared_trim: the blanks at both ends go, those inside stay, and nothing reads as an empty text", function()
    -- red under: NS.Shared.Trim answering gsub's count too, or raising on nil
    assertEqual(select("#", NS.Shared.Trim(" a ")), 1, "one answer")
    assertEqual(NS.Shared.Trim(" \t The  Barrens \n"), "The  Barrens")
    assertEqual(NS.Shared.Trim(nil), "")
    assertEqual(NS.Shared.Trim("   "), "")
    assertEqual(NS.Shared.Trim(60), "60")
end)

test("shared_bar_inset: the scroll bar and its gap, and none without the library's list", function()
    -- red under: NS.Shared.BarInset without its guard (a build with no LibKa0s has no VIRTUAL_LIST)
    local real = NS.Widgets.VIRTUAL_LIST
    assertEqual(NS.Shared.BarInset(), real.BAR_W + real.BAR_GAP)
    NS.Widgets.VIRTUAL_LIST = nil
    local ok, got = pcall(NS.Shared.BarInset)
    NS.Widgets.VIRTUAL_LIST = real
    assertEqual(ok, true, tostring(got))
    assertEqual(got, 0)
end)

test("shared_one_home: no module keeps its own copy of a shared helper", function()
    -- red under: a `local function barInset`, `dayStart` or this same `trim` in any file but core/Shared.lua
    local hits = {}
    for _, path in ipairs(Loader.tocFiles("BetterWho.toc")) do
        local f = assert(io.open(path, "rb"))
        local src = f:read("*a")
        f:close()
        for _, copy in ipairs({ "function barInset", "function dayStart", '(tostring(s or ""):gsub("^%s+", "")' }) do
            if path ~= "core/Shared.lua" and src:find(copy, 1, true) then hits[#hits + 1] = path .. ": " .. copy end
        end
    end
    assertEqual(table.concat(hits, "; "), "")
end)

-- ── the clock-change days ───────────────────────────────────────────────────────────────────────

-- New York's rule spelled out, so no time zone files are needed: daylight saving time from the second Sunday of
-- March to the first Sunday of November, at 02:00.
local ZONE = "EST5EDT,M3.2.0,M11.1.0"

-- The answers of tests/dst_probe.lua, by name, at `now` on the day that starts at `midnight`.
local function probe(now, midnight)
    local lua = assert(arg and arg[-1], "the interpreter path is unknown (arg[-1] is unset)")
    local p = assert(io.popen(("TZ='%s' '%s' tests/dst_probe.lua %d %d %d 2>&1")
        :format(ZONE, lua, now, midnight - 1, midnight)), "io.popen returned no handle, so this case cannot run")
    local text = p:read("*a")
    p:close()
    local out = {}
    for name, value in text:gmatch("(%w+)=(%w+)") do out[name] = value end
    assertEqual(out.changed, "true", "the child runs in the zone, on a day the clocks change: " .. text)
    return out
end

local function assertDay(now, midnight)
    local out = probe(now, midnight)
    assertEqual(tonumber(out.today) - midnight, 0, "the Search tab's Today starts at midnight (seconds off)")
    assertEqual(out.knownBefore, "true", "met a second before midnight: met before today")
    assertEqual(out.knownAfter, "false", "met at midnight: new today")
    assertEqual(tonumber(out.insights) - midnight, 0, "Insights' last day starts there too (seconds off)")
end

-- red under: the day's start read with the hour's own `isdst` left in (01:00 on this day)
test("shared_day_start_clocks_back: the day the clocks go back starts at midnight", function()
    assertDay(1793505600 + 13 * 3600, 1793505600)   -- 1 November 2026, noon; midnight is 04:00 UTC
end)

-- red under: the day's start read with the hour's own `isdst` left in (23:00 the evening before)
test("shared_day_start_clocks_forward: the day the clocks go forward starts at midnight", function()
    assertDay(1772946000 + 11 * 3600, 1772946000)   -- 8 March 2026, noon; midnight is 05:00 UTC
end)
