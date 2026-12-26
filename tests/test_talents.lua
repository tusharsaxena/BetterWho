-- tests/test_talents.lua: another player's talents one by one: the ranks read during an inspect and the
-- layout kept once (modules/Talents.lua, core/CompatInspect.lua), and what the cards draw of them.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local Store, Inspect, Talents = NS.Store, NS.Inspect, NS.Talents
local T0 = 1800000000
local HELM = "|cffa335ee|Hitem:19019::::::::60:::::|h[Crown]|h|r"
local A, B = "Player-1-0A", "Player-1-0B"
local addon = NS.addon
local LAYOUT = T.forever and "HUNTER" or "HUNTER:253"

local function key(name) return Store.Key(name or "Sefa", "Argent Dawn") end

local function unitRow(over)
    local u = { name = "Sefa", realm = "Argent Dawn", guid = A, level = 60, class = "Hunter", classToken = "HUNTER",
        race = "Troll", sex = 3, items = { [1] = HELM }, ilvl = 62, spec = 253, talents = "CkEAAAAA" }
    for k, v in pairs(over or {}) do u[k] = v end
    return u
end

-- GetNodeInfo's answer for one node: `at` = { tree, x, y }, a tree of WoW Forever being a group and one of
-- Retail a currency (101 the class's, 102 the specialization's).
local function node(id, tree, x, y, rank, max, more)
    local n = { ID = id, posX = x, posY = y, activeRank = rank, ranksPurchased = rank, maxRanks = max,
        entryIDs = { id }, groupIDs = { 900, tree }, cost = 100 + tree, isVisible = true }
    for k, v in pairs(more or {}) do n[k] = v end
    return n
end

-- Two trees on a grid of 600, the first's columns 1, 2 and 4, a pixel off in one place.
local function build()
    return { trees = { { name = "Beast Mastery", icon = 1, points = 7 }, { name = "Survival", icon = 2, points = 3 } },
        nodes = {
            node(11, 1, 1200, 300, 5, 5), node(12, 1, 1802, 300, 2, 5), node(13, 1, 3000, 900, 0, 2),
            node(21, 2, 6000, 300, 3, 3), node(22, 2, 6600, 1500, 0, 1, { entryIDs = { 220, 221 } }),
        } }
end

local clock
local function fresh(fn)
    return function()
        local before = Store.Attach({})
        Inspect.Reset()
        NS.InspectStats.Reset()
        addon:CancelAllTimers()
        clock = 100
        local real = { now = Inspect.now, stamp = Inspect.stamp, combat = M.InCombatLockdown, nodes = Talents.NODES,
            build = M.GetBuildInfo }
        Inspect.now = function() return clock end
        Inspect.stamp = function() return T0 + clock end
        M.__inspect, M.__nodeReads = build(), 0
        M.GetBuildInfo = function() return "1.0", "777" end
        local ok, err = pcall(fn)
        for k in pairs(M.__units) do M.__units[k] = nil end
        M.__inspect = {}
        Inspect.now, Inspect.stamp, M.InCombatLockdown = real.now, real.stamp, real.combat
        Talents.NODES, M.GetBuildInfo, M.SetItemRef = real.nodes, real.build, nil
        Inspect.Reset()
        NS.InspectStats.Reset()
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function send(unit)
    clock = clock + 60
    Inspect.Request(unit or "target", true)
    Inspect.Pump()
end

local function ready(guid)
    addon.OnInspectHonor(addon, "INSPECT_HONOR_UPDATE")
    addon.OnInspectReady(addon, "INSPECT_READY", guid or A)
    M.__fireTimers()
end

local function inspect(guid, unit)
    send(unit)
    ready(guid)
end

local function ins(name) return Store.Person(key(name)).inspect end

test("talents_read: every rank is packed on the inspect, the layout kept once on its own grid", fresh(function()
    M.__units.target = unitRow()
    inspect()
    assertEqual(ins().ranks, "11:5,12:2,21:3")
    local layout = Store.TalentLayout(LAYOUT)
    assertEqual(layout.build, "777")
    assertEqual(#layout.nodes, 5)
    assertEqual(layout.trees[1].name, T.forever and "Beast Mastery" or NS.Compat.ClassName("HUNTER"))
    local at = {}
    for _, n in ipairs(layout.nodes) do at[n.id] = n end
    assertEqual(at[11].tree .. ":" .. at[11].col .. ":" .. at[11].row, "1:1:1")
    -- red under: columns counted off rather than measured, or a pixel of jitter taken for a step
    assertEqual(at[12].col, 2)
    assertEqual(at[13].tree .. ":" .. at[13].col .. ":" .. at[13].row, "1:4:2")
    assertEqual(at[21].tree .. ":" .. at[21].col, "2:1")
    assertEqual(at[12].max, 5)
    assertEqual(at[12].spell, 12)
    assertEqual(at[12].icon, NS.Compat.InspectEntry and select(2, NS.Compat.InspectEntry(-1, 12)))
    assertEqual(at[22].entries[221].spell, 221, "a choice keeps both its talents")
end))

test("talents_read: the next of the class costs only the layout's nodes, a new build all of them again", fresh(function()
    M.__units.target = unitRow()
    inspect()
    local entries, real = 0, M.C_Traits.GetEntryInfo
    M.C_Traits.GetEntryInfo = function(...) entries = entries + 1 return real(...) end
    local ok, err = pcall(function()
        M.__units.target = unitRow{ name = "Zul", guid = B }
        M.__inspect.nodes[1].activeRank = 1
        M.__inspect.nodes[5].activeRank, M.__inspect.nodes[5].activeEntry = 1, { entryID = 221, rank = 1 }
        inspect(B)
        assertEqual(ins("Zul").ranks, "11:1,12:2,21:3,22:1:221")
        -- red under: a layout read for every player
        assertEqual(entries, 0)
        M.GetBuildInfo = function() return "1.1", "778" end
        inspect(B)
        assertTrue(entries > 0)
        assertEqual(Store.TalentLayout(LAYOUT).build, "778")
    end)
    M.C_Traits.GetEntryInfo = real
    if not ok then error(err, 0) end
end))

test("talents_read: a frame's share at a time, and another's inspect in between ends it", fresh(function()
    Talents.NODES = 2
    M.__units.target = unitRow()
    inspect()
    assertEqual(M.__nodeReads, 2)
    assertEqual(ins().ranks, nil)
    assertTrue(ins().trees ~= nil, "the split is stored at once")
    M.__fireTimers()
    M.__fireTimers()
    assertEqual(ins().ranks, "11:5,12:2,21:3")
    assertEqual(Inspect.QueueState().inFlight, nil, "and the flight ends")
    -- someone else is inspected half way through
    M.__units.target = unitRow{ name = "Zul", guid = B }
    inspect(B)
    Inspect.OnNotifyInspect()
    local before = M.__nodeReads
    for _ = 1, 4 do M.__fireTimers() end
    -- red under: the rest read from another player's config
    assertEqual(M.__nodeReads, before)
    assertEqual(ins("Zul").ranks, nil)
    assertTrue(ins("Zul").trees ~= nil)
end))

test("talents_read: the PvP figures that come in between two frames of the ranks are kept", fresh(function()
    Talents.NODES = 2
    M.__inspect.kills = 77
    M.__units.target = unitRow()
    send()
    addon.OnInspectReady(addon, "INSPECT_READY", A)
    M.__fireTimers()
    assertEqual(ins().ranks, nil, "the ranks are half read")
    addon.OnInspectHonor(addon, "INSPECT_HONOR_UPDATE")
    for _ = 1, 6 do M.__fireTimers() end
    assertEqual(ins().ranks, "11:5,12:2,21:3")
    assertEqual(Inspect.QueueState().inFlight, nil)
    -- red under: a flight that ends on an update nobody read
    assertEqual(ins().pvp and ins().pvp.kills, 77)
end))

test("talents_read: someone forgotten while the ranks are read is not stored again", fresh(function()
    for _, how in ipairs({ "Forget", "Purge" }) do
        Talents.NODES = 2
        M.__units.target = unitRow()
        inspect()
        assertTrue(ins() ~= nil)
        Store[how](key())
        for _ = 1, 6 do M.__fireTimers() end
        -- red under: a later store of the same read
        assertEqual(Store.Person(key()), nil, how)
        assertEqual(Inspect.QueueState().inFlight, nil, how)
        Talents.NODES = 40
        inspect()
        assertEqual(ins().ranks, "11:5,12:2,21:3", "a new inspect stores them")
        Store.Forget(key())
    end
end))

test("talents_read: a secret or a missing piece keeps the split and no node", fresh(function()
    M.__units.target = unitRow()
    M.__inspect.nodes[2].activeRank = T.secret(2)
    inspect()
    assertEqual(ins().ranks, nil)
    assertEqual(Store.TalentLayout(LAYOUT), nil, "nor half a layout")
    local shown = Talents.For(key())
    assertEqual(#shown.trees, 2)
    assertEqual(#shown.trees[1].nodes, 0)
    M.__inspect.nodes = nil
    inspect()
    assertEqual(ins().ranks, nil)
end))

test("talents_store: ranks outlive a read without them only while the split is the same", fresh(function()
    local who = { name = "Sefa", realm = "Argent Dawn", class = "HUNTER" }
    local function put(t, points, ranks, more)
        local data = { t = t, ilvl = 60, spec = 253, ranks = ranks, trees = points and { { name = "A", points = points } } }
        for k, v in pairs(more or {}) do data[k] = v end
        Store.SetInspect(who, data)
    end
    put(T0, 5, "11:5")
    put(T0 + 1, 5)
    assertEqual(ins().ranks, "11:5")
    put(T0 + 2, nil)
    assertEqual(ins().ranks, "11:5", "trees and ranks both kept")
    -- red under: old ranks under a new split
    put(T0 + 3, 6)
    assertEqual(ins().ranks, nil)
    put(T0 + 4, 6, "11:6")
    put(T0 + 5, nil, nil, { spec = 254 })
    assertEqual(ins().ranks, nil, "another specialization")
    put(T0 + 6, 6, T.secret("11:6"))
    assertEqual(ins().ranks, nil)
end))

test("talents_store: another loadout drops the ranks kept, and ranks nobody read again keep their own date", fresh(function()
    local function read(points)
        M.__units.target = unitRow{ talents = points }
        clock = clock + 60
        Talents.NODES = 2
        Inspect.Request("target", true)
        Inspect.Pump()
        ready()
        Inspect.OnNotifyInspect()   -- another addon's inspect ends the ranks' read
        for _ = 1, 4 do M.__fireTimers() end
        Talents.NODES = 40
    end
    M.__units.target = unitRow{ talents = "AAA" }
    inspect()
    local first = T0 + clock
    read("AAA")
    assertEqual(ins().ranks, "11:5,12:2,21:3", "the same loadout")
    assertEqual(ins().treesT, T0 + clock)
    assertEqual(Talents.For(key()).t, first, "the talents drawn are the first read's")
    read("BBB")
    -- red under: a split taken for the build
    assertEqual(ins().ranks, nil)
    assertEqual(#Talents.For(key()).trees[1].nodes, 0)
    assertEqual(Talents.For(key()).t, T0 + clock, "the split is today's")
    -- no loadout to compare: kept, under the date they were read
    M.__units.target = unitRow{ talents = false }
    inspect()
    first = T0 + clock
    read(false)
    assertEqual(ins().ranks, "11:5,12:2,21:3")
    assertEqual(Talents.For(key()).t, first)
    read("CCC")
    read("CCC")
    -- red under: a loadout that matches the last read's taken for the ranks' own
    assertEqual(Talents.For(key()).t, first)
    inspect()
    assertEqual(Talents.For(key()).t, T0 + clock)
end))

test("talents_store: another character of the same name takes over nothing", fresh(function()
    local function put(guid, data)
        data.ilvl = 60
        Store.SetInspect({ name = "Sefa", realm = "Argent Dawn", class = "HUNTER", guid = guid }, data)
    end
    local full = { t = T0, spec = 253, talents = "AAA", trees = { { name = "A", points = 5 } }, ranks = "11:5",
        pvp = { kills = 9 }, items = { [1] = HELM } }
    put(A, full)
    Store.SetStatistics({ name = "Sefa", realm = "Argent Dawn", guid = A }, { t = T0, values = { [588] = 289 } })
    put(nil, { t = T0 + 1, spec = 253 })
    assertEqual(ins().pvp.kills, 9, "a read that names no GUID is the same person's")
    -- a sighting of the new one has moved the person's GUID before the inspect
    Store.Record({ name = "Sefa", realm = "Argent Dawn", guid = B, zone = "Durotar", source = "target", t = T0 + 2 })
    local at, last = Store.LastInspect(B)
    assertEqual(at, key())
    -- red under: the old one's inspect counting as this one's, so that they are not inspected
    assertEqual(last, nil)
    assertEqual(Store.StatisticsAt(B), nil)
    put(B, { t = T0 + 3, spec = 253, slots = { [1] = "pending" } })
    local i = ins()
    assertEqual(i.trees, nil)
    assertEqual(i.ranks, nil)
    assertEqual(i.pvp, nil)
    assertEqual(i.talents, nil)
    assertEqual(i.items[1], nil)
    assertEqual(Store.Statistics(key()), nil, "nor the statistics")
    assertTrue(select(2, Store.LastInspect(B)) ~= nil)
end))

test("talents_for: the headline, the split and every talent of each tree", fresh(function()
    M.__units.target = unitRow()
    inspect()
    local s = Talents.For(key())
    assertEqual(s.class, "HUNTER")
    assertEqual(s.t, T0 + clock)
    local class = NS.Compat.ClassName("HUNTER")
    if T.forever then
        assertEqual(s.headline, class .. " 7/3")
        assertEqual(s.trees[1].name, "Beast Mastery")
    else
        assertEqual(s.headline, (NS.Compat.SpecName(253) or s.trees[2].name or "") .. (s.trees[2].name and " " or "") .. class)
    end
    assertEqual(s.trees[1].points, 7)
    assertEqual(#s.trees[1].nodes, 3)
    assertEqual(#s.trees[2].nodes, 2)
    local n = s.trees[1].nodes[1]
    assertEqual(n.rank .. "/" .. n.max .. " at " .. n.col .. "," .. n.row, "5/5 at 1,1")
    assertEqual(n.spell, 11)
    assertEqual(s.trees[1].nodes[3].rank, 0, "an untaken talent is there too")
    -- a build from before ranks were kept: the split, no made-up zeros
    ins().ranks = nil
    assertEqual(#Talents.For(key()).trees[1].nodes, 0)
    ins().trees = nil
    assertEqual(Talents.For(key()), nil)
    assertEqual(Talents.For("nobody"), nil)
end))

test("talents_for: ranks a later layout does not hold are not known, never a talent at 0", fresh(function()
    M.__units.target = unitRow()
    inspect()
    assertEqual(#Talents.For(key()).trees[1].nodes, 3)
    -- a patch gives a talent another number, and the next of the class brings the new layout
    M.GetBuildInfo = function() return "1.1", "778" end
    M.__inspect.nodes[1].ID = 99
    M.__units.target = unitRow{ name = "Zul", guid = B }
    inspect(B)
    assertEqual(#Talents.For(key("Zul")).trees[1].nodes, 3)
    local s = Talents.For(key())
    -- red under: the old number drawn as untaken
    assertEqual(#s.trees[1].nodes, 0)
    assertEqual(#s.trees[2].nodes, 0, "half a build is none")
    assertEqual(s.trees[1].points, 7, "the split stays")
    -- a choice given another number, and a rank over the most, as gear can grant
    ins("Zul").ranks = "99:6,22:1:221"
    assertEqual(Talents.For(key("Zul")).trees[1].nodes[1].rank, 6)
    ins("Zul").ranks = "99:5,22:1:777"
    assertEqual(#Talents.For(key("Zul")).trees[2].nodes, 0)
end))

if not T.forever then
    test("talents_retail: a hero tree is the one the player uses, a free node goes where it stands, other specializations' are left out",
        fresh(function()
            M.__inspect.trees[3] = { name = "Pack Leader", points = 1 }
            local real = M.C_Traits.GetSubTreeInfo
            M.C_Traits.GetSubTreeInfo = function(_, id)
                return { ID = id, name = id == 12 and "Pack Leader" or "Dark Ranger", isActive = id == 12, traitCurrencyID = 103 }
            end
            local nodes = M.__inspect.nodes
            nodes[#nodes + 1] = node(31, 3, 4000, 300, 1, 1, { subTreeID = 12 })
            nodes[#nodes + 1] = node(32, 3, 4000, 300, 1, 1, { subTreeID = 11, isVisible = false })
            nodes[#nodes + 1] = node(41, 1, 1200, 1500, 1, 1, { cost = false })
            nodes[#nodes + 1] = node(51, 2, 6000, 900, 0, 1, { isVisible = false })
            nodes[#nodes + 1] = node(-6, 1, 3600, 100, 1, 1)   -- the choice of a hero tree: no spell
            local ok, err = pcall(function()
                M.__units.target = unitRow()
                inspect()
                local trees = Talents.For(key()).trees
                assertEqual(#trees[1].nodes, 4)
                assertEqual(#trees[2].nodes, 2)
                assertEqual(#trees[3].nodes, 1)
                assertEqual(trees[3].nodes[1].spell, 31)
            end)
            M.C_Traits.GetSubTreeInfo = real
            if not ok then error(err, 0) end
        end))
end

test("talents_open: the game's own window by the talentbuild link, never in combat, never without a build", fresh(function()
    local opened = {}
    M.SetItemRef = function(...) opened[#opened + 1] = { ... } end
    M.__units.target = unitRow()
    inspect()
    Store.Person(key()).level = 60
    assertTrue(Talents.CanOpenInGame(key()))
    assertTrue(Talents.OpenInGame(key()))
    assertEqual(opened[1][1], "talentbuild:253:60:CkEAAAAA")
    assertTrue(opened[1][2]:find("|Htalentbuild:253:60:CkEAAAAA|h", 1, true) ~= nil)
    M.InCombatLockdown = function() return true end
    -- red under: a protected window opened in combat
    assertEqual(Talents.OpenInGame(key()), false)
    M.InCombatLockdown = function() return false end
    ins().talents = nil
    assertEqual(Talents.CanOpenInGame(key()), false)
    assertEqual(Talents.OpenInGame(key()), false)
    assertEqual(Talents.CanOpenInGame("nobody"), false)
    assertEqual(#opened, 1)
end))
