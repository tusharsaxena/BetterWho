-- tests/test_scanstate.lua: modules/ScanState.lua, what of a player was read and the words for it, over the real store
-- and modules/CardData.lua: not read, read and empty, and turned off, for each block, and what a later read makes of it.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, CD, SS, Inspect, IS = NS.Store, NS.CardData, NS.ScanState, NS.Inspect, NS.InspectStats
local NOW = os.time({ year = 2026, month = 12, day = 24, hour = 12 })
local ME = { name = "Dae'gun", realm = "Argent Dawn", guid = "Player-1-0A", level = 60 }
local SWORD = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r"
local ARMS = { { name = "Arms", points = 31 }, { name = "Fury", points = 20 }, { name = "Protection", points = 0 } }
local QUESTS = 98

local function fresh(fn)
    return function()
        local before, realNow, saved = Store.Attach({}), CD.now, NS.db.profile.capture.statistics
        CD.now = function() return NOW end
        local real = { NS.Compat.HasStatistics, NS.Compat.HasInspectPvP }
        NS.Compat.HasStatistics = function() return true end
        NS.Compat.HasInspectPvP = function() return true end
        local ok, err = pcall(fn)
        NS.Compat.HasStatistics, NS.Compat.HasInspectPvP = unpack(real)
        NS.db.profile.capture.statistics = saved
        CD.now = realNow
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function seen()
    Store.Record({ name = ME.name, realm = ME.realm, level = 60, race = "Orc", class = "WARRIOR", zone = "Orgrimmar",
        source = "who", t = NOW - 86400 })
    return Store.Key(ME.name, ME.realm)
end

-- Every gear slot in `state`, but for those in `over`.
local function slots(state, over)
    local out = {}
    for _, s in ipairs(Inspect.GEAR_SLOTS) do out[s] = over and over[s] or state end
    return out
end

local function inspect(over, who)
    local got = { t = NOW, ilvl = 61, items = { [16] = SWORD }, slots = slots("empty", { [16] = "item" }) }
    for k, v in pairs(over or {}) do got[k] = v end
    return Store.SetInspect(who or ME, got)
end

local function scanOf(key) return CD.Build(key).scan end
local function missing(key) return table.concat(scanOf(key).missing, ",") end
local function state(key, id) return scanOf(key).parts[id] end
local function bar(key, live) return SS.Bar(scanOf(key), live or {}) end

test("scan_never: someone never inspected has every part unread, someone with no record too", fresh(function()
    local key = seen()
    for _, k in ipairs({ key, "Nobody-Nowhere" }) do
        local scan = scanOf(k)
        assertTrue(scan.never)
        assertEqual(table.concat(scan.missing, ","), "gear,talents,professions,statistics,pve,pvp")
        for _, id in ipairs(SS.PARTS) do
            local words, token = SS.Words(scan, id)
            assertEqual(words .. "/" .. token, "Not scanned yet/sem.warn", id)
        end
    end
    assertEqual(SS.Words(scanOf(key), "whereabouts"), nil, "no scan fills it")
    local b = bar(key, { reach = "in" })
    assertEqual(b.title .. "|" .. b.text, "Not scanned yet|Gear, talents, professions, statistics and PvP are unknown")
    assertTrue(b.button)
end))

test("scan_empty: one read in full with nothing in it misses nothing, and each part says that it is empty", fresh(function()
    local key = seen()
    inspect({ items = {}, slots = slots("empty"), unspent = true, pvp = { kills = 0, honor = 0 } })
    Store.SetStatistics(ME, { t = NOW, values = { [QUESTS] = 0 }, rev = NS.STATISTICS_REV, read = true })
    assertEqual(missing(key), "")
    assertEqual(bar(key, { reading = "all", reach = "in" }), nil, "no bar, even while they are read again")
    local want = { gear = "No gear worn", talents = "No talent points spent", professions = "No professions learned",
        statistics = "Nothing counted yet", pve = "No boss kills", pvp = "No PvP yet" }
    local model = CD.Build(key)
    for id, words in pairs(want) do
        assertEqual(CD.Section(model, id), nil, id)
        local got, token = SS.Words(model.scan, id)
        assertEqual(got .. "/" .. token, words .. "/text.muted", id)
    end
end))

test("scan_gear: a slot not loaded or from before the states is missing, an empty one is not", fresh(function()
    local key = seen()
    local full = { trees = ARMS, pvp = { kills = 1 } }
    Store.SetStatistics(ME, { t = NOW, values = { [QUESTS] = 5 } })
    inspect(full)
    Store.SetStatistics(ME, { t = NOW, values = { [QUESTS] = 5 } })
    assertEqual(missing(key), "")
    inspect({ slots = slots("empty", { [16] = "item", [1] = "pending", [5] = "pending" }) })
    assertEqual(missing(key), "gear")
    assertEqual(state(key, "gear"), "data", "the rest is drawn")
    assertEqual(bar(key).text, "Not read: 2 gear slots")
    inspect({ slots = slots("empty", { [16] = "item", [1] = "pending" }) })
    assertEqual(bar(key).text, "Not read: 1 gear slot")
    inspect({ slots = slots("pending"), items = {} }, { name = "Zul", realm = "Argent Dawn", guid = "Player-1-0B" })
    local zul = Store.Key("Zul", "Argent Dawn")
    assertEqual(state(zul, "gear"), "unread")
    assertTrue(bar(zul).text:find("^Not read: gear, talents") ~= nil, bar(zul).text)
    Store.Person(key).inspect.slots = nil   -- as stored before the states were kept
    assertEqual(state(key, "gear"), "data")
    assertEqual(scanOf(key).slots, #Inspect.GEAR_SLOTS - 1)
end))

test("scan_unspent: no point spent is kept until a read finds one, a level is gained or another character has the name", fresh(function()
    local key = seen()
    local function mark() return Store.Person(key).inspect.unspent end
    inspect({ spec = 71 })
    assertEqual(state(key, "talents"), "unread", "a record from before the mark, or a read without an answer")
    inspect({ spec = 71, unspent = true })
    assertEqual(state(key, "talents"), "none")
    inspect({ spec = 71 })
    assertTrue(mark(), "a read without an answer changes nothing")
    inspect({ spec = 71, trees = ARMS })
    -- red under: a mark that outlives the first point
    assertEqual(mark(), nil)
    assertEqual(state(key, "talents"), "data")
    inspect({ spec = 71 })
    assertEqual(state(key, "talents"), "data", "the old trees stay where a read did not answer")
    inspect({ spec = 71, unspent = true })
    assertEqual(Store.Person(key).inspect.trees, nil, "and go where it did")
    inspect({ spec = 71 }, { name = ME.name, realm = ME.realm, guid = ME.guid, level = 61 })
    -- red under: the next level's point said not to be spent
    assertEqual(mark(), nil)
    inspect({ spec = 71, unspent = true })
    inspect({ spec = 71 }, { name = ME.name, realm = ME.realm, guid = "Player-1-0Z", level = 60 })
    assertEqual(mark(), nil, "another character of that name")
    assertEqual(state(key, "talents"), "unread")
end))

test("scan_statistics: one read fills three parts; a blank one the client answered is a read, a silent one is not", fresh(function()
    local key = seen()
    inspect({ trees = ARMS, pvp = { kills = 1 } })
    assertEqual(missing(key), "professions,statistics,pve")
    assertEqual(Store.SetStatistics(ME, { t = NOW, values = {} }), nil, "nothing answered")
    assertEqual(missing(key), "professions,statistics,pve")
    -- red under: a player with no figure read again and again, and never said to have none
    assertEqual(Store.SetStatistics(ME, { t = NOW, values = {}, read = true }), key)
    assertEqual(missing(key), "")
    assertEqual(state(key, "statistics"), "none")
    Store.SetStatistics(ME, { t = NOW, values = { [QUESTS] = 21 }, rev = 1 })
    assertEqual(missing(key), "", "an older list was a read too")
    assertEqual(state(key, "statistics"), "data")
    assertEqual(state(key, "pve"), "none", "every boss at 0 is no boss kill")
end))

test("scan_off: with the statistics off, or none in the game, their parts say so and are not missing", fresh(function()
    local key = seen()
    NS.db.profile.capture.statistics = false
    assertEqual(missing(key), "gear,talents,pvp")
    assertEqual(bar(key).text, "Gear, talents and PvP are unknown")
    for _, id in ipairs({ "professions", "statistics", "pve" }) do
        local words, token = SS.Words(scanOf(key), id)
        assertEqual(words .. "/" .. token, "Statistics are turned off/text.muted", id)
    end
    inspect({ trees = ARMS, pvp = { kills = 1 } })
    -- red under: a scan that is never complete with the setting off
    assertEqual(bar(key), nil)
    Store.SetStatistics(ME, { t = NOW, values = { [QUESTS] = 21 } })
    assertEqual(state(key, "statistics"), "data", "what was read before is still shown")
    NS.db.profile.capture.statistics = true
    NS.Compat.HasStatistics = function() return false end
    NS.Compat.HasInspectPvP = function() return false end
    Store.Attach({})
    seen()
    inspect({ trees = ARMS })
    assertEqual(missing(key), "")
    assertEqual((SS.Words(scanOf(key), "pve")), "Not shown by this game")
    assertEqual((SS.Words(scanOf(key), "pvp")), "Not shown by this game")
end))

test("scan_pvp: the kills a statistic knows are drawn while the inspect's own figures are still missing", fresh(function()
    local key = seen()
    inspect({ trees = ARMS })
    Store.SetStatistics(ME, { t = NOW, values = { [588] = 289 } })
    assertEqual(state(key, "pvp"), "data")
    assertEqual(missing(key), "pvp")
    inspect({ trees = ARMS, pvp = { kills = 0, honor = 0 } })
    assertEqual(missing(key), "")
end))

test("scan_bar: its words by reach and by what is being read", fresh(function()
    local key = seen()
    inspect({ slots = slots("empty", { [16] = "item", [1] = "pending", [5] = "pending" }), trees = ARMS, pvp = { kills = 1 } })
    local parts = "2 gear slots, professions, statistics, PvE"
    for reach, ending in pairs({ ["in"] = "", far = ". Target them up close to rescan.", fight = ". You can rescan them after the fight.",
        otherside = ". Players of the other faction cannot be inspected." }) do
        local b = bar(key, { reach = reach })
        assertEqual(b.title .. "|" .. b.text, "Scan incomplete|Not read: " .. parts .. ending)
        assertEqual(b.button, reach == "in", reach)
    end
    assertEqual(bar(key, { reach = "in" }).longest, bar(key, { reach = "far" }).text)
    local b = bar(key, { reach = "in", reading = "all" })
    assertEqual(b.title .. "|" .. b.text, "Scanning…|Reading " .. parts)
    assertFalse(b.button)
    assertEqual(bar(key, { reading = "statistics" }).text, "Reading professions, statistics, PvE")
    Store.SetStatistics(ME, { t = NOW, values = { [QUESTS] = 5 } })
    assertEqual(bar(key, { reading = "statistics" }).text, "Reading statistics", "read again, none of them missing")
end))

test("scan_reads: InspectStats says why statistics are not read", fresh(function()
    assertEqual(IS.Reads(), true)
    NS.db.profile.capture.statistics = false
    assertEqual(IS.Reads(), "off")
    NS.Compat.HasStatistics = function() return false end
    assertEqual(IS.Reads(), "never")
end))

-- Inspect ME at `level`, the client answering no point in any tree, and hand their inspect to `check`.
local function inspectWithoutPoints(level, check)
    local stamp = Inspect.stamp
    Inspect.Reset()
    Inspect.stamp = function() return NOW end
    M.__inspect = { trees = { { name = "Arms", points = 0 }, { name = "Fury", points = 0 } } }
    M.__units.target = { name = ME.name, realm = ME.realm, guid = ME.guid, level = level, class = "Warrior", classToken = "WARRIOR",
        race = "Orc", sex = 2, items = { [16] = SWORD }, ilvl = 5, spec = 71 }
    local ok, err = pcall(function()
        Inspect.Request("target", true)
        assertTrue(Inspect.IsReading(ME.guid), "queued")
        Inspect.Pump()
        assertTrue(Inspect.IsReading(ME.guid), "in flight")
        NS.addon.OnInspectHonor(NS.addon, "INSPECT_HONOR_UPDATE")
        NS.addon.OnInspectReady(NS.addon, "INSPECT_READY", ME.guid)
        assertTrue(Inspect.IsReading(ME.guid), "being read")
        for _ = 1, 8 do M.__fireTimers() end
        local ins = Store.Person(Store.Key(ME.name, ME.realm)).inspect
        check(ins)
        assertFalse(Inspect.IsReading(ME.guid), "over")
    end)
    M.__units.target = nil
    M.__inspect, Inspect.stamp = {}, stamp
    Inspect.Reset()
    IS.Reset()
    NS.addon:CancelAllTimers()
    if not ok then error(err, 0) end
end

test("scan_inspected: an inspect of someone with no point spent stores the mark through the real read", fresh(function()
    inspectWithoutPoints(6, function(ins) assertEqual(ins.unspent, T.forever and true or nil) end)
end))

test("scan_inspected: from level 10 on, no point in any tree is no answer, and the known trees stay", fresh(function()
    -- red under: the client's early "no points" taken at any level, which erased the stored talents
    Store.SetInspect(ME, { t = NOW - 9000, ilvl = 5, items = { [16] = SWORD }, spec = 71, trees = { { name = "Arms", points = 31 } } })
    inspectWithoutPoints(60, function(ins)
        assertEqual(ins.unspent, nil)
        assertEqual(ins.trees and ins.trees[1].points, 31, "the talents read before")
    end)
end))
