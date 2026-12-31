-- tests/test_personfacts.lua: modules/PersonFacts.lua, what a person's record says next to the others' and to you, and
-- the data it goes by (defaults/Facts.lua).
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, PF = NS.Store, NS.PersonFacts
local T0, HOUR, DAY = 1800000000, 3600, 86400
local WHO = { name = "Sefa", realm = "Argent Dawn", guid = "Player-1-0A", class = "WARRIOR", level = 60 }
local KEY = Store.Key("Sefa", "Argent Dawn")
local MAX = NS.Compat.MaxLevel()

local function settle(m)
    m = m or M
    for _ = 1, 400 do if m.__fireTimers() == 0 then return end end
end

-- A case on an empty history, everything it touched put back.
local function fresh(fn)
    return function()
        settle()
        local before, kind, own = Store.Attach({}), M.C_Item.GetItemInfoInstant, M.GetAverageItemLevel
        local ctx = {}
        for k, v in pairs(M.__context) do ctx[k] = v end
        local ok, err = pcall(fn)
        for k in pairs(M.__context) do M.__context[k] = nil end
        for k, v in pairs(ctx) do M.__context[k] = v end
        M.C_Item.GetItemInfoInstant, M.GetAverageItemLevel = kind, own
        Store.Attach(before)
        settle()
        if not ok then error(err, 0) end
    end
end

local function person(i, over)
    local who = { name = "Extra" .. i, realm = "Argent Dawn", guid = "Player-9-" .. i, class = "MAGE", level = 60 }
    for k, v in pairs(over or {}) do who[k] = v end
    return who
end

-- `n` inspected players of `level` with the item levels from, from + 1, ...
local function crowd(n, from, level)
    for i = 1, n do
        Store.SetInspect(person(level .. "x" .. i, { level = level }), { t = T0, ilvl = from + i - 1, items = {} })
    end
end

local function seen(who, t, over)
    local s = { zone = "Westfall", source = "target", t = t }
    for k, v in pairs(who) do s[k] = v end
    for k, v in pairs(over or {}) do s[k] = v end
    return Store.Record(s)
end

local function ready()
    PF.Ready()
    settle()
    assertTrue(PF.Ready(), "the counts are there")
end

-- ── the item level ───────────────────────────────────────────────────────────────────────────

test("facts_rank: the color is the share of the inspected players of the same level who are lower", fresh(function()
    crowd(99, 100, 60)
    crowd(40, 1, 30)   -- another level's, which never count
    ready()
    -- of 100 players with him, `lower` are lower
    for _, c in ipairs({ { 0, "gray" }, { 9, "gray" }, { 10, "white" }, { 35, "white" }, { 36, "green" }, { 60, "green" },
        { 61, "yellow" }, { 80, "yellow" }, { 81, "orange" }, { 95, "orange" }, { 96, "red" } }) do
        Store.SetInspect(WHO, { t = T0, ilvl = 100 + c[1] + 0.2, items = {} })
        local r = PF.Rank(KEY)
        -- red under: players of level 30 counted in (every level 60 orange or red), or a band's edge on the other side
        assertEqual(r.band .. " of " .. r.of, c[2] .. " of 100", c[1] .. " lower")
        assertEqual(math.floor(r.share * 100 + 0.5), c[1])
    end
    for _, band in ipairs({ "gray", "white", "green", "yellow", "orange", "red" }) do
        assertTrue(NS.SkinColor(PF.RankToken(band)) ~= nil, band .. " has a color in the skin")
    end
end))

test("facts_rank: white with fewer than 20 of the level, and until the counts are there", fresh(function()
    crowd(18, 1, 60)
    Store.SetInspect(WHO, { t = T0, ilvl = 99, items = {} })
    ready()
    -- red under: the best of three players red
    assertEqual(PF.Rank(KEY).band .. PF.Rank(KEY).of, "white19")
    Store.SetInspect(person(20), { t = T0, ilvl = 5, items = {} })
    assertEqual(PF.Rank(KEY).band .. PF.Rank(KEY).of, "orange20", "one more inspect, and nobody is walked again")
    Store.Attach(Store.Attach({}))
    assertEqual(PF.Rank("nobody"), nil)
    Store.SetInspect(person(21), { t = T0, items = { [1] = "|Hitem:1:::|h" } })
    assertEqual(PF.Rank(Store.Key("Extra21", "Argent Dawn")), nil, "an inspect that named no item level")
end))

test("facts_counts: a hover never walks everyone; one who changes is counted again, one forgotten goes", fresh(function()
    for i = 1, 5 do seen(person(i), T0, { guild = "Sample Company" }) end
    seen(person(6, { guid = false }), T0, { guild = "Sample Company", source = "who" })
    seen(WHO, T0, { guild = "Sample Company" })
    local walks, real = 0, Store.PeopleWalker
    Store.PeopleWalker = function() walks = walks + 1 return real() end
    local ok, err = pcall(function()
        PF.Ready()
        -- red under: a history of 30,000 read while the tooltip is drawn
        assertEqual(PF.GuildMet(KEY), nil, "no answer while they are being counted")
        settle()
        assertEqual(PF.GuildMet(KEY).n, 6, "a /who row alone is nobody you met")
        local before = walks
        seen(person(1), T0 + HOUR, { guild = "Mock Brigade" })
        Store.Forget(Store.Key("Extra2", "Argent Dawn"))
        assertEqual(PF.GuildMet(KEY).n, 4)
        assertEqual(walks, before, "counted from the change alone")
        Store.Changed(nil)
        assertEqual(PF.GuildMet(KEY).n, 4, "the old counts answer until the new are there")
        settle()
        assertEqual(walks, before + 1, "a change to everyone has them walked again")
    end)
    Store.PeopleWalker = real
    if not ok then error(err, 0) end
end))

test("facts_order: the counts are right before anyone hears of a change, and a walk begun on it is finished", fresh(function()
    for i = 1, 5 do seen(person(i), T0, { guild = "Sample Company" }) end
    crowd(18, 1, 60)
    seen(WHO, T0)
    Store.SetInspect(WHO, { t = T0, ilvl = 99, items = {} })
    ready()
    -- a card that hears first of all: what it would paint as the message goes out
    local heard, told = {}, 0
    local send, target = NS.bus.SendMessage, NS.NewBusTarget()
    target:RegisterMessage(NS.MSG.FACTS_READY, function() told = told + 1 end)
    NS.bus.SendMessage = function(self, msg, key)
        if msg == NS.MSG.PERSON_UPDATED then
            PF.Ready()
            local met, rank = PF.GuildMet(KEY), PF.Rank(KEY)   -- neither in the sample world
            heard[#heard + 1] = (rank and rank.band or "") .. (met and met.n or 0)
        end
        return send(self, msg, key)
    end
    local ok, err = pcall(function()
        Store.SetInspect(person(20), { t = T0, ilvl = 5, items = {} })
        -- red under: the counts kept by a listener of the same message, which half the time hears it after the card
        assertEqual(heard[#heard], "orange0", "the twentieth inspect")
        seen(WHO, T0 + HOUR, { guild = "Sample Company" })
        assertEqual(heard[#heard], "orange6")
        for _, change in ipairs({ Store.Changed, NS.TestData.Enter, NS.TestData.Exit }) do
            settle()
            told = 0
            change()
            settle()
            -- red under: the walk the card's paint began canceled by the same message, and nobody told
            assertEqual(told, 1)
            assertTrue(PF.Ready())
        end
    end)
    NS.TestData.Exit()
    NS.bus.SendMessage = send
    target:UnregisterAllMessages()
    if not ok then error(err, 0) end
end))

test("facts_gaps: a stored inspect whose level is no number has no enchants checked, and no error", fresh(function()
    Store.SetInspect(WHO, { t = T0, items = { [1] = "|Hitem:1:::|h" }, slots = { [1] = "item", [2] = "empty" } })
    Store.Person(KEY).inspect.level = "60"
    -- red under: a damaged save's text compared with a number, and the card not drawn
    local gaps = PF.Gaps(KEY)
    assertEqual(gaps.empty .. "|" .. gaps.bare .. "|" .. tostring(gaps.checked), "1|0|false")
end))

test("facts_counts: another world's counts never answer, and their arrival is told", fresh(function()
    crowd(30, 1, 60)
    Store.SetInspect(WHO, { t = T0, ilvl = 99, items = {} })
    ready()
    assertEqual(PF.Rank(KEY).band, "red")
    local real = Store.Attach({})
    Store.SetInspect(WHO, { t = T0, ilvl = 99, items = {} })
    -- red under: test mode's people ranked against the real ones
    assertEqual(PF.Rank(KEY).of, 0)
    local told, target = 0, NS.NewBusTarget()
    target:RegisterMessage(NS.MSG.FACTS_READY, function() told = told + 1 end)
    settle()
    target:UnregisterAllMessages()
    assertEqual(told, 1)
    assertEqual(PF.Rank(KEY).of, 1)
    Store.Attach(real)
end))

test("facts_counts: stood down they are dropped, and nothing is walked", function()
    local iNS, m = T.enableAddon()
    -- the prune the stand-up arms goes by the clock, and T0 grows old
    m.time = function(t) if t then return os.time(t) end return T0 end
    settle(m)
    iNS.Store.SetInspect(WHO, { t = T0, ilvl = 60, items = {} })
    iNS.PersonFacts.Ready()
    settle(m)
    assertTrue(iNS.PersonFacts.Ready())
    iNS.SetByPath("enabled", false)
    -- red under: counts that missed what changed while the addon was off
    assertFalse(iNS.PersonFacts.Ready())
    settle(m)
    assertFalse(iNS.PersonFacts.Ready(), "nor started then")
    iNS.SetByPath("enabled", true)
    iNS.PersonFacts.Ready()
    settle(m)
    assertTrue(iNS.PersonFacts.Ready())
end)

test("facts_against: their item level against the one you wear, and nothing without either", fresh(function()
    M.GetAverageItemLevel = function() return 70, 52.6 end
    assertEqual(PF.Against(KEY), nil)
    Store.SetInspect(WHO, { t = T0, ilvl = 57.4, items = {} })
    local r = PF.Against(KEY)
    -- red under: your bags' best (70) in place of what you wear
    assertEqual(r.diff .. "," .. r.theirs .. "," .. r.yours, "4,57,53")
    local undo = T.kit.installSecretValue(M)
    M.GetAverageItemLevel = function() return T.secret(70), T.secret(52) end
    local secret = PF.Against(KEY)
    undo()
    assertEqual(secret, nil, "a secret one is compared with nothing")
    M.GetAverageItemLevel = nil
    assertEqual(PF.Against(KEY), nil)
end))

-- ── the gear ─────────────────────────────────────────────────────────────────────────────────

-- The client's item data by item id: { equip location, class, subclass }.
local ITEMS = { [1] = { "INVTYPE_HEAD", 4, 1 }, [2] = { "INVTYPE_WEAPON", 2, 7 }, [3] = { "INVTYPE_2HWEAPON", 2, 8 },
    [4] = { "INVTYPE_SHIELD", 4, 6 }, [5] = { "INVTYPE_HOLDABLE", 4, 0 }, [6] = { "INVTYPE_RANGED", 2, 2 },
    [7] = { "INVTYPE_RANGEDRIGHT", 2, 19 }, [8] = { "INVTYPE_2HWEAPON", 2, 20 }, [9] = { "INVTYPE_RELIC", 4, 7 } }
local function itemData()
    M.C_Item.GetItemInfoInstant = function(link)
        local it = ITEMS[tonumber(link:match("item:(%d+)"))]
        if it then return 1, "", "", it[1], 1, it[2], it[3] end
    end
end
local function link(id, enchant) return ("|cffffffff|Hitem:%d:%s::::::|h[Sample]|h|r"):format(id, enchant or "") end

-- Every slot worn and enchanted, but as `over` says: { [slot] = a link, or "empty" / "pending" }.
local function wear(over, level)
    local items, slots = {}, {}
    for _, slot in ipairs(NS.Inspect.GEAR_SLOTS) do
        local v = over[slot] or link(slot == 16 and 2 or slot == 17 and 2 or slot == 18 and 6 or 1, "1900")
        if v == "empty" or v == "pending" then slots[slot] = v else items[slot], slots[slot] = v, "item" end
    end
    local who = {}
    for k, v in pairs(WHO) do who[k] = v end
    who.level = level or MAX
    Store.Forget(KEY)
    Store.SetInspect(who, { t = T0, ilvl = 60, items = items, slots = slots })
    return PF.Gaps(KEY)
end
local function said(g) return g.empty .. " empty, " .. g.bare .. " bare" end

test("facts_gaps: empty slots, and items without an enchant in slots that can have one", fresh(function()
    itemData()
    assertEqual(PF.Gaps(KEY), nil, "nobody")
    assertEqual(said(wear({})), "0 empty, 0 bare")
    local g = wear({ [5] = link(1), [8] = link(1, "0"), [2] = "empty", [7] = "pending" })
    -- red under: a slot still loading called empty, or an enchant field of 0 taken for an enchant
    assertEqual(said(g), "1 empty, 2 bare")
    assertEqual(tostring(g.at[5]) .. tostring(g.at[8]) .. tostring(g.at[2]) .. tostring(g.at[7]), "barebareemptynil")
    -- a belt and trinkets take none on either client; heads, shoulders, rings and the rest go by the client
    assertEqual(said(wear({ [6] = link(1), [13] = link(1), [14] = link(1) })), "0 empty, 0 bare")
    local own = T.forever and { 2, 9, 10, 15 } or { 1, 3, 11, 12 }
    local others = T.forever and { 1, 3, 11, 12 } or { 2, 9, 10, 15 }
    -- red under: one client's list used on the other
    for _, slot in ipairs(own) do assertEqual(said(wear({ [slot] = link(1) })), "0 empty, 1 bare", slot) end
    for _, slot in ipairs(others) do assertEqual(said(wear({ [slot] = link(1) })), "0 empty, 0 bare", slot) end
end))

test("facts_gaps: a missing enchant counts at the level cap alone, by the level they had at the inspect", fresh(function()
    itemData()
    local g = wear({ [5] = link(1), [2] = "empty" }, 59)
    -- red under: every leveling player flagged
    assertEqual(said(g) .. tostring(g.checked), "1 empty, 0 barefalse")
    seen(WHO, T0 + DAY, { level = MAX })
    assertEqual(PF.Gaps(KEY).bare, 0, "at the cap since, and not looked at again")
    assertEqual(wear({ [5] = link(1) }, T.forever and 60 or MAX).bare, 1)
end))

test("facts_gaps: the hands go by what they hold", fresh(function()
    itemData()
    -- red under: every two-handed fighter with an empty slot
    assertEqual(said(wear({ [16] = link(3, "1"), [17] = "empty" })), "0 empty, 0 bare")
    assertEqual(said(wear({ [16] = link(2, "1"), [17] = "empty" })), "1 empty, 0 bare")
    assertEqual(said(wear({ [16] = "empty", [17] = "empty" })), "2 empty, 0 bare")
    assertEqual(said(wear({ [16] = "pending", [17] = "empty" })), "0 empty, 0 bare", "nobody can say yet")
    assertEqual(said(wear({ [16] = link(99), [17] = "empty" })), "0 empty, 0 bare", "an item the client does not know")
    assertEqual(wear({ [16] = link(8) }).bare, 0, "a fishing pole")
    assertEqual(wear({ [16] = link(2) }).bare, 1)
    assertEqual(wear({ [17] = link(2) }).bare, 1)
    local held = T.forever and 1 or 0
    assertEqual(wear({ [17] = link(4) }).bare, held, "a shield")
    assertEqual(wear({ [17] = link(5) }).bare, held, "held in the off hand")
    if T.forever then
        assertEqual(wear({ [18] = link(6) }).bare, 1, "a bow takes a scope")
        assertEqual(wear({ [18] = link(7) }).bare, 0, "a wand does not")
        assertEqual(wear({ [18] = link(9) }).bare, 0, "nor a relic")
    else
        assertEqual(wear({ [16] = link(6) }).bare, 1, "a bow")
        assertEqual(wear({ [16] = link(7) }).bare, 0, "a wand: nothing says it can")
        assertEqual(said(wear({ [16] = link(6, "1"), [17] = "empty" })), "0 empty, 0 bare", "a bow takes both hands")
    end
end))

test("facts_gaps: an inspect from before the slots were kept says nothing", fresh(function()
    Store.SetInspect(WHO, { t = T0, ilvl = 60, items = { [1] = link(1) } })
    Store.Person(KEY).inspect.slots = nil
    assertEqual(PF.Gaps(KEY), nil)
end))

-- ── the guilds, the levels, the two of you ───────────────────────────────────────────────────

test("facts_left: the guild before the present one, and none for who never changed", fresh(function()
    seen(WHO, T0 - 9 * DAY, { guild = "Sample Marauders" })
    assertEqual(PF.LeftGuild(KEY), nil)
    seen(WHO, T0 - 5 * DAY, { guild = "Sample Vanguard" })
    local r = PF.LeftGuild(KEY)
    assertEqual(r.guild .. "," .. r.t, "Sample Marauders," .. T0 - 5 * DAY)
end))

test("facts_former: another character of the name has only their own past", fresh(function()
    local new = person("", { name = "Sefa" })
    seen(WHO, T0 - 90 * DAY, { guild = "Sample Marauders", level = 20 })
    Store.OpenGroup(WHO, T0 - 90 * DAY, { zone = "Westfall" })
    Store.CloseGroup(KEY, T0 - 89 * DAY)
    Store.AddContact(WHO, { t = T0 - 89 * DAY, kind = "whisper" })
    seen(new, T0 - 2 * DAY, { guild = "Sample Vanguard", level = 58 })
    assertTrue(Store.Person(KEY).former ~= nil)
    -- red under: a stranger who "left" a guild they were never in, or gained 38 levels
    assertEqual(PF.LeftGuild(KEY), nil)
    assertEqual(PF.Leveled(KEY), nil)
    local h = PF.History(KEY)
    assertEqual(h.since .. "," .. h.grouped .. "," .. tostring(h.whispered), T0 - 2 * DAY .. ",0,false")
    seen(new, T0, { guild = "Sample Vanguard", level = 60 })
    assertEqual(PF.Leveled(KEY).gained, 2)
end))

test("facts_levels: the levels gained since you met, and over how long", fresh(function()
    seen(WHO, T0 - 2 * DAY, { level = 21 })
    assertEqual(PF.Leveled(KEY), nil)
    seen(WHO, T0, { level = 24 })
    local r = PF.Leveled(KEY)
    assertEqual(r.gained .. "," .. r.from .. "," .. r.to .. "," .. r.span / DAY, "3,21,24,2")
end))

test("facts_history: known since, groups and whispers", fresh(function()
    assertEqual(PF.History(KEY), nil)
    seen(WHO, T0 - 12 * DAY)
    Store.OpenGroup(WHO, T0 - DAY, { zone = "Westfall" })
    Store.CloseGroup(KEY, T0 - DAY + HOUR)
    Store.AddContact(WHO, { t = T0 - DAY, kind = "trade" })
    local h = PF.History(KEY)
    assertEqual(h.since .. "," .. h.grouped .. "," .. tostring(h.whispered), T0 - 12 * DAY .. ",1,false")
    Store.AddContact(WHO, { t = T0, kind = "whisper" })
    assertEqual(PF.History(KEY).whispered, true)
end))

-- ── the place you are in ─────────────────────────────────────────────────────────────────────

local function inside(map, kind)
    M.__context.inInstance, M.__context.instanceType = true, kind or "party"
    M.__context.instanceName, M.__context.instanceMapID = "Blackrock Spire", map
end

test("facts_here: the bosses of the place you are in they have killed, where the client is sure of them", fresh(function()
    local map, one, other = 229, 1096, 6145
    if not T.forever then map, one, other = 3004, 63539, 63540 end
    local all = T.forever and 2 or 8
    Store.SetInspect(WHO, { t = T0, ilvl = 60, items = {} })
    Store.SetStatistics(WHO, { t = T0, rev = NS.STATISTICS_REV, values = { [98] = 5 } })
    assertEqual(PF.Here(KEY), nil, "outside")
    inside(map)
    local r = PF.Here(KEY)
    assertEqual(r.place .. "," .. r.killed .. "," .. r.all, "Blackrock Spire,0," .. all)
    Store.SetStatistics(WHO, { t = T0, rev = NS.STATISTICS_REV, values = { [one] = 3, [other] = 2 } })
    -- red under: Retail's difficulties of one boss counted as bosses each
    assertEqual(PF.Here(KEY).killed, T.forever and 2 or 1)
    inside(424242)
    assertEqual(PF.Here(KEY), nil, "a place nobody checked")
    inside(map)
    M.__context.instanceMapID = nil
    assertEqual(PF.Here(KEY), nil, "a client that names no map")
    inside(map)
    Store.SetStatistics(WHO, { t = T0, rev = 1, values = { [98] = 5 } })
    -- red under: "0 of 8" from a read that never asked for the bosses
    assertEqual(PF.Here(KEY), nil)
end))

test("facts_places: every boss the client counts belongs to one place, and none to two", function()
    for client, facts in pairs(NS.FACTS) do
        local kinds, at = NS.Statistics.Bosses(NS.STATISTICS[client]), {}
        for map, bosses in pairs(facts.places) do
            for _, ids in ipairs(bosses) do
                for _, id in ipairs(ids) do
                    -- red under: a mistyped id, or one listed under two places
                    assertTrue(kinds[id] ~= nil, client .. " has no boss " .. id)
                    assertEqual(at[id], nil, client .. " " .. id .. " is in two places")
                    at[id] = map
                end
            end
        end
        for id in pairs(kinds) do
            assertTrue(at[id] ~= nil, client .. " has no place for " .. id)
        end
    end
end)

test("facts_compat: the item's kind and your item level, plain or nothing", fresh(function()
    local C = NS.Compat
    itemData()
    local function kind(id) local k, both = C.ItemKind(link(id)) return k .. (both and " both" or "") end
    assertEqual(table.concat({ kind(1), kind(2), kind(3), kind(4), kind(5), kind(6), kind(7), kind(8) }, ", "),
        "other, weapon, weapon both, shield, held, ranged both, wand, pole both")
    assertEqual(C.ItemKind(link(99)), nil)
    assertEqual(C.ItemKind(nil), nil)
    M.C_Item.GetItemInfoInstant = function() error("boom") end
    assertEqual(C.ItemKind(link(1)), nil)
    M.GetAverageItemLevel = function() return 5, 0 end
    assertEqual(C.PlayerItemLevel(), nil, "0 is not known yet")
end))
