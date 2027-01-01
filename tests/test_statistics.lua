-- tests/test_statistics.lua: what is kept and drawn of another player's statistics: the store's packed
-- figures (modules/StoreStats.lua), the numbers the client writes (InspectStats.Parse), the rows
-- (modules/Statistics.lua) and the ids themselves (defaults/Statistics.lua).
local T = _G.BW_TEST
local plain = T.NS.Tip.Plain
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
    return Store.SetStatistics(who or WHO, { t = t or T0, values = values, rev = NS.STATISTICS_REV })
end

local function texts(list)
    local out = {}
    for i, r in ipairs(list) do out[i] = r.label .. "=" .. r.text .. (r.tail or "") end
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
    assertEqual(plain(s.character[1].tip), "Total gold acquired: 4,812g 37s 5c")
    -- red under: honorable kills, battlegrounds and duels among the kills of creatures
    assertEqual(texts(s.combat), "Total kills=31,770")
    -- WoW Forever's window has battlegrounds and duels in sections of their own (Statistics.Sheet)
    assertEqual(texts(s.pvp), T.forever and "Honorable kills=289"
        or "Honorable kills=289; Battlegrounds won / played=41 / 77 · 53%; Duels won / played=18 / 25 · 72%")
    assertEqual(plain(s.battlegrounds.tip), "Won: 41 of 77 (53%)\nLost: 36")
    -- red under: the won and the lost in one color
    assertEqual(s.battlegrounds.tip[1].color .. " " .. s.battlegrounds.tip[2].color, "sem.good sem.bad")
    assertEqual(s.battlegrounds.tip.title, "Battlegrounds won / played")
    assertEqual(texts(s.instances), "5-player dungeons entered=112; "
        .. (T.forever and "20-player" or "25-player") .. " raids entered=6")
    assertEqual(texts(s.secondary), "Cooking=300")
    assertEqual(#s.primary + #s.bosses, 0)
    assertEqual(s.honorable.text .. "; " .. s.battlegrounds.text, "289; 41 / 77 · 53%")
end))

test("statistics_summary: gold, quests and the two kill counts, and nothing the card says elsewhere", fresh(function()
    local key = put({ [328] = 48123705, [98] = 1204, [1197] = 31770, [107] = 25000, [588] = 289, [839] = 77, [840] = 41,
        [319] = 18, [320] = 7, [932] = 112, [1524] = 300 })
    -- red under: three lines at most, or the battlegrounds that stand in PvP
    assertEqual(texts(Statistics.For(key).summary), "Total gold acquired=4,812g; Quests completed=1,204; Total kills=31,770; "
        .. "Creatures killed=25,000")
end))

test("statistics_professions: primary and secondary apart, the highest skill first", fresh(function()
    local s = Statistics.For(put({ [1532] = 285, [1537] = 300, [1535] = 75, [281] = 150, [1519] = 225, [1524] = 150 }))
    assertEqual(texts(s.primary), "Mining=300; Blacksmithing=285; Enchanting=75")
    assertEqual(s.primary[3].tip, "The highest skill reached. A profession they gave up may still be listed.")
    -- equal skills by name
    assertEqual(texts(s.secondary), "Fishing=225; Cooking=150; First Aid=150")
    assertEqual(s.secondary[1].tip, nil, "nobody gives these up")
end))

-- BetterWho#13: WoW Forever's First Aid statistic (281) has the Alchemy (1527) added to it.
test("statistics_first_aid: an alchemist's First Aid is without the Alchemy the client adds to it", function()
    local function firstAid(values)
        NS.Statistics.Untangle(values)
        return values[281]
    end
    -- red under: the statistic as it comes (600 of 300 for every alchemist)
    assertEqual(firstAid({ [281] = 600, [1527] = 300 }), 300)
    assertEqual(firstAid({ [281] = 261, [1527] = 130 }), 131)
    assertEqual(firstAid({ [281] = 225 }), 225, "no alchemist")
    assertEqual(firstAid({ [281] = 130, [1527] = 130 }), nil, "Alchemy alone: First Aid never learned")
    assertEqual(firstAid({ [281] = 75, [1527] = 300 }), 75, "less than the Alchemy has none of it")
    assertEqual(firstAid({ [1527] = 300 }), nil)
    local values = { [281] = 600, [1527] = 300, [98] = 5 }
    NS.Statistics.Untangle(values)
    assertEqual(values[1527] .. "/" .. values[98], "300/5", "nothing else is touched")
end)

test("statistics_for: a pair with one side blank, and amounts under a gold", fresh(function()
    local key = put({ [328] = 1203, [839] = 5, [320] = 3 })
    local s = Statistics.For(key)
    assertEqual(texts(s.character), "Total gold acquired=12s")
    -- red under: a lost streak shown as nothing at all
    if not T.forever then
        assertEqual(texts(s.pvp), "Battlegrounds won / played=0 / 5 · 0%; Duels won / played=0 / 3 · 0%")
    end
    assertEqual(s.battlegrounds.text, "0 / 5 · 0%")
    Store.Attach({})
    key = put({ [840] = 4, [1541] = 75 })
    s = Statistics.For(key)
    assertEqual(s.battlegrounds.label .. "=" .. s.battlegrounds.text, "Battlegrounds won / played=4", "played not known: no share made up")
    assertEqual(#s.summary, 0, "neither a battleground nor a skill is a summary line")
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

-- The boss sections as "label: boss n, boss n; ...".
local function drawnSections(s)
    local out = {}
    for i, sec in ipairs(s.bossSections) do
        local names = {}
        for n, b in ipairs(sec.bosses) do names[n] = b.name .. " " .. b.n end
        out[i] = sec.label .. ": " .. table.concat(names, ", ")
    end
    return table.concat(out, "; ")
end

test("statistics_bosses: a section for each kind of place, a place's bosses together", fresh(function()
    if T.forever then
        M.__statistics = { [BOSS] = { { 1092, "Arugal kills (Shadowfang Keep)" }, { 1093, "Mograine kills (Scarlet Monastery)" },
            { 6786, "Whitemane kills (Scarlet Monastery)" }, { 63580, "The Wild King kills (Hyjal Summit)" },
            { 63581, "Sonya Darkhallow kills (Barrow Deeps)" }, { 99999, "Newcomer kills (Scarlet Monastery)" } } }
        local s = Statistics.For(put({ [1092] = 50, [1093] = 1, [6786] = 6, [63580] = 2 }))
        -- red under: the most killed place over the higher dungeon, or the 10-player raid after the 40-player ones
        assertEqual(drawnSections(s), "5-player dungeon bosses: Whitemane 6, Mograine 1, Arugal 50; "
            .. "10-player raid bosses: ; 20-player raid bosses: The Wild King 2; 40-player raid bosses: ")
        s = Statistics.For(put({ [63581] = 3, [99999] = 4 }, T0 + 1))
        assertTrue(drawnSections(s):find("10-player raid bosses: Sonya Darkhallow 3; 20-player raid bosses: The Wild King 2; 40-player raid bosses: ; Other bosses: Newcomer 4", 1, true) ~= nil,
            drawnSections(s))
        return
    end
    M.__statistics = { [BOSS] = { { 41293, "Arugal kills (Shadowfang Keep)" }, { 61273, "Mograine kills (Scarlet Monastery)" },
        { 61274, "Whitemane kills (Scarlet Monastery)" }, { 61277, "Averzian kills (Voidspire)" },
        { 99999, "Newcomer kills (Scarlet Monastery)" } } }
    local s = Statistics.For(put({ [41293] = 5, [61273] = 1, [61274] = 6 }))
    assertEqual(drawnSections(s), "Dungeon bosses: Whitemane 6, Mograine 1, Arugal 5", "the most killed place first, no empty section")
    s = Statistics.For(put({ [61277] = 2, [99999] = 3 }, T0 + 1))
    -- red under: a boss no list has yet left out, or taken for a dungeon's
    assertTrue(drawnSections(s):find("; Raid bosses: Averzian 2; Other bosses: Newcomer 3", 1, true) ~= nil, drawnSections(s))
end))

test("statistics_bosses: WoW Forever's dungeons by level, equal ones by name, Upper Blackrock Spire over Lower", fresh(function()
    if not T.forever then return end
    M.__statistics = { [BOSS] = { { 6145, "Wyrmthalak kills (Lower Blackrock Spire)" }, { 1096, "Drakkisath kills (Upper Blackrock Spire)" },
        { 1095, "Thaurissan kills (Blackrock Depths)" }, { 63575, "Blazeroar kills (Alcaz Prison)" },
        { 63574, "Nanaya kills (Shaper's Terrace)" }, { 15027, "Bazzalan kills (Ragefire Chasm)" },
        { 63573, "Dirgehammer kills (Hall of Thanes)" } } }
    local s = Statistics.For(put({ [6145] = 9, [1096] = 1, [1095] = 30, [63575] = 1, [63574] = 1, [15027] = 40, [63573] = 1 }))
    -- red under: Lower before Upper, by name or by kills
    assertEqual(drawnSections(s):match("^(.-);"), "5-player dungeon bosses: Nanaya 1, Drakkisath 1, Wyrmthalak 9, Blazeroar 1, "
        .. "Thaurissan 30, Dirgehammer 1, Bazzalan 40")
end))

test("statistics_bosses: a stored figure that names no place and is on no list is no boss", fresh(function()
    M.__statistics = { [BOSS] = { { 15329, "Has Died" }, { T.forever and 1095 or 41293, "Emperor" }, { 99999, "Newcomer kills (Hall)" } } }
    local s = Statistics.For(put({ [15329] = 312, [T.forever and 1095 or 41293] = 2, [99999] = 1 }))
    -- red under: "Has Died" among the bosses, or its 312 in a sum
    assertEqual(#s.bosses, 2)
    assertEqual(s.bosses[1].name, "Emperor", "one on the list stays, whatever its title")
    for _, r in ipairs(s.pve) do assertTrue(tonumber(r.text) <= 2, r.label .. " " .. r.text) end
end))

test("statistics_for: two statistics of one title are one boss, with the higher count", fresh(function()
    M.__statistics = { [BOSS] = { { 1097, "Baron Rivendare kills (Stratholme)" }, { 15031, "Baron Rivendare kills (Stratholme)" } } }
    local s = Statistics.For(put({ [1097] = 4, [15031] = 9 }))
    -- red under: Baron Rivendare twice, or one kill counted by both
    assertEqual(#s.bosses, 1)
    assertEqual(s.bosses[1].n, 9)
end))

test("statistics_pve: WoW Forever's four lines, the smallest first, a 0 shown, and the most killed in the tooltip", fresh(function()
    if not T.forever then return end
    M.__statistics = { [BOSS] = { { 1092, "Arugal kills (Shadowfang Keep)" }, { 1093, "Mograine kills (Scarlet Monastery)" },
        { 63580, "The Wild King kills (Hyjal Summit)" }, { 63581, "Sonya Darkhallow kills (Barrow Deeps)" } } }
    local pve = Statistics.For(put({ [932] = 1112, [934] = 6, [1092] = 1038, [1093] = 2, [63580] = 2, [63581] = 7 })).pve
    -- red under: the kills with no word of how many bosses they are of (feedback round 5)
    -- red under: no line for the 10-player raid, or a line of 0 left out
    assertEqual(texts(pve), "5-player boss kills=1,040 · 2 bosses; 10-player raid boss kills=7 · 1 boss; 20-player raid boss kills=2 · 1 boss; "
        .. "40-player raid boss kills=0")
    assertEqual(plain(pve[1].tip), "5-player dungeons entered: 1,112\nMost killed\nArugal · Shadowfang Keep: 1,038\n"
        .. "Mograine · Scarlet Monastery: 2")
    assertEqual(pve[1].tip.title, "5-player boss kills")
    assertEqual(plain(pve[2].tip), "Most killed\nSonya Darkhallow · Barrow Deeps: 7")
    -- red under: a note about which bosses the game counts
    assertEqual(plain(pve[3].tip), "20-player raids entered: 6\nMost killed\nThe Wild King · Hyjal Summit: 2")
    assertEqual(plain(pve[4].tip), "0 can also mean that the game did not show this player's kills.")
    Store.Attach({})
    assertEqual(texts(Statistics.For(put({ [98] = 4 })).pve),
        "5-player boss kills=0; 10-player raid boss kills=0; 20-player raid boss kills=0; 40-player raid boss kills=0")
end))

test("statistics_pve: Retail's lines, the entered ones and this expansion's kills, each only with a figure", fresh(function()
    if T.forever then return end
    M.__statistics = { [BOSS] = { { 41293, "Arugal kills (Shadowfang Keep)" }, { 61277, "Averzian kills (Voidspire)" },
        { 99999, "Newcomer kills (Hall)" } } }
    local pve = Statistics.For(put({ [932] = 1112, [933] = 58, [934] = 6, [41293] = 38, [61277] = 1, [99999] = 2 })).pve
    assertEqual(texts(pve), "5-player dungeons entered=1,112; 10-player raids entered=58; 25-player raids entered=6; "
        .. "Dungeon boss kills=38 · 1 boss; Raid boss kills=1 · 1 boss; Other boss kills=2 · 1 boss")
    assertEqual(pve[1].tip, nil)
    assertEqual(plain(pve[4].tip), "Bosses of this expansion.\nMost killed\nArugal · Shadowfang Keep: 38")
    Store.Attach({})
    -- red under: a row of zeros for someone who never raided
    assertEqual(texts(Statistics.For(put({ [932] = 4 })).pve), "5-player dungeons entered=4")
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
    local tip = plain(pve[1].tip)
    assertTrue(tip:find("Boss 6 · Hall: 6\n.*Boss 2 · Hall: 2$") ~= nil, tip)
    assertEqual(tip:find("Boss 1", 1, true), nil)
end))

test("statistics_for: nobody, nothing read, and nothing to show", fresh(function()
    assertEqual(Statistics.For("nobody"), nil)
    Store.Record({ name = "Sefa", realm = "Argent Dawn", zone = "Durotar", source = "who", t = T0 })
    assertEqual(Statistics.For(Store.Key("Sefa", "Argent Dawn")), nil)
    assertEqual(Statistics.For(put({ [77777] = 9 })), nil)
end))

-- Every id `client`'s rows read, as a set, each row checked on the way: a known section, a label, no id twice.
local function rowIds(client, rows)
    local sections = { character = true, combat = true, pvp = true, instances = true, primary = true, secondary = true }
    local sheet = { reputation = true, gear = true, collection = true, duels = true, battlegrounds = true }
    local seen = {}
    for _, r in ipairs(rows) do
        assertTrue(sections[r.section] or client == "forever" and sheet[r.section], client .. " " .. tostring(r.section))
        assertTrue(type(r.label) == "string" and r.label ~= "", client .. " label")
        local ids = { r.id, r.played or r.lost }
        for _, c in ipairs(r.counts or {}) do ids[#ids + 1] = c.id end
        for _, id in ipairs(ids) do
            assertTrue(not seen[id], client .. " reads " .. id .. " twice")
            seen[id] = true
        end
    end
    return seen
end

test("statistics_ids: each client's rows are whole, once each, and what a client lacks is not in it", function()
    for client, config in pairs(NS.STATISTICS) do
        local seen = rowIds(client, config.rows)
        for _, r in ipairs(config.pve) do
            assertTrue(r.kills and type(r.label) == "string" or r.entered ~= nil, client .. " pve row")
            assertTrue(not r.entered or seen[r.entered], client .. " shows " .. tostring(r.entered) .. " unread")
        end
        local drawnKinds = {}
        for _, sec in ipairs(config.bosses.sections) do drawnKinds[sec.kind] = type(sec.label) == "string" end
        assertTrue(drawnKinds.other, client)
        -- each boss once, never a figure of the rows, and in a kind the window has a section for
        local bosses = 0
        for id, kind in pairs(Statistics.Bosses(config)) do
            bosses = bosses + 1
            assertTrue(not seen[id], client .. " has " .. id .. " as a row and a boss")
            assertTrue(drawnKinds[kind], client .. " draws no " .. tostring(kind))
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
    assertEqual(table.concat({ kinds[1098], kinds[1097], kinds[15031], kinds[63580], kinds[63581] }, " "),
        "raid40 dungeon dungeon raid20 raid10")
    for _, list in pairs(NS.STATISTICS.forever.bosses.kinds) do
        for _, place in ipairs(list) do assertTrue(place.level >= 13 and place.level <= 60, "each place has its level") end
    end
    assertEqual(Statistics.FixedBosses(NS.STATISTICS.retail), nil)
    assertEqual(Statistics.Bosses(NS.STATISTICS.retail)[61307], "raid")
end)

test("statistics_pve_rev: kills never asked for are not drawn as 0", fresh(function()
    if not T.forever then return end   -- Retail draws a PvE line only with a figure
    local key = put({ [98] = 10 })
    assertEqual(#Statistics.For(key).pve, 4, "asked for: a 0 each")
    Store.SetStatistics(WHO, { t = T0 + 1, values = { [98] = 10 } })
    -- red under: a 0 for someone read with a list that had no bosses
    assertEqual(#Statistics.For(key).pve, 0)
    Store.SetStatistics(WHO, { t = T0 + 2, values = { [98] = 10 }, rev = 2 })
    -- red under: the bosses' number compared with today's, which later figures raised
    assertEqual(#Statistics.For(key).pve, 4, "the second list had the bosses")
end))

-- ── the window's own sections (WoW Forever) ──────────────────────────────────────────────────

local NEW = { 377, 378, 529, 931, 1466, 926, 927, 342, 341, 336, 339, 338, 105, 52, 395, 586, 51, 55, 64348, 64349, 49, 53, 394,
    393, 64176, 64179, 64352, 64350, 64351 }

-- A sheet's rows as "label=text (note)".
local function noted(list)
    local out = {}
    for i, r in ipairs(list) do out[i] = r.label .. "=" .. r.text .. (r.note and " (" .. r.note .. ")" or "") end
    return table.concat(out, "; ")
end

local function side(faction)
    local who = {}
    for k, v in pairs(WHO) do who[k] = v end
    who.faction = faction
    return who
end

test("statistics_ids: WoW Forever alone reads the new figures, each id once", function()
    local function has(client)
        local seen = {}
        for _, id in ipairs(Statistics.IDs(NS.STATISTICS[client])) do
            assertTrue(not seen[id], client .. " asks for " .. id .. " twice")
            seen[id] = true
        end
        return seen
    end
    local forever, retail = has("forever"), has("retail")
    for _, id in ipairs(NEW) do
        -- red under: an id left off the list, or asked of Retail (its own set is issue #7)
        assertTrue(forever[id], "forever " .. id)
        assertTrue(not retail[id], "retail " .. id)
    end
    for _, id in ipairs({ 840, 839, 319, 320 }) do assertTrue(forever[id] and retail[id], "both " .. id) end
    assertEqual(NS.STATISTICS_REV, 3, "those read before are read once more")
end)

test("statistics_sheet: reputation, gear and collection, the factions of the player's own side", fresh(function()
    local values = { [377] = 2, [378] = 5, [529] = 9, [931] = 20, [1466] = 2, [926] = 7, [927] = 4, [342] = 1023, [341] = 11,
        [339] = 4, [338] = 7 }
    local key = put(values, T0, side("Alliance"))
    if not T.forever then return assertEqual(Statistics.Sheet(key), nil) end
    local s = Statistics.Sheet(key)
    assertEqual(s.met, "20 factions met")
    -- red under: the other side's factions, or both sides'
    assertEqual(noted(s.reputation), "Exalted=2; Revered or higher=5; Honored or higher=9; Alliance factions at Exalted=2")
    assertEqual(s.reputation[2].share, 0.25)
    assertEqual(s.reputation[4].share, nil, "a figure of its own, no part of those met")
    -- red under: a figure that was asked for and is none left out
    assertEqual(noted(s.gear), "Epic items worn=4; Epic items acquired=1,023; Epic items looted=11; Legendary items acquired=0")
    assertEqual(noted(s.collection), "Mounts=4; Vanity pets=7")
    Store.Attach({})
    s = Statistics.Sheet(put(values, T0, side("Horde")))
    assertEqual(s.reputation[4].label .. s.reputation[4].text, "Horde factions at Exalted7")
end))

test("statistics_sheet: nobody met and more at a standing than met are no share", fresh(function()
    if not T.forever then return end
    -- red under: a division by none, or a bar longer than its track
    assertEqual(Statistics.Sheet(put({ [98] = 1 })).reputation[1].share, nil)
    assertEqual(Statistics.Sheet(put({ [529] = 9, [931] = 4 })).reputation[3].share, 1)
    assertEqual(Statistics.Sheet(put({ [931] = 1 })).met, "1 faction met")
end))

test("statistics_sheet: won and lost with their share and what else was counted", fresh(function()
    if not T.forever then return end
    local s = Statistics.Sheet(put({ [319] = 10, [320] = 1, [840] = 17, [839] = 26, [105] = 8, [52] = 10, [395] = 12, [586] = 3,
        [51] = 5, [55] = 8, [64348] = 21, [64349] = 9, [49] = 3, [53] = 5, [394] = 1, [393] = 2,
        [64176] = 1, [64179] = 3, [64352] = 1, [64350] = 6, [64351] = 1 }))
    assertEqual(noted(s.duels), "Duels=10 won · 1 lost · 91%")
    assertEqual(noted(s.battlegrounds), "All battlegrounds=17 won · 9 lost · 65%; "
        .. "Warsong Gulch=8 won · 2 lost · 80% (12 flags captured · 3 returned); "
        .. "Arathi Basin=5 won · 3 lost · 63% (21 bases assaulted · 9 defended); "
        .. "Alterac Valley=3 won · 2 lost · 60% (1 tower captured · 2 defended); "
        .. "Darkspear Islands=1 won · 2 lost · 33% (1 flag captured · 6 bases assaulted · 1 defended)")
    assertEqual(s.battlegrounds[2].share, 0.8)
    -- red under: the row's own words said once more
    assertEqual(plain(s.battlegrounds[2].tip), "Won: 8 of 10 (80%)\nLost: 2\n12 flags captured\n3 returned")
    assertEqual(s.battlegrounds[2].tip.title, "Warsong Gulch")
end))

test("statistics_sheet: never played is 0 won and 0 lost with no percentage, and never read is not 0", fresh(function()
    if not T.forever then return end
    local key = put({ [98] = 10 })
    local s = Statistics.Sheet(key)
    -- red under: a battleground never played left out, or 0 of 0 as a percentage
    assertEqual(noted(s.duels) .. "; " .. noted(s.battlegrounds), "Duels=0 won · 0 lost; All battlegrounds=0 won · 0 lost; "
        .. "Warsong Gulch=0 won · 0 lost; Arathi Basin=0 won · 0 lost; Alterac Valley=0 won · 0 lost; "
        .. "Darkspear Islands=0 won · 0 lost")
    assertEqual(s.duels[1].share, 0)
    -- a read by the list before these figures
    Store.Attach({})
    Store.SetInspect(WHO, { t = T0, ilvl = 60 })
    key = Store.SetStatistics(WHO, { t = T0, values = { [98] = 10, [840] = 2, [839] = 4 }, rev = 2 })
    s = Statistics.Sheet(key)
    -- red under: a 0 made up for someone nobody asked about
    assertEqual(noted(s.battlegrounds), "All battlegrounds=2 won · 2 lost · 50%; Warsong Gulch=not known; "
        .. "Arathi Basin=not known; Alterac Valley=not known; Darkspear Islands=not known")
    assertEqual(noted(s.duels), "Duels=0 won · 0 lost", "asked for from the first list on")
    assertEqual(noted(s.gear), "Epic items worn=not known; Epic items acquired=not known; Epic items looted=not known; "
        .. "Legendary items acquired=not known")
    assertEqual(s.met, nil)
    assertTrue(s.gear[1].muted and s.battlegrounds[2].share == nil)
    -- played not answered: the won ones alone, never a loss below none
    Store.Attach({})
    assertEqual(noted({ Statistics.Sheet(put({ [840] = 4 })).battlegrounds[1] }), "All battlegrounds=4 won")
    assertEqual(Statistics.Sheet("nobody"), nil)
end))

test("statistics_cards: the new figures reach neither the cards' summary nor PvE", fresh(function()
    local values = { [98] = 10 }
    for i, id in ipairs(NEW) do values[id] = 1000 + i end
    values[840], values[839] = 17, 26
    local with = Statistics.For(put(values))
    Store.Attach({})
    local without = Statistics.For(put({ [98] = 10, [840] = 17, [839] = 26 }))
    -- red under: a new figure on a card
    for _, id in ipairs({ "summary", "pve", "pvp", "character", "combat", "instances", "primary", "secondary" }) do
        assertEqual(texts(with[id]), texts(without[id]), id)
    end
    assertEqual(#with.bosses, 0, "nor among the bosses")
    assertEqual(with.battlegrounds.label .. "=" .. with.battlegrounds.text, "Battlegrounds won / played=17 / 26 · 65%")
end))

test("statistics_for: someone known by the window's own figures alone still has the window", fresh(function()
    local key = put({ [339] = 4 })
    -- red under: no way to the only figures there are
    assertEqual(NS.CardData.Statistics(key) ~= nil, T.forever)
    assertEqual(NS.CardData.Statistics(put({ [840] = 4 }, T0 + 1)) ~= nil, true)
end))
