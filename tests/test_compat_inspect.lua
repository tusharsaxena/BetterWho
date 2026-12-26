-- tests/test_compat_inspect.lua — core/CompatInspect.lua (a unit's title, guild rank, faction and
-- Mythic+ rating; an inspect's talent trees and PvP figures) and what the store keeps of the first four
-- (modules/Store.lua, modules/Capture.lua), with NS.Store.Titled, the one reader of a stored title.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local Store, Capture, Compat = NS.Store, NS.Capture, NS.Compat
local T0 = 1800000000

local function unitRow(over)
    local u = { name = "Dae'gun", realm = "Argent Dawn", guid = "Player-1-0A", level = 70, class = "Warrior",
        classToken = "WARRIOR", race = "Orc", sex = 2, guild = "Night Watch", guildRank = "Officer",
        pvpName = "Sergeant Dae'gun", faction = "Horde", mplus = 2410 }
    for k, v in pairs(over or {}) do u[k] = v end
    return u
end

local KEY = function() return Store.Key("Dae'gun", "Argent Dawn") end

-- Each case: a fresh store, a held clock, the player in Elwynn Forest; the units, the inspect data and the
-- clock put back after.
local function fresh(fn)
    return function()
        local before, realNow, clock = Store.Attach({}), Capture.now, T0
        local ctx = M.__context
        local zone = ctx.zone
        Capture.now = function() return clock end
        ctx.zone, ctx.faction = "Elwynn Forest", "Horde"   -- the sample people's side
        local ok, err = pcall(fn, function(s) clock = clock + s end)
        for k in pairs(M.__units) do M.__units[k] = nil end
        M.__inspect, ctx.zone, ctx.faction, Capture.now = {}, zone, nil, realNow
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

-- The unit's title pattern when the client answers `full` for the character `name`.
local function title(full, name, first)
    M.__units.target = { name = first or name, guid = "Player-1-0A", pvpName = full }
    return Compat.UnitTitle("target", name)
end

test("compat_title: the name's place in UnitPVPName's answer is a %s, wherever it stands", fresh(function()
    assertEqual(title("Sergeant Zul", "Zul"), "Sergeant %s")
    assertEqual(title("Zul the Explorer", "Zul"), "%s the Explorer")
    assertEqual(title("Zul, Hand of A'dal", "Zul"), "%s, Hand of A'dal")
    assertEqual(title("Zul", "Zul"), false, "the bare name is plainly no title")
    -- red under: a plain find ("Al" is in "Alchemist" first)
    assertEqual(title("Alchemist Al", "Al"), "Alchemist %s")
    -- red under: a % of the client's own left to string.format
    assertEqual(title("100% Zul", "Zul"), "100%% %s")
    assertEqual(title("Somebody Else", "Zul"), nil, "the name is not in it")
    assertEqual(title("", "Zul"), nil)
end))

test("compat_title: on WoW Forever the answer may hold only the first name", fresh(function()
    assertEqual(title("Private Traxex", "Traxex Silentshot", "Traxex"), "Private %s")
    assertEqual(title("Private Traxex Silentshot", "Traxex Silentshot", "Traxex"), "Private %s", "the whole name first")
    assertEqual(title("Traxex", "Traxex Silentshot", "Traxex"), false)
    assertEqual(title("Traxex Silentshot", "Traxex Silentshot", "Traxex"), false)
end))

test("compat_title: a secret answer, a missing API and no unit are unknown", fresh(function()
    local restore = T.kit.installSecretValue(M)
    local ok, err = pcall(function()
        assertEqual(title(T.secret("Sergeant Zul"), "Zul"), nil)
        assertEqual(Compat.UnitTitle(nil, "Zul"), nil)
        local real = M.UnitPVPName
        M.UnitPVPName = nil
        local answer = Compat.UnitTitle("target", "Zul")
        M.UnitPVPName = real
        assertEqual(answer, nil)
    end)
    restore()
    if not ok then error(err, 0) end
end))

test("compat_unit_player: the title, the rank and the faction come with the unit; a rank never without its guild", fresh(function()
    M.__units.target = unitRow()
    local u = Compat.UnitPlayer("target")
    assertEqual(u.title, "Sergeant %s")
    assertEqual(u.guild, "Night Watch")
    assertEqual(u.guildRank, "Officer")
    assertEqual(u.faction, "Horde")
    M.__units.target = unitRow{ guild = T.secret("Night Watch"), guildRank = "Officer", faction = T.secret("Horde") }
    local restore = T.kit.installSecretValue(M)
    u = Compat.UnitPlayer("target")
    restore()
    assertEqual(u.guild, nil)
    assertEqual(u.guildRank, nil)
    assertEqual(u.faction, nil)
end))

test("compat_mplus: Retail's season rating; 0, a secret and a raise are unknown, and WoW Forever is never asked", fresh(function()
    local asked, real = 0, M.C_PlayerInfo.GetPlayerMythicPlusRatingSummary
    M.C_PlayerInfo.GetPlayerMythicPlusRatingSummary = function(u) asked = asked + 1 return real(u) end
    M.__units.target = unitRow()
    assertEqual(Compat.MythicPlusRating("target"), (not T.forever) and 2410 or nil)
    assertEqual(asked, T.forever and 0 or 1)
    M.__units.target.mplus = 0
    assertEqual(Compat.MythicPlusRating("target"), nil)
    M.__units.target.mplus = nil
    assertEqual(Compat.MythicPlusRating("target"), nil, "the call may answer nothing")
    M.C_PlayerInfo.GetPlayerMythicPlusRatingSummary = function() error("boom") end
    assertEqual(Compat.MythicPlusRating("target"), nil)
    M.C_PlayerInfo.GetPlayerMythicPlusRatingSummary = real
end))

-- ── the inspect's trees and PvP figures ─────────────────────────────────────────────────────────

test("compat_trees: each client's trees in order with the points spent", fresh(function()
    assertEqual(Compat.InspectTrees(71, "WARRIOR"), nil, "no valid inspect data")
    if T.forever then
        M.__inspect.trees = { { name = "Protection", icon = 3, points = 0, id = 9, order = 3 },
            { name = "Arms", icon = 1, points = 31, id = 7, order = 1 },
            { name = "Fury", icon = 2, points = 20, id = 8, order = 2 } }
        local trees = Compat.InspectTrees(nil, nil)
        assertEqual(#trees, 3)
        -- red under: the client's list order
        assertEqual(trees[1].name, "Arms")
        assertEqual(trees[1].icon, 1)
        assertEqual(trees[1].points, 31)
        assertEqual(trees[2].points, 20)
        assertEqual(trees[3].points, 0)
        return
    end
    M.__inspect.trees = { { points = 31 }, { points = 30 }, { name = "Slayer", points = 10 } }
    local trees = Compat.InspectTrees(71, "WARRIOR")
    assertEqual(#trees, 3, "class, specialization, hero")
    assertEqual(trees[1].name, Compat.ClassName("WARRIOR"))
    assertEqual(trees[1].points, 31)
    assertEqual(trees[2].points, 30)
    assertEqual(trees[3].name, "Slayer", "the active hero tree alone")
    assertEqual(trees[3].points, 10)
    assertEqual(trees[3].icon, nil, "an atlas is no icon file")
    M.__inspect.trees[3] = nil
    assertEqual(#Compat.InspectTrees(71, "WARRIOR"), 2, "no hero tree yet")
    assertEqual(Compat.InspectTrees(nil, "WARRIOR"), nil, "the specialization is not known")
end))

test("compat_trees: WoW Forever leaves an empty tree out of its answer, which is 0 points", fresh(function()
    if not T.forever then return T.skip("WoW Forever's talent trees") end
    M.__inspect.trees = { { name = "Beast Mastery", points = 31 }, { name = "Marksmanship", points = 0 },
        { name = "Survival", points = 20 } }
    local real = M.C_Traits.GetGroupCurrencyInfo
    local drop
    M.C_Traits.GetGroupCurrencyInfo = function(...)
        local out = {}
        for i, info in ipairs(real(...)) do if not drop[i] then out[#out + 1] = info end end
        return out
    end
    drop = { [2] = true }
    local split = Compat.InspectTrees(nil, "HUNTER")
    drop = { true, true, true }
    local none = Compat.InspectTrees(nil, "HUNTER")
    M.C_Traits.GetGroupCurrencyInfo = real
    -- red under: a tree with no row dropping the whole split
    assertTrue(split ~= nil, "the split is read")
    assertEqual(split[1].points, 31)
    assertEqual(split[2].points, 0)
    assertEqual(split[3].points, 20)
    assertEqual(none, nil, "no point anywhere is no split")
end))

test("compat_trees: one unreadable tree is no split at all, and a sealed table is never indexed", fresh(function()
    local restore = T.kit.installSecretValue(M)
    local ok, err = pcall(function()
        M.__inspect.trees = { { name = "Arms", points = 31 }, { name = "Fury", points = T.secret(20) } }
        assertEqual(Compat.InspectTrees(71, "WARRIOR"), nil)
        M.__inspect.trees[2].points = 20
        assertTrue(Compat.InspectTrees(71, "WARRIOR") ~= nil)
        if T.forever then -- Retail names its trees from the specialization
            M.__inspect.trees[2].name = T.secret("Fury")
            assertEqual(Compat.InspectTrees(71, "WARRIOR"), nil, "a tree with no name")
            M.__inspect.trees[2].name = "Fury"
        end
        local info = setmetatable({}, { __index = function() error("indexed a sealed table") end })
        local real = M.C_Traits.GetConfigInfo
        M.C_Traits.GetConfigInfo = function() return info end
        M.canaccesstable = function(t) return t ~= info end
        local read, answer = pcall(Compat.InspectTrees, 71, "WARRIOR")
        M.C_Traits.GetConfigInfo, M.canaccesstable = real, nil
        assertTrue(read, tostring(answer))
        assertEqual(answer, nil)
    end)
    restore()
    if not ok then error(err, 0) end
end))

test("compat_pvp: the honor level and kills on both clients, the ratings on Retail, a zero rating left out", fresh(function()
    M.__inspect = { honor = 57, kills = 1204, v2 = 1510, v3 = 0, blitz = 1800 }
    local pvp = Compat.InspectPvP()
    assertEqual(pvp.honor, 57)
    assertEqual(pvp.kills, 1204)
    if T.forever then
        assertEqual(pvp.ratings, nil)
    else
        assertEqual(pvp.ratings.v2, 1510)
        assertEqual(pvp.ratings.v3, nil)
        assertEqual(pvp.ratings.rbg, nil)
        assertEqual(pvp.ratings.blitz, 1800)
    end
    M.__inspect = { honor = 1 }
    assertEqual(Compat.InspectPvP().ratings, nil, "no rating at all")
    local real = M.GetInspectHonorData
    M.GetInspectHonorData = nil
    local has, answer = Compat.HasInspectPvP(), Compat.InspectPvP()
    M.GetInspectHonorData = real
    assertEqual(has, false)
    assertEqual(answer, nil)
end))

test("compat_inspect_window: Blizzard's talent window over an inspected player counts as inspecting", fresh(function()
    local unit = "target"
    M.PlayerSpellsFrame = { IsShown = function() return true end, GetInspectUnit = function() return unit end }
    local shown = Compat.IsInspectFrameShown()
    unit = nil
    local own = Compat.IsInspectFrameShown()
    M.PlayerSpellsFrame = nil
    -- red under: a check of InspectFrame alone (our inspect would swap the talents shown)
    assertEqual(shown, true)
    assertEqual(own, false, "the player's own talents")
end))

-- ── what the store keeps ────────────────────────────────────────────────────────────────────────

test("capture_unit_facts: every unit source stores the title, the rank and the faction; the rating not from a nameplate", fresh(function()
    M.__units.nameplate1 = unitRow()
    Capture.FromUnit("nameplate1", "nameplate")
    local p = Store.Person(KEY())
    assertEqual(p.title, "Sergeant %s")
    assertEqual(p.guildRank, "Officer")
    assertEqual(p.faction, "Horde")
    -- red under: a rating asked for at every nameplate
    assertEqual(p.mplus, nil)
    M.__units.target = unitRow()
    assertEqual(Capture.FromUnit("target", "target"), "deduped")
    if T.forever then
        assertEqual(p.mplus, nil)
    else
        assertEqual(p.mplus.score, 2410)
        assertEqual(p.mplus.t, T0)
    end
end))

test("store_unit_facts: a deduped sighting refreshes them, nil never clears, false clears a title", fresh(function(tick)
    M.__units.target = unitRow()
    Capture.FromUnit("target", "target")
    local p = Store.Person(KEY())
    tick(5)
    M.__units.target = unitRow{ pvpName = "Dae'gun the Explorer", guildRank = "Guild Master" }
    assertEqual(Capture.FromUnit("target", "target"), "deduped")
    assertEqual(p.title, "%s the Explorer")
    assertEqual(p.guildRank, "Guild Master")
    -- a /who row knows none of them
    Capture.FromWho({ name = "Dae'gun", realm = "Argent Dawn", level = 70, guild = "Night Watch", zone = "Durotar" })
    assertEqual(p.title, "%s the Explorer")
    assertEqual(p.guildRank, "Guild Master")
    assertEqual(p.faction, "Horde")
    M.__units.target = unitRow{ pvpName = "Someone", faction = "" }
    M.__units.target.guildRank = nil
    Capture.FromUnit("target", "target")
    assertEqual(p.title, "%s the Explorer", "an answer without the name says nothing")
    assertEqual(p.guildRank, "Guild Master")
    assertEqual(p.faction, "Horde")
    M.__units.target = unitRow{ pvpName = "Dae'gun" }
    Capture.FromUnit("target", "target")
    assertEqual(p.title, nil, "the bare name: the title is off")
end))

test("store_guild_rank: another guild, or none, takes the old rank with it", fresh(function(tick)
    M.__units.target = unitRow()
    Capture.FromUnit("target", "target")
    local p = Store.Person(KEY())
    tick(5)
    M.__units.target = unitRow{ guild = "Iron Wolves" }
    M.__units.target.guildRank = nil
    Capture.FromUnit("target", "target")
    -- red under: a rank that outlives its guild
    assertEqual(p.guildRank, nil)
    M.__units.target.guildRank = "Initiate"
    Capture.FromUnit("target", "target")
    assertEqual(p.guildRank, "Initiate")
    Capture.FromWho({ name = "Dae'gun", realm = "Argent Dawn", level = 70, guild = "", zone = "Durotar" })
    assertEqual(p.guildRank, nil, "a known no guild")
    -- a group entry does not write the guild, so its rank counts only for the guild known
    Store.OpenGroup({ name = "Dae'gun", realm = "Argent Dawn", guild = "Iron Wolves", guildRank = "Initiate",
        title = "Private %s", faction = "Horde" }, T0 + 60, nil)
    assertEqual(p.guildRank, nil)
    assertEqual(p.title, "Private %s", "the rest of what the unit shows lands")
end))

test("store_quiet_dedupe: PERSON_UPDATED goes out for a deduped sighting only when something changed", fresh(function(tick)
    local updates = 0
    local target = NS.NewBusTarget()
    target:RegisterMessage(NS.MSG.PERSON_UPDATED, function() updates = updates + 1 end)
    local ok, err = pcall(function()
        M.__units.target = unitRow()
        M.__units.mouseover = unitRow()
        Capture.FromUnit("target", "target")
        assertEqual(updates, 1)
        Capture.FromUnit("mouseover", "mouseover")
        -- red under: a message at every report
        assertEqual(updates, 1, "the same second, the same facts")
        M.__units.mouseover.pvpName = "Dae'gun the Explorer"
        Capture.FromUnit("mouseover", "mouseover")
        assertEqual(updates, 2, "a new title")
        tick(1)
        Capture.FromUnit("mouseover", "mouseover")
        assertEqual(updates, 3, "a later last seen")
    end)
    target:UnregisterAllMessages()
    if not ok then error(err, 0) end
end))

test("store_titled: a stored pattern is filled in by hand, and a damaged one is no title", fresh(function()
    local function titled(pattern, name) return (Store.Titled({ name = "Zul", title = pattern }, name)) end
    assertEqual(titled("Sergeant %s"), "Sergeant Zul")
    assertEqual(titled("100%% %s"), "100% Zul")
    assertEqual(titled("%s the Explorer", "Zul-Area 52"), "Zul-Area 52 the Explorer")
    assertEqual(titled(nil), "Zul")
    -- red under: string.format on what a file holds
    for _, bad in ipairs({ "%d", "%s %s", "%", "Sergeant", "%s %d", "%q %s", "%5s" }) do assertEqual(titled(bad), "Zul") end
    assertEqual(titled(7), "Zul")
    assertEqual(titled("Sergeant %s", "%s%d"), "Sergeant %s%d", "a % in the name stays")
    assertEqual(Store.Titled(nil), nil)
    assertEqual(Store.Titled({}), nil)
end))

test("store_old_person: a person and an inspect from before these fields still read and take new ones", fresh(function()
    local key = KEY()
    local link = "|cffa335ee|Hitem:19019::::::::60:::::|h[Crown]|h|r"
    local old = { key = key, name = "Dae'gun", realm = "Argent Dawn", level = 70, guild = "Night Watch", levels = {},
        guilds = {}, firstSeen = T0 - 9, lastSeen = T0 - 9, inspect = { t = T0 - 9, ilvl = 600, items = { [1] = link }, spec = 71 } }
    Store.Attach({ people = { [key] = old } })
    assertEqual(Store.Titled(old), "Dae'gun")
    assertTrue(Store.Stats().bytes > 0)
    Store.SetInspect({ name = "Dae'gun", realm = "Argent Dawn" }, { t = T0, items = { [1] = link }, spec = 71,
        trees = { { name = "Arms", icon = 1, points = 31 } }, pvp = { honor = 3, kills = 0, ratings = {} } })
    assertEqual(old.inspect.trees[1].points, 31)
    assertEqual(old.inspect.pvp.honor, 3)
    assertEqual(old.inspect.pvp.ratings, nil)
    assertEqual(old.inspect.nearby, nil)
    repeat until Store.Prune(T0, 1000)
    assertTrue(Store.Person(key) ~= nil)
end))
