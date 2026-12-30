-- tests/test_storebudget.lua: the history always fits its file (THE BUDGET, modules/Store.lua). The client loads
-- BetterWhoDB as one Lua chunk, which holds 262,143 different constants at most; a file with more does not load at all.
-- The big case writes a store out as the client does and loads it back with the same Lua, 5.1.
local T = _G.BW_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local Store, Keep = NS.Store, NS.StoreKeep
local DAY, T0 = 86400, 1800000000
local LIMITS = { "CONSTANT_BUDGET", "SIGHTINGS_FLOOR", "PEOPLE_CAP", "GLOBAL_CAP", "NEARBY_CAP" }

-- Each case: a fresh store, the caps and *Inspected* (off by default) put back after.
local function fresh(fn)
    return function()
        local before, saved, keep = Store.Attach({}), {}, NS.db.global.retention.keep
        local inspected, now, debug = keep.inspected, NS.Capture.now, NS.Debug
        for _, name in ipairs(LIMITS) do saved[name] = Store[name] end
        local ok, err = pcall(fn)
        for _, name in ipairs(LIMITS) do Store[name] = saved[name] end
        keep.inspected, NS.Capture.now, NS.Debug = inspected, now, debug
        Store.HoldLimit("inspected", nil)
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function keepInspected(on) NS.db.global.retention.keep.inspected = on end

local function prune(now)
    for _ = 1, 500 do if Store.Prune(now, 1000) then return end end
    error("the prune never finished")
end

-- ── a store written straight into its tables ─────────────────────────────────────────────────

local BY = { "Ownone", "Owntwo" }

-- An inspect with nothing in it anybody else has: every link, the ranks, the loadout and the time its own.
local function inspectOf(i, t, nearby)
    local items, slots = {}, {}
    for slot = 1, 17 do
        items[slot] = ("|cnIQ3:|Hitem:%d::::::::60:1486:::::::::|h[Item %d]|h|r"):format(i * 20 + slot, i * 20 + slot)
        slots[slot] = "item"
    end
    return { t = t, ilvl = i % 60, items = items, slots = slots, ranks = i .. ":1," .. i + 1 .. ":2",
        talents = "C0c" .. i, nearby = nearby }
end

-- `n` people more, `each` sightings apiece over the 80 days before T0, everybody at times of their own. `inspect`:
-- nil, "hand" or "nearby". Answers the root.
local function addPeople(root, n, each, inspect)
    Store.EnsureTables(root)
    local first = root.made or 0
    root.made = first + n
    for i = first + 1, first + n do
        local key, guild, list = "P" .. i, "Guild " .. i % 400, {}
        local at = T0 - 80 * DAY + (i * 211) % (70 * DAY)
        for k = 1, each do
            list[k] = Store.Pack{ t = at + k * 7200 + i % 7000, zone = "Zone " .. (i + k) % 60, subzone = "Sub " .. (i * k) % 200,
                level = i % 60 + 1, guild = guild, source = "nameplate", by = BY[i % 2 + 1] }
        end
        Store.Pack{ t = at, guild = guild }   -- a guild is interned at the first sighting, whatever is left of those
        local last = at + each * 7200 + i % 7000
        local p = { key = key, name = key, guid = "Player-6801-" .. i, class = "WARRIOR", race = "Orc", sex = 2, seen = each,
            level = i % 60 + 1, guild = guild, lastZone = "Zone 1", firstSeen = at, lastSeen = last, firstLevel = i % 60 + 1,
            levels = { { at, i % 60 + 1 } }, guilds = { { at, guild } } }
        if inspect then
            p.inspect = inspectOf(i, last + 1, inspect == "nearby" or nil)
            p.stats = { t = last + 1, rev = 3, p = i .. ":z" }
        end
        root.people[key], root.guids[p.guid] = p, key
        if each > 0 then root.sightings[key] = list end
    end
    return root
end

-- A fresh root of its own in the store's place, for the mixes built above.
local function attached(fill)
    local root = {}
    Store.Attach(root)
    fill(root)
    return root
end

-- ── the file ─────────────────────────────────────────────────────────────────────────────────

local function scalar(v) return type(v) == "string" and ("%q"):format(v) or tostring(v) end

local function writeTable(t, out)
    out[#out + 1] = "{\n"
    local n = #t
    for i = 1, n do
        if type(t[i]) == "table" then writeTable(t[i], out) else out[#out + 1] = scalar(t[i]) end
        out[#out + 1] = ",\n"
    end
    for k, v in pairs(t) do
        if type(k) ~= "number" or k < 1 or k > n then
            out[#out + 1] = "[" .. scalar(k) .. "] = "
            if type(v) == "table" then writeTable(v, out) else out[#out + 1] = scalar(v) end
            out[#out + 1] = ",\n"
        end
    end
    out[#out + 1] = "}"
end

-- `BetterWhoDB = {...}` as the client writes it, loaded back: the table, or nil and Lua's own words.
local function reload(root)
    local out = { "BetterWhoDB = " }
    writeTable({ global = root }, out)
    local chunk, err = loadstring(table.concat(out), "BetterWho.lua")
    if not chunk then return nil, err end
    local env = {}
    setfenv(chunk, env)()
    return env.BetterWhoDB.global
end

-- The different constants of a table, as Lua's compiler counts them.
local function constants(root)
    local seen, n = {}, 0
    local function add(v)
        if not seen[v] then seen[v], n = true, n + 1 end
    end
    local function walk(t)
        local len = #t
        for k, v in pairs(t) do
            if type(k) ~= "number" or k < 1 or k > len then add(k) end
            if type(v) == "table" then walk(v) else add(v) end
        end
    end
    walk(root)
    return n
end

local function sightingsOf(root)
    local n = 0
    for _, list in pairs(root.sightings) do n = n + #list end
    return n
end

local function peopleOf(root)
    local n = 0
    for _ in pairs(root.people) do n = n + 1 end
    return n
end

-- ── the cases ────────────────────────────────────────────────────────────────────────────────

test("budget_file_loads: a store inside both caps and too big for one Lua chunk is trimmed until its file loads", fresh(function()
    keepInspected(true)
    -- 17,000 people never inspected and 3,000 inspected by hand, 120,000 sightings: under PEOPLE_CAP and GLOBAL_CAP
    local root = attached(function(root)
        addPeople(root, 17000, 6)
        addPeople(root, 3000, 6, "hand")
    end)
    local budget = Store.CONSTANT_BUDGET
    Store.CONSTANT_BUDGET = math.huge
    prune(T0)
    assertEqual(sightingsOf(root) .. "/" .. peopleOf(root), "120000/20000", "precondition: the two caps alone take nothing")
    local none, err = reload(root)
    assertEqual(none, nil, "precondition: this file does not load")
    assertTrue(err:find("constant table overflow", 1, true) ~= nil, err)
    Store.CONSTANT_BUDGET = budget
    prune(T0)
    -- red under: the caps alone
    local back, why = reload(root)
    assertTrue(back ~= nil, tostring(why))
    assertEqual(peopleOf(back), 20000, "the sightings made room, no person had to")
    assertEqual(sightingsOf(back), sightingsOf(root), "every sighting left is in the file")
    assertTrue(sightingsOf(back) > 40000, "and no more went than had to: " .. sightingsOf(back))
end))

test("budget_weights: the estimate is no lower than the constants a store takes, and not far above", fresh(function()
    local mixes = {
        { "never inspected", 2000, 1 },
        { "five sightings each", 2000, 5 },
        { "inspected, nothing shared", 1000, 2, "hand" },
        { "known by a summary alone", 2000, 0 },
    }
    for _, mix in ipairs(mixes) do
        local root = attached(function(root) addPeople(root, mix[2], mix[3], mix[4]) end)
        local weight, i = sightingsOf(root), root.intern
        for _, p in pairs(root.people) do weight = weight + Store.__parts.weigh(p) end
        weight = weight + #i.zones + #i.guilds + #i.chars
        -- 200: the names of the fields and the small numbers, the same for any size
        local real = constants(root) - 200
        assertTrue(weight >= real, ("%s: %d weighed, %d there"):format(mix[1], weight, real))
        assertTrue(weight <= real * 1.35, ("%s: %d weighed, only %d there"):format(mix[1], weight, real))
    end
end))

test("budget_weights_history: groups, contacts and the stamps of someone who leveled weigh too", fresh(function()
    local p = { firstLevel = 1, level = 1, levels = { { 1, 1 } }, guilds = { { 1, "" } } }
    local weigh = Store.__parts.weigh
    local bare = weigh(p)
    p.level, p.levels[2], p.guilds[2], p.contacts, p.groups = 2, { 2, 2 }, { 2, "A" }, { "a", "b" }, { {}, {} }
    -- red under: a flat weight a person (fifty groups and fifty contacts are 200 constants)
    assertEqual(weigh(p) - bare, 2 + 2 + 6)
    assertTrue(weigh({ level = 2 }) >= 1, "a damaged person with neither list")
end))

test("budget_sightings_first: the oldest sightings go to the budget, nobody is dropped, a second prune takes no more",
    fresh(function()
        local root = attached(function(root) addPeople(root, 100, 5) end)
        local i = root.intern
        local names = #i.zones + #i.guilds + #i.chars
        Store.SIGHTINGS_FLOOR, Store.CONSTANT_BUDGET = 50, names + 400 + 300
        prune(T0)
        assertEqual(peopleOf(root), 100)
        local left = sightingsOf(root)
        assertTrue(left <= 300 and left > 285, "300 fit, whole hours go: " .. left)
        prune(T0)
        assertEqual(sightingsOf(root), left, "it fits: the next prune takes nothing")
    end))

test("budget_people_next: when the people alone are too many the least recently met go, never one who is kept",
    fresh(function()
        local root = attached(function(root) addPeople(root, 100, 2) end)
        local oldest, newest
        for _, p in pairs(root.people) do
            if not oldest or p.lastSeen < oldest.lastSeen then oldest = p end
            if not newest or p.lastSeen > newest.lastSeen then newest = p end
        end
        -- a day of their own for everybody, so the days cut to the person
        local n = 0
        for _, p in pairs(root.people) do
            n = n + 1
            p.lastSeen = T0 - n * DAY / 2
        end
        oldest.lastSeen, oldest.note = T0 - 80 * DAY, "kept"
        newest.lastSeen = T0 - 60
        local i = root.intern
        Store.SIGHTINGS_FLOOR = 40
        Store.CONSTANT_BUDGET = #i.zones + #i.guilds + #i.chars + 40 + 4 * 60
        prune(T0)
        local left = peopleOf(root)
        assertTrue(left <= 60 and left >= 57, "60 people fit, whole days go: " .. left)
        assertTrue(root.people[oldest.key] ~= nil, "a note keeps the one met longest ago")
        assertTrue(root.people[newest.key] ~= nil)
        -- red under: a sightings cutoff taken before the people went
        assertTrue(sightingsOf(root) >= 40, "the floor: " .. sightingsOf(root))
    end))

test("budget_kept_alone: people who are kept over the whole budget all stay, the prune ends and says so once", fresh(function()
    keepInspected(true)
    local root = attached(function(root) addPeople(root, 60, 4, "hand") end)
    addPeople(root, 20, 4)
    Store.SIGHTINGS_FLOOR, Store.CONSTANT_BUDGET = 30, 900
    local said = {}
    NS.Debug = function(_, fmt) if fmt:find("over budget", 1, true) then said[#said + 1] = fmt end end
    prune(T0)
    -- red under: a pass that starts over for as long as it is over
    assertEqual(peopleOf(root), 60, "the inspected stay, the others went")
    assertTrue(sightingsOf(root) <= 30 and sightingsOf(root) > 20, "the floor: " .. sightingsOf(root))
    assertEqual(#said, 1)
    Store.CONSTANT_BUDGET = 200000
    prune(T0)
    assertEqual(#said, 1, "nothing to say inside it")
end))

test("budget_nearby: the nearby inspects past their cap do not count against the sightings", fresh(function()
    keepInspected(false)
    local root = attached(function(root) addPeople(root, 50, 4, "nearby") end)
    local i = root.intern
    Store.NEARBY_CAP, Store.SIGHTINGS_FLOOR = 10, 10
    -- room for everybody, ten inspects and every sighting; not for fifty inspects
    Store.CONSTANT_BUDGET = #i.zones + #i.guilds + #i.chars + 50 * 6 + 10 * 20 + 200
    prune(T0)
    local inspects = 0
    for _, p in pairs(root.people) do if p.inspect then inspects = inspects + 1 end end
    assertEqual(inspects, 10)
    -- red under: the weight taken with all fifty (every sighting past the floor gone, then people)
    assertEqual(peopleOf(root) .. "/" .. sightingsOf(root), "50/200")
end))

test("budget_count: what a rule turned off would lose counts the people the budget takes, and the people it leaves",
    fresh(function()
        keepInspected(true)
        local root = attached(function(root) addPeople(root, 40, 1, "hand") end)
        local n = 0
        for _, p in pairs(root.people) do
            n = n + 1
            p.lastSeen, p.inspect.t = T0 - n * DAY, T0 - n * DAY
        end
        local i = root.intern
        Store.SIGHTINGS_FLOOR, Store.CONSTANT_BUDGET = 10, #i.zones + #i.guilds + #i.chars + 10 + 26 * 30
        NS.Capture.now = function() return T0 end
        keepInspected(false)
        Store.HoldLimit("inspected", true)
        local lost, capped, limit
        Keep.CountLost("inspected", function(...) lost, capped, limit = ... end)
        Store.HoldLimit("inspected", nil)
        -- red under: the people cap by number alone (nobody would go)
        assertEqual(("%d %d %d"):format(lost, capped, limit), "10 10 30")
        prune(T0)
        assertEqual(peopleOf(root), 30, "and the prune does what the count said")
    end))
