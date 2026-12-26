-- tests/test_ratings.lua: modules/StoreNotes.lua (ratings, automatic role tags and what they keep),
-- core/Stars.lua, core/CompatGroup.lua and the message modules/Groups.lua sends after a pass (BetterWho#6).
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store = NS.Store
local T0 = 1800000000
local KEY = Store.Key("Sefa", "Argent Dawn")

local function fresh(fn)
    return function()
        local before = Store.Attach({})
        local ok, err = pcall(fn)
        for k in pairs(M.__units) do M.__units[k] = nil end
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function seen()
    Store.Record({ name = "Sefa", realm = "Argent Dawn", guid = "Player-1-0A", class = "PRIEST", zone = "Durotar",
        source = "target", t = T0 })
end

test("ratings_set: one to five whole stars, cleared with none, anything else refused", fresh(function()
    seen()
    assertEqual(Store.Rating(KEY), nil)
    assertTrue(Store.SetRating(KEY, 4))
    assertEqual(Store.Rating(KEY), 4)
    for _, bad in ipairs({ 6, -1, 2.5, "4", 0 / 0 }) do
        -- red under: a rating no row of stars can show
        assertFalse(Store.SetRating(KEY, bad))
    end
    assertEqual(Store.Rating(KEY), 4)
    assertTrue(Store.SetRating(KEY, 0))
    assertEqual(Store.Rating(KEY), nil)
    assertTrue(Store.SetRating(Store.Key("Nobody", "Argent Dawn"), nil))
    assertEqual(Store.Person(Store.Key("Nobody", "Argent Dawn")), nil, "clearing makes nobody")
end))

test("ratings_kept: a rating survives Purge and the prune, a role tag alone does neither", fresh(function()
    seen()
    Store.AddRoleTag(KEY, "HEALER")
    Store.Purge()
    -- red under: everyone ever grouped with kept for good by a tag nobody typed
    assertEqual(Store.Person(KEY), nil)
    seen()
    Store.AddRoleTag(KEY, "HEALER")
    Store.SetRating(KEY, 5)
    Store.Purge()
    assertEqual(Store.Rating(KEY), 5)
    assertEqual(Store.Person(KEY).tags[1].auto, "HEALER")
    repeat until Store.Prune(T0 + 5000 * 86400, 1000)
    assertEqual(Store.Rating(KEY), 5)
end))

test("role_tags: once per role, never beside the same word, never again once removed", fresh(function()
    assertFalse(Store.AddRoleTag(KEY, "TANK"), "nobody is made for a role")
    seen()
    assertTrue(Store.AddRoleTag(KEY, "HEALER"))
    assertFalse(Store.AddRoleTag(KEY, "HEALER"))
    assertTrue(Store.AddRoleTag(KEY, "DAMAGER"))
    assertFalse(Store.AddRoleTag(KEY, "NONE"))
    local tags = Store.Person(KEY).tags
    assertEqual(#tags, 2)
    assertEqual(tags[2].text, "DPS")
    Store.RemoveTag(KEY, 1)
    -- red under: a tag that comes back at the next group
    assertFalse(Store.AddRoleTag(KEY, "HEALER"))
    Store.AddTag(KEY, "tank", "good")
    assertFalse(Store.AddRoleTag(KEY, "TANK"))
    assertEqual(#Store.Person(KEY).tags, 2)
end))

test("stars_row: a click rates, a click on the last star clears, a hover previews", fresh(function()
    local got
    local row = NS.Stars.New(UIParent, 16, function(n) got = n end)
    row:Set(3)
    assertEqual(row.value, 3)
    row.stars[5]:__fire("OnClick", "LeftButton")
    assertEqual(got, 5)
    assertEqual(row.value, 3, "the owner sets what was stored")
    row.stars[3]:__fire("OnClick", "LeftButton")
    assertEqual(got, 0)
    row:Set(nil)
    assertEqual(row.value, 0)
    assertEqual(NS.Stars.Text(nil, 12), "")
    local _, n = NS.Stars.Text(4, 12):gsub("|T", "")
    assertEqual(n, 5)
end))

test("compat_group: a role, a spec's role and the sort of instance, plain values only", fresh(function()
    local Compat, ctx = NS.Compat, M.__context
    M.__units.party1 = { name = "Sefa", role = "TANK" }
    assertEqual(Compat.UnitRole("party1"), "TANK")
    M.__units.party1.role = "NONE"
    assertEqual(Compat.UnitRole("party1"), nil)
    assertEqual(Compat.UnitRole(nil), nil)
    local inside, kind, map = ctx.inInstance, ctx.instanceType, ctx.instanceMapID
    for given, want in pairs({ party = "dungeon", raid = "raid", pvp = "battleground", arena = "battleground", scenario = "dungeon" }) do
        ctx.inInstance, ctx.instanceType, ctx.instanceMapID = true, given, 409
        local k, id = Compat.InstanceKind()
        assertEqual(k, want)
        assertEqual(id, 409)
    end
    ctx.inInstance = false
    assertEqual(Compat.InstanceKind(), nil)
    ctx.inInstance, ctx.instanceType, ctx.instanceMapID = inside, kind, map
end))

test("groups_synced: a full pass tells who is in the group, one still loading does not", fresh(function()
    local target, n = NS.NewBusTarget(), 0
    target:RegisterMessage(NS.MSG.GROUP_SYNCED, function() n = n + 1 end)
    local ctx = M.__context
    local inGroup, size = ctx.inGroup, ctx.groupSize
    NS.Groups.Reset()
    M.__units.party1 = { name = "Sefa", realm = "Argent Dawn", guid = "Player-1-0A", level = 60, class = "Priest", classToken = "PRIEST" }
    ctx.inGroup, ctx.groupSize = true, 2
    NS.Groups.Sync()
    assertEqual(n, 1)
    assertTrue(NS.Groups.Open()[KEY])
    M.__units.party1 = nil
    NS.Groups.Sync()
    -- red under: a zone change that reads as everyone leaving
    assertEqual(n, 1)
    ctx.inGroup, ctx.groupSize = false, 0
    NS.Groups.Sync()
    assertEqual(n, 2)
    assertEqual(next(NS.Groups.Open()), nil)
    ctx.inGroup, ctx.groupSize = inGroup, size
    target:UnregisterAllMessages()
    NS.Groups.Reset()
end))
