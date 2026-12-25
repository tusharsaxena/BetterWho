-- tests/test_store_roster.lua — modules/Store.lua's roster (BW-PERF): the key list every walk and
-- prune pass takes as its snapshot without a copy, kept by every write, compacted by the prune.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local Store = NS.Store
local DAY, T0 = 86400, 1800000000

local function fresh(fn)
    return function()
        local before = Store.Attach({})
        local ok, err = pcall(fn)
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function record(name, t, over)
    local s = { name = name, realm = "Argent Dawn", level = 60, zone = "Durotar", source = "who", t = t or T0 }
    for k, v in pairs(over or {}) do s[k] = v end
    return Store.Record(s)
end

-- How many times each key's sightings come out of one full walk.
local function walked()
    local seen = {}
    local chunk = Store.Walker(nil).Step(nil)
    for _, s in ipairs(chunk) do seen[s.key] = (seen[s.key] or 0) + 1 end
    return seen
end

local function instructions(fn)
    local n = 0
    debug.sethook(function() n = n + 1 end, "", 1)
    local ok, err = pcall(fn)
    debug.sethook()
    if not ok then error(err, 0) end
    return n
end

-- A root of `n` people with one sighting each, built straight into the tables.
local function rootOf(n)
    local prev = Store.Attach({})
    local packed = Store.Pack{ t = T0, zone = "Durotar", source = "who", level = 50 }
    Store.Attach(prev)
    local root = { people = {}, sightings = {}, guids = {}, intern = { zones = { "Durotar" }, guilds = {}, chars = {} } }
    for i = 1, n do
        local key = "Person" .. i .. "-argentdawn"
        root.people[key] = { key = key, name = "Person" .. i, firstSeen = T0, lastSeen = T0, levels = {}, guilds = {},
            tags = {} }
        root.sightings[key] = { packed }
    end
    return root
end

test("store_roster_walkers_take_no_copy", function()
    -- red under: a walker or a prune pass that copies every key into a new array when it is made
    local costs = {}
    for _, n in ipairs({ 10, 5000 }) do
        local before = Store.Attach(rootOf(n))
        Store.RosterStats()   -- built (the load's Store.Warm)
        costs[n] = {
            walker = instructions(function() Store.Walker(nil) end),
            people = instructions(function() Store.PeopleWalker() end),
            stats = instructions(function() Store.StatsWalker() end),
        }
        Store.Attach(before)
    end
    assertEqual(costs[5000].walker, costs[10].walker, "Walker at 5,000 people costs what it costs at 10")
    assertEqual(costs[5000].people, costs[10].people, "PeopleWalker likewise")
    assertEqual(costs[5000].stats, costs[10].stats, "StatsWalker likewise")
end)

test("store_roster_follows_every_write", fresh(function()
    record("Alpha")
    assertEqual(Store.RosterStats(), 1, "built on first need from the tables")
    record("Bravo")
    Store.SetNote(Store.Key("Charlie", "Argent Dawn"), "a note on someone never seen")
    Store.OpenGroup({ name = "Delta", realm = "Argent Dawn" }, T0, {})
    Store.SetInspect({ name = "Echo", realm = "Argent Dawn" }, { t = T0, ilvl = 400 })
    assertEqual(Store.RosterStats(), 5, "a record, a note, a group and an inspect each add their person")
    record("Alpha", T0 + 7200)
    assertEqual(Store.RosterStats(), 5, "a known key is listed once")
    local seen = {}
    Store.PeopleWalker().Step(nil, function(key) seen[#seen + 1] = key end)
    assertEqual(#seen, 5, "the people walk meets everyone")
end))

test("store_roster_forget_then_record_lists_once", fresh(function()
    record("Alpha")
    record("Bravo")
    Store.RosterStats()   -- built, as the load's Store.Warm builds it
    local key = Store.Key("Alpha", "Argent Dawn")
    Store.Forget(key)
    local n, dead = Store.RosterStats()
    assertEqual(n, 2)
    assertEqual(dead, 1, "the forgotten key stays until a compaction, counted as gone")
    assertEqual(walked()[key], nil, "a walk skips it")
    record("Alpha", T0 + 10)
    assertEqual(walked()[key], 1, "back once, never twice")
end))

test("store_roster_compacts_in_slices_and_loses_nobody", fresh(function()
    -- 200 people a year and a half stale, 40 seen today: the prune drops the 200 and compacts
    local now = T0
    for i = 1, 200 do record("Stale" .. i, now - 500 * DAY) end
    for i = 1, 40 do record("Fresh" .. i, now) end
    assertEqual(Store.RosterStats(), 240)
    -- a clock that moves on every read, so each slice stops after a few dozen keys
    local realClock, ms = M.debugprofilestop, 0
    M.debugprofilestop = function() ms = ms + 0.05 return ms end
    local ok, err = pcall(function()
        local slices, done, joined = 0, false, false
        while not done do
            done = Store.Prune(now, 0.01)
            slices = slices + 1
            -- mid-pass: a newcomer and a stale name come back (one of each, before the end)
            if not done and not joined and slices > 3 then
                joined = true
                record("Newcomer", now)
                record("Stale7", now)
            end
            assertTrue(slices < 1000, "the pass ends")
        end
        assertTrue(slices > 3, "the pass ran in slices, got " .. slices)
    end)
    M.debugprofilestop = realClock
    if not ok then error(err, 0) end
    local n, dead = Store.RosterStats()
    local seen, keys = walked(), 0
    for _, c in pairs(seen) do
        keys = keys + 1
        assertEqual(c, 1, "nobody is listed twice")
    end
    assertEqual(keys, 42, "the 40, the newcomer and the returned stale one")
    assertTrue(seen[Store.Key("Newcomer", "Argent Dawn")] == 1, "the newcomer is walked")
    assertTrue(seen[Store.Key("Stale7", "Argent Dawn")] == 1, "the returned name is walked")
    assertTrue(n <= 43, "compacted: " .. n .. " keys listed")
    assertTrue(dead <= 1, "the gone ones left with the compaction")
end))

test("store_roster_purge_rebuilds", fresh(function()
    record("Alpha")
    record("Bravo")
    Store.SetNote(Store.Key("Bravo", "Argent Dawn"), "kept")
    Store.Purge()
    local n = Store.RosterStats()
    assertEqual(n, 1, "only the noted person is listed after a purge")
    record("Charlie")
    assertEqual(Store.RosterStats(), 2)
end))
