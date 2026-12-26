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
        m.__context.zone = "Elwynn Forest"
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

-- The full card and the popup on `u`, as { name, guild, tags, talents, pvp } each.
local function fullCard(w, u)
    w.NS.MainWindow.ShowCard(key(w, u))
    local card = w.NS.Window.Frame().cardHost.card
    local out = { name = card.header.name:GetText(), guild = card.header.guild:GetText(), pvp = {}, trees = {} }
    local talents, pvp = card.sections.talents, card.sections.pvp
    out.talents = talents:IsShown() and talents.head.text:GetText() or nil
    for _, r in ipairs(talents:IsShown() and talents.rows or {}) do
        if r:IsShown() then out.trees[#out.trees + 1] = r.name:GetText() .. " " .. r.points:GetText() end
    end
    for _, r in ipairs(pvp:IsShown() and pvp.kv or {}) do
        if r:IsShown() then out.pvp[#out.pvp + 1] = r.k:GetText() .. "=" .. r.v:GetText() end
    end
    out.trees, out.pvp = table.concat(out.trees, ","), table.concat(out.pvp, ",")
    return out
end

local function popupCard(w, u)
    w.NS.Popup.Show(key(w, u))
    local f = w.NS.Popup.Frame()
    return { name = f.header.name:GetText(), guild = f.header.guild:GetText(),
        talents = f.sections.talents:IsShown() and f.sections.talents.head.text:GetText() or nil }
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
        assertEqual(card.talents, nil)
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
    local headline = T.forever and "Warrior 31/20/0" or "Arms Warrior"
    assertEqual(full.talents, headline)
    assertEqual(popup.talents, headline)
    assertEqual(full.trees, T.forever and "Arms 31,Fury 20,Protection 0" or "Warrior 34,Arms 33,Colossus 13")
    assertEqual(full.pvp, T.forever and "Rank=5 · Sergeant,Lifetime kills=1234"
        or "Honor level=45,Lifetime kills=1234,2v2=1810,Solo shuffle=2050")
    assertEqual(tag(w, daegun(), "mplus"), (not T.forever) and "M+ 2314" or nil)
    -- a look at another zone's sighting loses none of it
    w.tick(7200)
    w.fire("PLAYER_TARGET_CHANGED")
    assertEqual(fullCard(w, daegun()).talents, headline)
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
    assertEqual(full.talents, T.forever and "Mage 17/34/0" or "Fire Mage")
    assertEqual(popup.talents, full.talents)
    assertEqual(full.pvp, T.forever and "Rank=1 · Scout,Lifetime kills=7" or "Honor level=2,Lifetime kills=7")
    assertEqual(tag(w, zul(), "grouped"), "Grouped 1×")
end))

test("endtoend_nearby: a player only ever seen on a nameplate gets a full card from the nearby pass", world(function(w)
    w.units.nameplate7 = daegun()
    w.fire("NAME_PLATE_UNIT_ADDED", "nameplate7")
    w.settle()
    assertEqual(w.m.__notified[1], "nameplate7")
    answer(w, A, WARRIOR)
    local full = fullCard(w, daegun())
    assertEqual(full.talents, T.forever and "Warrior 31/20/0" or "Arms Warrior")
    assertTrue(full.pvp:find("Lifetime kills=1234", 1, true) ~= nil, full.pvp)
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
    assertTrue(one.pvp:find("Lifetime kills=1234", 1, true) ~= nil, one.pvp)
    assertTrue(two.pvp:find("Lifetime kills=7", 1, true) ~= nil, two.pvp)
    assertFalse(one.talents == two.talents, "and the talents too")
end))
