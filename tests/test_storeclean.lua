-- tests/test_storeclean.lua — modules/StoreClean.lua: the clean-up of stored nameplate sightings in capital
-- cities, who goes with them and what the summary of those who stay says after.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, Clean = NS.Store, NS.StoreClean
local T0, HOUR = 1800000000, 3600

local root, heard
local spy = NS.NewBusTarget()

local function fresh(fn)
    return function()
        root, heard = {}, {}
        local before = Store.Attach(root)
        NS.addon:CancelAllTimers()
        spy:RegisterMessage(NS.MSG.PERSON_UPDATED, function(_, key) heard[#heard + 1] = key == nil and "all" or key end)
        local ok, err = pcall(fn)
        spy:UnregisterMessage(NS.MSG.PERSON_UPDATED)
        NS.addon:CancelAllTimers()
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function key(name) return Store.Key(name, "Argent Dawn") end

-- One sighting `h` hours after T0.
local function see(name, h, zone, source)
    assertEqual(Store.Record{ name = name, realm = "Argent Dawn", guid = "Player-1-" .. name, level = 60, zone = zone,
        guild = "Night Watch", source = source or "nameplate", t = T0 + h * HOUR, by = "Orla" }, "new")
end

-- Run `fn(done)` (Count or Run) to its end and answer "sightings/players".
local function toEnd(fn)
    local got
    assertTrue(fn(function(n) got = n end), "started")
    for _ = 1, 200 do
        if got then break end
        M.__fireTimers()
    end
    assertTrue(got ~= nil, "done was called")
    return got.sightings .. "/" .. got.players
end

local function zonesOf(name)
    local out = {}
    for s in Store.Sightings(key(name)) do out[#out + 1] = s.source .. "@" .. tostring(s.zone) end
    return table.concat(out, " ")
end

test("storeclean_mixed: capital nameplates go, the rest stays and the summary follows it", fresh(function()
    see("Mixed", 0, "Orgrimmar")
    see("Mixed", 2, "Durotar")
    see("Mixed", 4, "Orgrimmar", "target")
    see("Mixed", 6, "Durotar", "who")
    see("Mixed", 8, "Stormwind City")
    see("Mixed", 10, "Orgrimmar")
    heard = {}
    assertEqual(toEnd(Clean.Count), "3/0")
    assertEqual(#heard, 0, "a count changes nothing")
    assertEqual(Store.SeenCount(key("Mixed")), 6)
    assertEqual(toEnd(Clean.Run), "3/0")
    assertEqual(zonesOf("Mixed"), "who@Durotar target@Orgrimmar nameplate@Durotar")
    local p = Store.Person(key("Mixed"))
    -- red under: the summary left as it was
    assertEqual(p.seen, 3)
    assertEqual(p.firstSeen, T0 + 2 * HOUR)
    assertEqual(p.lastSeen, T0 + 6 * HOUR)
    assertEqual(p.lastZone, "Durotar")
    assertEqual(table.concat(heard, ","), "all", "one message for everyone")
    heard = {}
    assertEqual(toEnd(Clean.Run), "0/0", "a second run finds nothing")
    assertEqual(#heard, 0, "and says nothing")
    assertEqual(p.seen, 3)
end))

test("storeclean_summary: an older first meeting and a later sighting elsewhere stand", fresh(function()
    see("Old", 100, "Orgrimmar")
    see("Old", 102, "Durotar")
    local p = Store.Person(key("Old"))
    p.firstSeen, p.seen = T0, 9        -- met long ago, those sightings since pruned
    p.lastSeen = p.lastSeen + 600      -- seen again inside the cooldown, in Durotar
    assertEqual(toEnd(Clean.Run), "1/0")
    -- red under: firstSeen always taken from the oldest sighting still kept
    assertEqual(p.firstSeen, T0)
    assertEqual(p.lastSeen, T0 + 102 * HOUR + 600)
    assertEqual(p.lastZone, "Durotar")
    assertEqual(p.seen, 8, "the lifetime count drops by what went")
    see("Short", 0, "Durotar")
    see("Short", 2, "Durotar")
    see("Short", 4, "Orgrimmar")
    Store.Person(key("Short")).seen = 1   -- a damaged count
    toEnd(Clean.Run)
    assertEqual(Store.SeenCount(key("Short")), 2, "never below what is left")
end))

test("storeclean_people: one with nothing left goes, one known otherwise stays", fresh(function()
    for _, name in ipairs({ "Passer", "Noted", "Tagged", "Rated", "Roled", "Grouped", "Inspected", "Contacted", "Talked" }) do
        see(name, 0, "Orgrimmar")
        see(name, 2, "Orgrimmar")
    end
    see("Elsewhere", 0, "Durotar")
    Store.SetNote(key("Bare"), "never seen")
    Store.SetNote(key("Noted"), "healer")
    Store.AddTag(key("Tagged"), "friend")
    Store.SetRating(key("Rated"), 2)
    Store.AddRoleTag(key("Roled"), "HEALER")
    Store.OpenGroup({ name = "Grouped", realm = "Argent Dawn" }, T0, {})
    Store.CloseGroup(key("Grouped"), T0 + 60)
    Store.SetInspect({ name = "Inspected", realm = "Argent Dawn" }, { t = T0, ilvl = 400, nearby = true })
    Store.MarkContacted(key("Contacted"), T0)
    Store.AddContact({ name = "Talked", realm = "Argent Dawn" }, { t = T0, kind = "whisper" })
    assertEqual(toEnd(Clean.Count), "18/2")
    assertTrue(Store.Person(key("Passer")) ~= nil, "counted, not removed")
    assertEqual(toEnd(Clean.Run), "18/2")
    assertEqual(Store.Person(key("Passer")), nil)
    -- red under: a role tag nobody typed keeping its person
    assertEqual(Store.Person(key("Roled")), nil)
    assertEqual(Store.KeyForGUID("Player-1-Passer"), nil, "the GUID goes with the person")
    for _, name in ipairs({ "Noted", "Tagged", "Rated", "Grouped", "Inspected", "Contacted", "Talked" }) do
        local p = Store.Person(key(name))
        assertTrue(p ~= nil, name .. " stays")
        assertEqual(p.seen, 1, name .. " was seen at least once")
        assertEqual(p.firstSeen, T0, "when they were met stands")
        assertEqual(zonesOf(name), "")
        assertEqual(root.sightings[key(name)], nil, "no empty list is kept")
    end
    assertTrue(Store.Person(key("Bare")) ~= nil, "someone with no sighting before is left alone")
    assertEqual(Store.SeenCount(key("Elsewhere")), 1)
end))

test("storeclean_store: the interned names and the roster stay right", fresh(function()
    see("Passer", 0, "Orgrimmar")
    see("Stays", 0, "Orgrimmar")
    see("Stays", 2, "Durotar")
    local zones = table.concat(root.intern.zones, ",")
    assertEqual(Store.RosterStats(), 2)
    toEnd(Clean.Run)
    assertEqual(table.concat(root.intern.zones, ","), zones, "ids are places in the list, so no name goes")
    local s = Store.Sightings(key("Stays"))()
    assertEqual(s.zone .. "/" .. s.guild .. "/" .. s.by, "Durotar/Night Watch/Orla", "what is left still decodes")
    local n, dead = Store.RosterStats()
    assertEqual(n .. "/" .. dead, "2/1", "the one who went is counted as gone")
    local st = Store.Stats()
    assertEqual(st.people .. "/" .. st.sightings, "1/1")
    see("Passer", 9, "Durotar")
    local walked = 0
    Store.PeopleWalker().Step(nil, function() walked = walked + 1 end)
    assertEqual(walked, 2, "met again, listed once")
end))

test("storeclean_client: the capitals are this client's", fresh(function()
    see("Elf", 0, "Silvermoon City")
    assertEqual(toEnd(Clean.Count), T.forever and "0/0" or "1/1")
end))

test("storeclean_steps: a big store is walked a slice at a time, held by combat", fresh(function()
    for i = 1, Store.CHUNK_PEOPLE + 50 do see("Passer" .. i, 0, "Orgrimmar") end
    heard = {}
    local got
    assertTrue(Clean.Run(function(n) got = n end))
    assertEqual(got, nil, "one slice is not the whole store")
    M.__resetPrinted()
    assertFalse(Clean.Count(), "one at a time")
    assertEqual(#M.__printed(), 1)
    local real = M.InCombatLockdown
    M.InCombatLockdown = function() return true end
    local before = Store.Stats().people
    for _ = 1, 5 do M.__fireTimers() end
    local held = Store.Stats().people
    M.InCombatLockdown = real
    assertEqual(held, before, "nothing goes during a fight")
    assertEqual(#heard, 0, "no message before the end")
    for _ = 1, 5 do M.__fireTimers() end
    assertEqual(got and got.players, Store.CHUNK_PEOPLE + 50)
    assertEqual(#heard, 1)
end))

test("storeclean_purged_meanwhile: a purge between two slices leaves the new history alone", fresh(function()
    Store.RosterStats()          -- built now, so the walk's order is the order they are seen in
    see("Aaa", 0, "Orgrimmar")   -- zone 1 is a capital
    for i = 1, Store.CHUNK_PEOPLE + 50 do see("Passer" .. i, 0, "Orgrimmar") end
    local got
    Clean.Run(function(n) got = n end)
    Store.Purge()
    see("Passer" .. (Store.CHUNK_PEOPLE + 50), 5, "Durotar")   -- zone 1 is Durotar now
    for _ = 1, 5 do M.__fireTimers() end
    assertTrue(got ~= nil, "it ended")
    -- red under: the capitals' ids read once, at the start
    assertEqual(zonesOf("Passer" .. (Store.CHUNK_PEOPLE + 50)), "nameplate@Durotar")
end))

test("storeclean_refused: not in combat, in test mode or with the addon off, and a stand-down drops it", function()
    local iNS, m = T.enableAddon()
    -- the prune the stand-up arms goes by the clock, and T0 grows old
    m.time = function(t) if t then return os.time(t) end return T0 end
    local S, SC = iNS.Store, iNS.StoreClean
    for i = 1, S.CHUNK_PEOPLE + 5 do
        S.Record{ name = "Passer" .. i, zone = "Orgrimmar", source = "nameplate", t = T0 }
    end
    local called = 0
    local function done() called = called + 1 end
    local function refused(why)
        m.__resetPrinted()
        assertFalse(SC.Run(done), why)
        assertFalse(SC.Count(done), why)
        assertEqual(#m.__printed(), 2, why .. ": one line each")
    end
    m.InCombatLockdown = function() return true end
    refused("combat")
    m.InCombatLockdown = function() return false end
    iNS.ToggleTestMode()
    refused("test mode")
    iNS.ToggleTestMode()
    assertTrue(SC.Run(done))
    iNS.SetByPath("enabled", false)
    refused("disabled")
    iNS.SetByPath("enabled", true)
    assertEqual(called, 0)
    assertTrue(SC.Run(done), "the one the stand-down dropped is not still working")
    for _ = 1, 5 do m.__fireTimers() end
    assertEqual(called, 1)
    assertEqual(S.Stats().people, 0, "and a second run finds the rest")
end)
