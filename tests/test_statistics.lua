-- tests/test_statistics.lua: what is kept and drawn of another player's statistics: the store's packed
-- figures (modules/StoreStats.lua), the numbers the client writes (InspectStats.Parse), the rows
-- (modules/Statistics.lua) and the ids themselves (defaults/Statistics.lua).
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local Store, Statistics, Parse = NS.Store, NS.Statistics, NS.InspectStats.Parse
local T0 = 1800000000
local WHO = { name = "Sefa", realm = "Argent Dawn", guid = "Player-1-0A", class = "HUNTER" }
local BOSS = NS.STATISTICS.retail.bosses.category

local function fresh(fn)
    return function()
        local before = Store.Attach({})
        local ok, err = pcall(fn)
        M.__statistics = {}
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

-- Statistics follow an inspect, so there is one first.
local function put(values, t, who)
    Store.SetInspect(who or WHO, { t = t or T0, ilvl = 60 })
    return Store.SetStatistics(who or WHO, { t = t or T0, values = values })
end

local function texts(list)
    local out = {}
    for i, r in ipairs(list) do out[i] = r.label .. "=" .. r.text end
    return table.concat(out, "; ")
end

-- ── the numbers the client writes ─────────────────────────────────────────────────────────────

test("statistics_parse: counts, with any language's separators", function()
    assertEqual(Parse("289"), 289)
    assertEqual(Parse(" 31,770 "), 31770)
    assertEqual(Parse("1.234.567"), 1234567)
    assertEqual(Parse("31'770"), 31770)
    assertEqual(Parse("31\194\160770"), 31770)
    assertEqual(Parse("31\226\128\175770"), 31770)
    assertEqual(Parse("|cffffffff75|r"), 75)
    assertEqual(Parse(12), 12)
end)

test("statistics_parse: blanks and what is no count answer nothing", function()
    -- red under: a decimal or a mixed separator read as thousands
    for _, v in ipairs({ "--", "", " ", "12.5", "1,23", "1,234.567", "Onyxia", "5 games", "75/300", "1e5" }) do
        assertEqual(Parse(v), nil, "'" .. v .. "'")
    end
    assertEqual(Parse(nil), nil)
    assertEqual(Parse(-1), nil)
end)

test("statistics_parse: money in coins, atlases or letters is copper", function()
    local function coin(name) return "|TInterface\\MoneyFrame\\UI-" .. name .. "Icon:0:0:2:0|t" end
    assertEqual(Parse("4,812" .. coin("Gold") .. " 37" .. coin("Silver") .. " 5" .. coin("Copper")), 48123705)
    assertEqual(Parse("12" .. coin("Silver")), 1200)
    assertEqual(Parse("3|A:coin-gold:12:12|a 4|A:coin-copper:12:12|a"), 30004)
    assertEqual(Parse("4,812g 37s 5c"), 48123705)
    assertEqual(Parse("4812g"), 48120000)
    -- red under: an unknown picture passed over, or a coin with no amount
    assertEqual(Parse("4|TInterface\\Icons\\Temp:0|t"), nil)
    assertEqual(Parse(coin("Gold")), nil)
    assertEqual(Parse("4g 5g"), nil)
    assertEqual(Parse("4g and more"), nil)
end)

-- ── the store ────────────────────────────────────────────────────────────────────────────────

test("statistics_store: packed on the person by id, base 36, and read back", fresh(function()
    local key = put({ [328] = 48120000, [98] = 1204, [107] = 0, [588] = T.secret(3) })
    local p = Store.Person(key)
    assertEqual(p.stats.t, T0)
    assertEqual(p.stats.p, "2q:xg,94:sndmo", "by id; a zero and a secret are left out")
    local back = Store.Statistics(key)
    assertEqual(back.values[328], 48120000)
    assertEqual(back.values[98], 1204)
    assertEqual(back.values[107], nil)
    -- past 32 bits, which tonumber(s, 36) does not hold on Windows
    put({ [328] = 99999999999 }, T0 + 5)
    assertEqual(Store.Statistics(key).values[328], 99999999999)
end))

test("statistics_store: a poorer read keeps what it has no answer for, an empty one stores nothing", fresh(function()
    local key = put({ [328] = 500, [98] = 10 })
    assertEqual(put({}, T0 + 10), nil)
    assertEqual(put({ [98] = 0 }, T0 + 10), nil)
    assertEqual(Store.Statistics(key).t, T0)
    put({ [98] = 12 }, T0 + 20)
    local s = Store.Statistics(key)
    -- red under: a read that replaces the whole string
    assertEqual(s.values[328], 500)
    assertEqual(s.values[98], 12)
    assertEqual(s.t, T0 + 20)
    assertEqual(Store.StatisticsAt("Player-1-0A"), T0 + 20)
    assertEqual(Store.StatisticsAt("Player-1-0B"), nil)
end))

test("statistics_store: they go with the person: Forget, and Purge even where a note keeps someone", fresh(function()
    local key = put({ [98] = 10 })
    assertTrue(Store.Forget(key))
    assertEqual(Store.Statistics(key), nil)
    put({ [98] = 10 })
    Store.SetNote(key, "Good tank")
    Store.SetTalentLayout("HUNTER", { build = "1", trees = {}, nodes = {} })
    Store.Purge()
    assertEqual(Store.Person(key).note, "Good tank")
    assertEqual(Store.Statistics(key), nil)
    assertTrue(Store.TalentLayout("HUNTER") ~= nil, "a layout is the game's, not history")
end))

test("statistics_store: nobody without an inspect gets any, so a read still waiting brings nobody back", fresh(function()
    local function late() return Store.SetStatistics(WHO, { t = T0 + 5, values = { [98] = 11 } }) end
    assertEqual(late(), nil)
    local key = put({ [98] = 10 })
    Store.Forget(key)
    -- red under: a write that makes the person it is about
    assertEqual(late(), nil)
    assertEqual(Store.Person(key), nil)
    put({ [98] = 10 })
    Store.SetNote(key, "Good tank")
    Store.Purge()
    assertEqual(late(), nil)
    assertEqual(Store.Statistics(key), nil)
end))

test("statistics_store: another character of the same name starts from nothing", fresh(function()
    local key = put({ [588] = 289, [98] = 1204 })
    local new = { name = "Sefa", realm = "Argent Dawn", guid = "Player-1-0C", class = "HUNTER" }
    Store.Record({ name = "Sefa", realm = "Argent Dawn", guid = new.guid, zone = "Durotar", source = "who", t = T0 + 1 })
    assertEqual(Store.Statistics(key), nil, "gone with the sighting that showed who it is")
    Store.SetInspect(new, { t = T0 + 1, ilvl = 20 })
    Store.SetStatistics(new, { t = T0 + 2, values = { [98] = 3 } })
    local s = Store.Statistics(key)
    -- red under: the old one's kills under the new one's name
    assertEqual(s.values[588], nil)
    assertEqual(s.values[98], 3)
    Store.SetStatistics({ name = "Sefa", realm = "Argent Dawn" }, { t = T0 + 3, values = { [588] = 1 } })
    assertEqual(Store.Statistics(key).values[98], 3, "a read that names no GUID is the same person's")
    -- figures from before the GUID was kept are taken for the person's own
    Store.Person(key).stats.guid = nil
    Store.SetStatistics(new, { t = T0 + 4, values = { [588] = 2 } })
    assertEqual(Store.Statistics(key).values[98], 3)
end))

test("statistics_store: the prune keeps a recent person and drops them with a capped nearby inspect", fresh(function()
    local key = put({ [98] = 10 })
    repeat until Store.Prune(T0 + 60, 1000)
    -- red under: a person only inspected taken for one never met
    assertTrue(Store.Statistics(key) ~= nil, "read a minute ago")
    local cap = Store.NEARBY_CAP
    Store.NEARBY_CAP = 0
    Store.Person(key).inspect.nearby = true
    repeat until Store.Prune(T0 + 60, 1000)
    Store.NEARBY_CAP = cap
    assertEqual(Store.Person(key).inspect, nil)
    assertEqual(Store.Statistics(key), nil)
end))

test("statistics_store: the size estimate counts them", fresh(function()
    local key = put({ [98] = 10 })
    local before = Store.Stats().bytes
    put({ [328] = 48120000 }, T0 + 1)
    assertTrue(Store.Stats().bytes > before, "a longer string is more bytes")
    assertTrue(Store.Person(key) ~= nil)
end))

-- ── what is drawn ────────────────────────────────────────────────────────────────────────────

test("statistics_for: sections in order, pairs on one row, blanks left out", fresh(function()
    local key = put({ [328] = 48123705, [98] = 1204, [1197] = 31770, [588] = 289, [839] = 77, [840] = 41,
        [319] = 18, [320] = 7, [932] = 112, [934] = 6, [1524] = 300 })
    local s = Statistics.For(key)
    assertEqual(s.t, T0)
    assertEqual(texts(s.character), "Total gold acquired=4,812g; Quests completed=1,204")
    assertEqual(s.character[1].tip, "4,812g 37s 5c")
    assertEqual(texts(s.combat), "Total kills=31,770; Honorable kills=289; Battlegrounds won / played=41 / 77 · 53%; "
        .. "Duels won / played=18 / 25 · 72%")
    assertEqual(s.combat[3].tip, "36 lost")
    assertEqual(texts(s.instances), "5-player dungeons entered=112; "
        .. (T.forever and "20-player" or "25-player") .. " raids entered=6")
    assertEqual(texts(s.skills), "Cooking=300")
    assertEqual(#s.bosses, 0)
    -- red under: the PvP section's honorable kills, or the PvE section's dungeons, said twice on one card
    assertEqual(texts(s.summary), "Total gold acquired=4,812g; Battlegrounds won / played=41 / 77 · 53%; Total kills=31,770")
end))

test("statistics_for: a pair with one side blank, and amounts under a gold", fresh(function()
    local key = put({ [328] = 1203, [839] = 5, [320] = 3 })
    local s = Statistics.For(key)
    assertEqual(texts(s.character), "Total gold acquired=12s")
    -- red under: a lost streak shown as nothing at all
    assertEqual(texts(s.combat), "Battlegrounds won / played=0 / 5 · 0%; Duels won / played=0 / 3 · 0%")
    Store.Attach({})
    key = put({ [840] = 4, [1541] = 75 })
    s = Statistics.For(key)
    assertEqual(texts(s.combat), "Battlegrounds won / played=4", "played not known: no share made up")
    assertEqual(texts(s.summary), "Battlegrounds won / played=4", "a skill is no summary line")
end))

test("statistics_for: boss kills by count, the boss and the place out of the client's title", fresh(function()
    M.__statistics = { [BOSS] = { { 1098, "Onyxia kills (Onyxia's Lair)" }, { 63570, "Edwin VanCleef Kills (Deadmines)" },
        { 61277, "Imperator Averzian (Normal Voidspire)" } } }
    local key = put({ [1098] = 1, [63570] = 2, [61277] = 1, [77777] = 9 })
    local bosses = Statistics.For(key).bosses
    assertEqual(#bosses, 3, "an id the client cannot name is left out")
    assertEqual(bosses[1].name, "Edwin VanCleef")
    assertEqual(bosses[1].place, "Deadmines")
    assertEqual(bosses[1].n, 2)
    assertEqual(bosses[2].name, "Imperator Averzian")
    assertEqual(bosses[2].place, "Normal Voidspire")
    assertEqual(bosses[3].name, "Onyxia")
    local name, place = Statistics.BossTitle("奥妮克希亚\239\188\136奥妮克希亚的巢穴\239\188\137")
    assertEqual(name, "奥妮克希亚")
    assertEqual(place, "奥妮克希亚的巢穴")
    name, place = Statistics.BossTitle("Has Died")
    assertEqual(name, "Has Died")
    assertEqual(place, nil)
end))

local RAID, DUNGEON = T.forever and 1098 or 61277, T.forever and 1092 or 41293

test("statistics_for: each boss kill by its kind; a place's bosses together, the most killed place first", fresh(function()
    local other = T.forever and 1093 or 61273
    M.__statistics = { [BOSS] = { { DUNGEON, "Arugal kills (Shadowfang Keep)" }, { other, "Mograine kills (Scarlet Monastery)" },
        { RAID, "Onyxia kills (Onyxia's Lair)" }, { 99999, "Newcomer kills (Scarlet Monastery)" },
        { T.forever and 6786 or 61274, "Whitemane kills (Scarlet Monastery)" } } }
    local s = Statistics.For(put({ [DUNGEON] = 5, [other] = 1, [T.forever and 6786 or 61274] = 6, [RAID] = 2, [99999] = 3 }))
    local function names(list)
        local out = {}
        for i, b in ipairs(list) do out[i] = b.name .. " " .. b.n end
        return table.concat(out, ", ")
    end
    assertEqual(names(s.bosses), "Whitemane 6, Arugal 5, Newcomer 3, Onyxia 2, Mograine 1")
    assertEqual(names(s.dungeonBosses), "Whitemane 6, Mograine 1, Arugal 5")
    assertEqual(names(s.raidBosses), "Onyxia 2")
    -- red under: a boss no list has yet left out, or taken for a dungeon's
    assertEqual(names(s.otherBosses), "Newcomer 3")
end))

test("statistics_for: two statistics of one title are one boss, with the higher count", fresh(function()
    M.__statistics = { [BOSS] = { { 1097, "Baron Rivendare kills (Stratholme)" }, { 15031, "Baron Rivendare kills (Stratholme)" } } }
    local s = Statistics.For(put({ [1097] = 4, [15031] = 9 }))
    -- red under: Baron Rivendare twice, or one kill counted by both
    assertEqual(#s.bosses, 1)
    assertEqual(s.bosses[1].n, 9)
end))

test("statistics_pve: raids and dungeons entered with their boss kills, only where there is a figure", fresh(function()
    M.__statistics = { [BOSS] = { { DUNGEON, "Arugal kills (Shadowfang Keep)" }, { RAID, "Onyxia kills (Onyxia's Lair)" },
        { 63580, "The Wild King kills (Hyjal Summit)" } } }
    local values = { [932] = 1112, [933] = 58, [934] = 6, [64184] = 3, [DUNGEON] = 38, [RAID] = 1, [63580] = 2 }
    local pve = Statistics.For(put(values)).pve
    if T.forever then
        assertEqual(texts(pve), "Dungeons=1,112 entered · 38 boss kills; 20-player raids=6 entered; "
            .. "40-player raids=3 entered · 1 boss kill; Other raids=2 boss kills")
        assertEqual(pve[1].tip, "Most killed:\nArugal · Shadowfang Keep: 38")
        assertEqual(pve[2].tip, "The game counts no boss kills for these raids.")
    else
        assertEqual(texts(pve), "Dungeons=1,112 entered; 10-player raids=58 entered; 25-player raids=6 entered; "
            .. "Dungeon bosses=38 boss kills; Raid bosses=1 boss kill; Other bosses=2 boss kills")
        assertEqual(pve[4].tip, "Bosses of this expansion.\nMost killed:\nArugal · Shadowfang Keep: 38")
        assertEqual(pve[1].tip, nil)
    end
    Store.Attach({})
    -- red under: a row of zeros for someone who never raided
    assertEqual(texts(Statistics.For(put({ [932] = 4 })).pve), "Dungeons=4 entered")
    Store.Attach({})
    assertEqual(#Statistics.For(put({ [98] = 4 })).pve, 0)
end))

test("statistics_pve: the tooltip names the five most killed", fresh(function()
    local ids = T.forever and { 1092, 1093, 1094, 1095, 1096, 6137 } or { 41293, 41294, 41295, 61215, 61216, 61217 }
    local list, values = {}, {}
    for i, id in ipairs(ids) do
        list[i], values[id] = { id, "Boss " .. i .. " kills (Hall)" }, i
    end
    M.__statistics = { [BOSS] = list }
    local pve = Statistics.For(put(values)).pve
    assertTrue(pve[1].tip:find("Boss 6 · Hall: 6\n.*Boss 2 · Hall: 2$") ~= nil, pve[1].tip)
    assertEqual(pve[1].tip:find("Boss 1", 1, true), nil)
end))

test("statistics_for: nobody, nothing read, and nothing to show", fresh(function()
    assertEqual(Statistics.For("nobody"), nil)
    Store.Record({ name = "Sefa", realm = "Argent Dawn", zone = "Durotar", source = "who", t = T0 })
    assertEqual(Statistics.For(Store.Key("Sefa", "Argent Dawn")), nil)
    assertEqual(Statistics.For(put({ [77777] = 9 })), nil)
end))

test("statistics_ids: each client's rows are whole, once each, and what a client lacks is not in it", function()
    local sections = { character = true, combat = true, instances = true, skills = true }
    for client, config in pairs(NS.STATISTICS) do
        local seen = {}
        for _, r in ipairs(config.rows) do
            assertTrue(sections[r.section], client .. " " .. tostring(r.section))
            assertTrue(type(r.label) == "string" and r.label ~= "", client .. " label")
            for _, id in ipairs({ r.id, r.played or r.lost }) do
                assertTrue(not seen[id], client .. " reads " .. id .. " twice")
                seen[id] = true
            end
        end
        for _, r in ipairs(config.pve) do
            assertTrue(type(r.label) == "string" and (r.entered or r.kills) ~= nil, client .. " pve row")
            assertTrue(not r.entered or seen[r.entered], client .. " shows " .. tostring(r.entered) .. " unread")
        end
        -- each boss once, and never a figure of the rows
        local bosses = 0
        for id, kind in pairs(Statistics.Bosses(config)) do
            bosses = bosses + 1
            assertTrue(not seen[id], client .. " has " .. id .. " as a row and a boss")
            assertTrue(({ dungeon = true, raid20 = true, raid40 = true, raid = true })[kind], tostring(kind))
        end
        assertTrue(bosses > 30, client)
        assertEqual(seen[1540] == true, client == "retail", "Jewelcrafting")
        assertEqual(seen[64184] == true, client == "forever", "40-player raids")
        assertEqual(seen[933] == true, client == "retail", "10-player raids")
    end
end)

test("statistics_ids: WoW Forever's bosses are the fixed list, and Retail's the client's own", function()
    local ids = Statistics.FixedBosses(NS.STATISTICS.forever)
    assertEqual(#ids, 34)
    for i = 2, #ids do assertTrue(ids[i] > ids[i - 1], "in order, once each") end
    local kinds = Statistics.Bosses(NS.STATISTICS.forever)
    assertEqual(kinds[1098] .. kinds[1097] .. kinds[15031] .. kinds[63581], "raid40dungeondungeonraid")
    assertEqual(Statistics.FixedBosses(NS.STATISTICS.retail), nil)
    assertEqual(Statistics.Bosses(NS.STATISTICS.retail)[61307], "raid")
end)
