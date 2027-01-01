-- tests/test_endtoend.lua — a player met in the world, all the way to the screen: the client's event, the
-- capture, the store, the inspect, the card's model and both cards, on each client's own answers. Nothing
-- is written to a person by hand here: what a card shows came through every step before it.
local T = _G.BW_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local T0 = 1800000000
local HELM = "|cffa335ee|Hitem:12640::::::::60:::::|h[Lionheart Helm]|h|r"
local A, B = "Player-1-0A", "Player-1-0B"
local SPECS = { [71] = { "Arms", 132355 }, [63] = { "Fire", 135810 } }

-- Dae'gun as each client hands him over: Retail's second name is the realm, WoW Forever's the surname. Zul's
-- title comes around the first name alone, which WoW Forever may answer (probe P-TITLE).
local function daegun(over)
    local u = { name = "Dae'gun", realm = T.forever and "Sunforge" or "Argent Dawn", guid = A, level = 60,
        class = "Warrior", classToken = "WARRIOR", race = "Orc", sex = 2, guild = "Night Watch",
        guildRank = "Officer", faction = "Horde", pvpName = T.forever and "Sergeant Dae'gun Sunforge" or "Sergeant Dae'gun",
        items = { [1] = HELM }, ilvl = 61, spec = T.forever and 1482 or 71 }
    for k, v in pairs(over or {}) do u[k] = v end
    return u
end

local function zul(over)
    local u = daegun({ name = "Zul", guid = B, class = "Mage", classToken = "MAGE", guildRank = "Member",
        pvpName = "Zul the Patient", spec = T.forever and 1486 or 63 })
    for k, v in pairs(over or {}) do u[k] = v end
    return u
end

-- What the client answers for whoever it inspected last: a warrior, a mage.
local WARRIOR = T.forever
    and { trees = { { name = "Arms", icon = 132355, points = 31 }, { name = "Fury", icon = 132347, points = 20 },
        { name = "Protection", icon = 132341, points = 0 } }, honor = 5, kills = 1234 }
    or { trees = { { name = "Warrior", points = 34 }, { name = "Arms", points = 33 }, { name = "Colossus", points = 13 } },
        honor = 45, kills = 1234, v2 = 1810, shuffle = 2050 }
local MAGE = T.forever
    and { trees = { { name = "Arcane", points = 17 }, { name = "Fire", points = 34 }, { name = "Frost", points = 0 } },
        honor = 1, kills = 7 }
    or { trees = { { name = "Mage", points = 34 }, { name = "Fire", points = 34 }, { name = "Sunfury", points = 13 } },
        honor = 2, kills = 7 }

-- Each case: an addon of its own, logged in, its clocks held, in the open world. `w.tick(s)` moves the
-- clocks, `w.settle()` runs what waits up to an inspect being sent, `w.fire` is the client's event.
local function world(fn)
    return function()
        local NS, m = T.enableAddon({ mock = function(m)
            if T.forever then m.RegionalUniqueNamesEnabled = function() return true end end
            m.LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Warrior", MAGE = "Mage" }
            m.PVP_RANK_9_0, m.PVP_RANK_5_0 = "Sergeant", "Scout"
            m.GetSpecializationInfoByID = function(id)
                local s = SPECS[id]
                if s then return id, s[1], "", s[2] end
            end
        end })
        local clock = 100
        NS.Inspect.now = function() return clock end
        local function stamp() return T0 + clock end
        NS.Inspect.stamp, NS.Capture.now, NS.CardData.now, NS.Groups.now = stamp, stamp, stamp, stamp
        m.__context.zone, m.__context.faction = "Elwynn Forest", "Horde"   -- the sample people's side
        local w = { NS = NS, m = m, units = m.__units, fire = m.__fireEvent }
        function w.tick(s) clock = clock + s end
        function w.settle()
            for _ = 1, 3 do
                if NS.Inspect.QueueState().inFlight then return end   -- one more would be its timeout
                m.__fireTimers()
            end
        end
        fn(w)
        NS.Window.Hide()
    end
end

-- The client answers the inspect it was asked for last: `guid`'s, with `figures`.
local function answer(w, guid, figures)
    w.m.__inspect = figures
    w.fire("INSPECT_READY", guid)
    w.fire("INSPECT_HONOR_UPDATE")
    w.m.__fireTimers()
end

local function key(w, u) return w.NS.Store.Key(u.name .. (T.forever and " " .. u.realm or ""), u.realm) end

-- The lines a card's section shows, "label=figure" each.
local function lines(sec)
    local out = {}
    for _, r in ipairs(sec:IsShown() and (sec.pairs or sec.kv) or {}) do
        if r:IsShown() then out[#out + 1] = r.k:GetText() .. "=" .. r.v:GetText() end
    end
    return table.concat(out, ",")
end

-- The window card and the popup on `u`, as { name, guild, line, trees, pvp } each.
local function fullCard(w, u)
    w.NS.MainWindow.ShowCard(key(w, u))
    local card = w.NS.Window.Frame().cardHost.card
    local out = { name = card.header.name:GetText(), guild = card.header.guild:GetText(), trees = {},
        pvp = lines(card.sections.pvp) }
    local talents = card.sections.talents
    out.line = card.header.line:GetText()
    for _, r in ipairs(talents:IsShown() and talents.rows or {}) do
        if r:IsShown() then out.trees[#out.trees + 1] = r.name:GetText() .. " " .. r.points:GetText() end
    end
    out.trees = table.concat(out.trees, ",")
    return out
end

local function popupCard(w, u)
    w.NS.Popup.Show(key(w, u))
    local f = w.NS.Popup.Frame()
    return { name = f.header.name:GetText(), guild = f.header.guild:GetText(),
        line = f.header.line:GetText() }
end

local function tag(w, u, kind)
    for _, t in ipairs(w.NS.CardData.Build(key(w, u)).verdict.tags) do
        if t.kind == kind then return t.text end
    end
    return nil
end

local PLAIN = T.forever and "Dae'gun Sunforge" or "Dae'gun"

test("endtoend_nameplate: a nameplate alone puts the title and the guild rank on both cards", world(function(w)
    w.NS.SetByPath("capture.inspectNearby", false)
    w.units.nameplate1 = daegun({ mplus = 2314 })
    w.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
    w.settle()
    assertEqual(#w.m.__notified, 0, "nobody was inspected")
    local full, popup = fullCard(w, daegun()), popupCard(w, daegun())
    for _, card in ipairs({ full, popup }) do
        assertEqual(card.name, "Sergeant " .. PLAIN)
        assertEqual(card.guild, "<Night Watch> · Officer")
        assertEqual(card.line:find("(", 1, true), nil, "no split without an inspect")
    end
    assertEqual(full.pvp, "")
    assertEqual(tag(w, daegun(), "mplus"), nil, "a nameplate is never asked for the rating")
    -- the title comes off and the guild is left: the next plate of the same hour says so
    w.units.nameplate1 = daegun({ pvpName = PLAIN, guild = "Copper Lanterns", guildRank = "Initiate" })
    w.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
    full = fullCard(w, daegun())
    assertEqual(full.name, PLAIN)
    assertEqual(full.guild, "<Copper Lanterns> · Initiate")
end))

test("endtoend_target: a target is inspected and both cards show the talents, and the PvP figures", world(function(w)
    w.units.target = daegun({ mplus = 2314 })
    w.fire("PLAYER_TARGET_CHANGED")
    w.settle()
    assertEqual(w.m.__notified[1], "target")
    answer(w, A, WARRIOR)
    local full, popup = fullCard(w, daegun()), popupCard(w, daegun())
    assertEqual(full.name, "Sergeant " .. PLAIN)
    local words = T.forever and "Warrior (31/20/0)" or "Warrior (Arms)"
    assertTrue(full.line:find(words, 1, true) ~= nil, full.line)
    assertEqual(popup.line, full.line)
    assertEqual(full.trees, T.forever and "Arms 31,Fury 20,Protection 0" or "Warrior 34,Arms 33,Colossus 13")
    assertEqual(full.pvp, T.forever and "Rank=5 · Sergeant,Lifetime kills=1,234"
        or "Honor level=45,Lifetime kills=1,234,2v2=1810,Solo shuffle=2050")
    assertEqual(tag(w, daegun(), "mplus"), (not T.forever) and "M+ 2314" or nil)
    -- a look at another zone's sighting loses none of it
    w.tick(7200)
    w.fire("PLAYER_TARGET_CHANGED")
    assertEqual(fullCard(w, daegun()).line, full.line)
end))

test("endtoend_faction: the other faction's player is not recorded, inspected by hand or not", world(function(w)
    w.m.__context.faction = "Alliance"
    w.units.target = daegun()
    w.fire("PLAYER_TARGET_CHANGED")
    w.settle()
    -- red under: an inspect that makes known whom the sighting left out
    w.m.InspectFrame = { unit = "target", IsShown = function() return true end }
    answer(w, A, WARRIOR)
    assertEqual(w.NS.Store.Person(key(w, daegun())), nil)
    assertEqual(w.NS.Capture.Counters().new, 0)
end))

test("endtoend_faction_asked: no inspect is sent for the other faction, known from before or not", world(function(w)
    local NS, sent = w.NS, 0
    local real = w.m.NotifyInspect
    w.m.NotifyInspect = function(...) sent = sent + 1 return real(...) end
    w.units.target = daegun()
    w.fire("PLAYER_TARGET_CHANGED")
    w.settle()
    assertEqual(sent, 1, "the own side")
    answer(w, A, WARRIOR)
    w.m.__context.faction = "Alliance"
    w.tick(90000)
    w.fire("PLAYER_TARGET_CHANGED")
    w.units.nameplate7 = daegun()
    w.fire("NAME_PLATE_UNIT_ADDED", "nameplate7")
    w.settle()
    -- red under: a side looked at when the answer comes, not before asking
    assertEqual(NS.Inspect.Request("target", false), "otherside")
    assertEqual(NS.Inspect.Request("target", true), "otherside", "by hand neither")
    w.settle()
    w.settle()
    assertEqual(sent, 1)
    assertEqual(NS.Inspect.QueueState().inFlight, nil)
    -- looked up by hand: said, and the card still opens
    local print, said = NS.Print, nil
    NS.Print = function(line) said = line end
    local ok, err = pcall(NS.Hooks.LookUpTarget)
    NS.Print = print
    assertTrue(ok, tostring(err))
    assertEqual(said, "That player is of the other faction. Better Who records only your own.")
    assertEqual(sent, 1)
end))

test("endtoend_group: a group member's title, rank and rating come with the roster, the talents with their inspect", world(function(w)
    w.units.party1 = zul({ mplus = 1500 })
    w.m.__context.inGroup, w.m.__context.inRaid, w.m.__context.groupSize = true, false, 2
    w.fire("GROUP_ROSTER_UPDATE")
    w.settle()
    assertEqual(tag(w, zul(), "mplus"), (not T.forever) and "M+ 1500" or nil, "before any inspect")
    assertEqual(w.m.__notified[1], "party1")
    answer(w, B, MAGE)
    local full, popup = fullCard(w, zul()), popupCard(w, zul())
    assertEqual(full.name, T.forever and "Zul Sunforge the Patient" or "Zul the Patient")
    assertEqual(full.guild, "<Night Watch> · Member")
    assertTrue(full.line:find(T.forever and "Mage (17/34/0)" or "Mage (Fire)", 1, true) ~= nil)
    assertEqual(popup.line, full.line)
    assertEqual(full.pvp, T.forever and "Rank=1 · Scout,Lifetime kills=7" or "Honor level=2,Lifetime kills=7")
    assertEqual(tag(w, zul(), "grouped"), "Grouped 1×")
end))

test("endtoend_nearby: a player only ever seen on a nameplate gets a window card from the nearby pass", world(function(w)
    w.units.nameplate7 = daegun()
    w.fire("NAME_PLATE_UNIT_ADDED", "nameplate7")
    w.settle()
    assertEqual(w.m.__notified[1], "nameplate7")
    answer(w, A, WARRIOR)
    local full = fullCard(w, daegun())
    assertTrue(full.line:find(T.forever and "Warrior (31/20/0)" or "Warrior (Arms)", 1, true) ~= nil)
    assertTrue(full.pvp:find("Lifetime kills=1,234", 1, true) ~= nil, full.pvp)
    assertEqual(w.NS.Store.Person(key(w, daegun())).inspect.nearby, true)
end))

test("endtoend_two_inspects: two inspects one after the other keep each player's figures their own", world(function(w)
    w.units.party1, w.units.party2 = daegun(), zul()
    w.m.__context.inGroup, w.m.__context.inRaid, w.m.__context.groupSize = true, false, 3
    w.fire("GROUP_ROSTER_UPDATE")
    w.settle()
    assertEqual(#w.m.__notified, 1)
    answer(w, A, WARRIOR)
    w.tick(w.NS.Inspect.SPACING)
    w.settle()
    assertEqual(w.m.__notified[2], "party2")
    -- the second player's gear is in, their PvP figures not yet: the client still holds the first one's
    w.m.__inspect = { trees = MAGE.trees, honor = WARRIOR.honor, kills = WARRIOR.kills, v2 = WARRIOR.v2 }
    w.fire("INSPECT_READY", B)
    w.m.__fireTimers()
    assertEqual(fullCard(w, zul()).pvp, "", "nothing taken before they come")
    w.m.__inspect = MAGE
    w.fire("INSPECT_HONOR_UPDATE")
    local one, two = fullCard(w, daegun()), fullCard(w, zul())
    assertTrue(one.pvp:find("Lifetime kills=1,234", 1, true) ~= nil, one.pvp)
    assertTrue(two.pvp:find("Lifetime kills=7", 1, true) ~= nil, two.pvp)
    assertFalse(one.trees == two.trees, "and the talents too")
end))

-- ── a player's inspect, their contacts and the clean-up, to every place that shows them ──────────

-- The warrior's talents as the client answers them one by one, the first two trees' first talents.
local function talentNode(id, tree, x, y, rank, max)
    return { ID = id, posX = x, posY = y, activeRank = rank, maxRanks = max, entryIDs = { id }, groupIDs = { tree },
        cost = 100 + tree, isVisible = true }
end

local function withNodes(figures)
    local out = { nodes = { talentNode(11, 1, 600, 600, 5, 5), talentNode(12, 1, 1200, 600, 0, 3),
        talentNode(21, 2, 6000, 600, 2, 5) } }
    for k, v in pairs(figures) do out[k] = v end
    return out
end

-- A player whose statistics the client's comparison answers.
local function known(over)
    local u = daegun({ statistics = { [328] = "4,812g 73s 12c", [588] = "289", [840] = "41", [839] = "77", [1524] = "300" } })
    for k, v in pairs(over or {}) do u[k] = v end
    return u
end

-- Inspect `guid`, whose unit is in place, and let the client answer both requests.
local function inspected(w, guid, figures)
    answer(w, guid, figures)
    for _ = 1, 4 do
        if #w.m.__compared > 0 then break end
        w.m.__fireTimers()
    end
    w.fire("INSPECT_ACHIEVEMENT_READY", guid)
    for _ = 1, 4 do w.m.__fireTimers() end   -- the read takes a few frames
end

-- A window or a pane with its list measured: the list draws rows only for a height it knows.
local function sized(f)
    f.list.frame:__setGeom(690, 200)
    f.list:Resize()
    return f
end

-- The Search tab on show with its rows read.
local function history(w)
    w.NS.MainWindow.Open("history")
    for _ = 1, 3 do w.m.__fireTimers() end
    return sized(w.NS.Window.Frame().panes.history)
end

local GOLD = "Total gold acquired=4,812g"

local function assertCooking(row, name)
    assertTrue(row.name:GetText():find("^Cooking") ~= nil, name)
    assertEqual(row.points:GetText(), T.forever and "300 / 300" or "300", name)
end

test("endtoend_everywhere: one inspect reaches both cards, their windows and the Search tab's tooltip", world(function(w)
    local boss = T.forever and 1095 or 41293
    w.m.__statistics = { [w.NS.STATISTICS.retail.bosses.category] = { { boss, "Emperor kills (Blackrock Depths)" } } }
    local stats = { [328] = "4,812g 73s 12c", [588] = "289", [840] = "41", [839] = "77", [1524] = "300", [932] = "112", [boss] = "9" }
    w.units.target = known({ statistics = stats })
    w.fire("PLAYER_TARGET_CHANGED")
    w.settle()
    inspected(w, A, withNodes(WARRIOR))
    local NS, k = w.NS, key(w, daegun())
    local p = NS.Store.Person(k)
    assertEqual(p.inspect.ranks, "11:5,21:2")
    assertEqual(NS.Store.Statistics(k).values[328], 48127312)
    -- both cards
    NS.Popup.Show(k)
    fullCard(w, daegun())
    for name, sections in pairs({ card = NS.Window.Frame().cardHost.card.sections, popup = NS.Popup.Frame().sections }) do
        assertEqual(lines(sections.statistics), GOLD, name)
        assertEqual((lines(sections.pve):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")), T.forever and "5-player boss kills=9 · 1 boss,10-player raid boss kills=0,20-player raid boss kills=0,40-player raid boss kills=0"
            or "5-player dungeons entered=112,Dungeon boss kills=9 · 1 boss", name)
        assertTrue(lines(sections.pvp):find("Lifetime kills=1,234,Battlegrounds won / played=41 / 77 · 53%", 1, true) ~= nil, name .. ": " .. lines(sections.pvp))
        assertCooking(sections.professions.rows[1], name)
        assertEqual(sections.statistics.aside:GetText() or "", "", name .. ": as new as the gear")
        assertTrue(sections.talents.link:IsShown() and sections.statistics.link:IsShown(), name)
        assertFalse(sections.interactions.link:IsShown(), name .. ": never grouped with")
    end
    -- the windows, by the cards' own links
    local sections = NS.Popup.Frame().sections
    sections.gear.link:__fire("OnClick", "LeftButton")
    assertTrue(NS.GearWindow.IsShown())
    assertEqual(NS.GearWindow.Frame().level:GetText(), ("Item level %d"):format(math.floor(p.inspect.ilvl + 0.5)))
    sections.talents.link:__fire("OnClick", "LeftButton")
    assertTrue(NS.TalentWindow.IsShown())
    local ranks = {}
    for _, c in ipairs(NS.TalentWindow.Frame().cells) do
        if c:IsShown() then ranks[#ranks + 1] = c.rank:GetText() end
    end
    assertEqual(table.concat(ranks, " "), "5/5 0/3 2/5")
    sections.statistics.link:__fire("OnClick", "LeftButton")
    assertTrue(NS.StatsWindow.IsShown() and not NS.TalentWindow.IsShown())
    local st = NS.StatsWindow.Frame().sections
    assertTrue(st.character:IsShown() and st.pvp:IsShown() and st.professions:IsShown())
    assertEqual(st.dungeon.pairs[1].v:GetText(), "9")
    assertEqual(st.raid40 ~= nil and st.raid40:IsShown(), T.forever, "said on WoW Forever, though no kill was answered")
    assertTrue(NS.Interactions.Open(k))
    assertEqual(NS.Interactions.Frame().empty:GetText(), "No groups or contact with this player yet")
    -- Search
    local row = history(w).list.rows[1]
    assertEqual(row.item.row.key, k)
    assertTrue(row.eye:IsShown())
    local tip = NS.Tip.Read(row)
    assertTrue(tip:find("Gear, item level 61\nTalents, PvP, statistics", 1, true) ~= nil, tip)
end))

test("endtoend_contact: a whisper, a trade and a group reach the card and the Interactions window with their place", world(function(w)
    local ctx, NS = w.m.__context, w.NS
    NS.SetByPath("capture.inspect", false)
    ctx.zone, ctx.subZone = "Westfall", "Sentinel Hill"
    local name = T.forever and "Dae'gun Sunforge" or "Dae'gun-ArgentDawn"
    w.fire("CHAT_MSG_WHISPER", "a word", name, "", "", name, "", 0, 0, "", 0, 1, A, 0)
    w.tick(60)
    w.units.party1 = daegun()
    ctx.inGroup, ctx.inRaid, ctx.groupSize = true, false, 2
    w.fire("GROUP_ROSTER_UPDATE")
    w.settle()
    fullCard(w, daegun())
    local sec = NS.Window.Frame().cardHost.card.sections.interactions
    assertEqual(sec.aside:GetText(), "1 group · 1 contact")
    assertEqual(sec.kv[2].v:GetText(), "Whisper: 1 received")
    sec.link:__fire("OnClick", "LeftButton")
    local rows = sized(NS.Interactions.Frame()).list.rows
    local function line(i) return rows[i].cells[2]:GetText() .. "|" .. rows[i].cells[3]:GetText() .. "|" .. rows[i].cells[4]:GetText() end
    assertEqual(line(2), "Whisper|1 received|Westfall · Sentinel Hill")
    -- the next one while the window is open
    w.tick(60)
    ctx.subZone = "Moonbrook"
    w.units.NPC = daegun()
    w.fire("TRADE_SHOW")
    assertEqual(line(1), "Trade|Trade opened|Westfall · Moonbrook")
end))

test("endtoend_cleanup: Search, Insights and the open cards follow the clean-up of capital nameplates", world(function(w)
    local NS, ctx = w.NS, w.m.__context
    NS.SetByPath("capture.inspect", false)
    NS.SetByPath("capture.cities", "all")
    w.m.time = NS.Capture.now
    w.units.nameplate1, w.units.nameplate2 = daegun(), zul()
    ctx.zone, ctx.subZone = "Durotar", "Razor Hill"
    w.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
    w.tick(7200)
    ctx.zone, ctx.subZone = "Orgrimmar", "Valley of Strength"
    w.fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
    w.fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
    local one, two = key(w, daegun()), key(w, zul())
    NS.MainWindow.Open("insights")
    for _ = 1, 3 do w.m.__fireTimers() end
    assertEqual((NS.InsightsTab.FooterText()), "Showing 3 of 3 sightings · 2 players")
    assertEqual(#history(w).items, 2)
    NS.MainWindow.ShowCard(one)
    NS.Popup.Show(two)
    local card = NS.Window.Frame().cardHost.card
    assertEqual(card.model.stats.seen.text, "2×")
    assertFalse(NS.Popup.Frame().model.stranger)
    local got
    assertTrue(NS.StoreClean.Run(function(n) got = n end))
    for _ = 1, 20 do
        if got then break end
        w.m.__fireTimers()
    end
    assertEqual(got.sightings .. "/" .. got.players, "2/1")
    -- red under: a clean-up that tells nobody
    assertEqual(card.model.stats.seen.text, "1×")
    assertEqual(NS.CardData.Section(card.model, "whereabouts").last, "Durotar · Razor Hill")
    assertTrue(NS.Popup.Frame().model.stranger, "the other one is nobody known now")
    w.tick(600)
    local pane = history(w)
    assertEqual(#pane.items, 1)
    assertEqual(pane.items[1].row.key .. pane.items[1].row.zone, one .. "Durotar")
    NS.MainWindow.Open("insights")
    for _ = 1, 3 do w.m.__fireTimers() end
    NS.Window.Render()
    assertEqual((NS.InsightsTab.FooterText()), "Showing 1 of 1 sightings · 1 player")
end))
