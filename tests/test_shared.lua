-- tests/test_shared.lua: core/Shared.lua, the small helpers more than one module needs, and the start of the day
-- on the two days a year the clocks change.
local T = _G.BW_TEST
local test, assertEqual = T.test, T.assertEqual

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
    assertEqual(tonumber(out.today) - midnight, 0, "History's Today starts at midnight (seconds off)")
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
