-- tests/dst_probe.lua: what the addon calls the start of a day, in the time zone this process was started in.
-- tests/test_shared.lua runs it in a child `lua` with TZ set to a zone that has daylight saving time: the zone is
-- read once by the C library, so a suite cannot change its own. The whole addon is loaded and OnInitialize run, on
-- the real os.time and os.date. Not a suite, never listed in tests/run.lua.
--
--   TZ=... lua tests/dst_probe.lua <now> <a second before midnight> <midnight>
--
-- Prints one `name=value` line for each answer.
local buildMocks = dofile("tests/wow_mock.lua")
local Loader = dofile("tests/_kit/loader.lua")

local now, before, midnight = tonumber(arg[1]), tonumber(arg[2]), tonumber(arg[3])
local mocks, NS = buildMocks(), {}
Loader.addonName = "BetterWho"
Loader.loadAll(Loader.libKa0sFiles(), NS, mocks)
Loader.loadAll(Loader.tocFiles("BetterWho.toc"), NS, mocks)
NS.addon:OnInitialize()

local function say(name, value) io.stdout:write(name, "=", tostring(value), "\n") end

-- Whether someone first seen at `t` counts as met before today.
local function known(name, t)
    local key = NS.Store.Key(name, "Realm")
    NS.Store.Record({ name = name, realm = "Realm", level = 20, zone = "Durotar", source = "who", t = t })
    assert(NS.Store.Person(key), "recorded " .. name)
    return NS.SearchTab.Known(key, now)
end

NS.Store.Attach({})
-- the clocks really changed between midnight and now: without the zone every answer below is right by chance
say("changed", os.date("*t", midnight).isdst ~= os.date("*t", now).isdst)
say("today", NS.HistoryView.Cutoff({ date = "today" }, now))
say("knownBefore", known("Early", before))
say("knownAfter", known("Late", midnight))
local days = NS.Insights.Compute({}, now).dayStarts
say("insights", days[#days])
