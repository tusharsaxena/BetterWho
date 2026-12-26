-- tests/test_groups.lua — modules/Groups.lua: the group entries a roster change opens and closes,
-- the loot other members receive while grouped, the counts the card reads (spec §6.6, BW-GROUPS).
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local Store, Groups = NS.Store, NS.Groups
local T0 = 1800000000
local SWORD = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r"
local CLOTH = "|cffffffff|Hitem:4306::::::::60:::::|h[Silk Cloth]|h|r"

local function member(over)
    local u = { name = "Dae'gun", realm = "Argent Dawn", guid = "Player-1-0A", level = 70, class = "Warrior",
        classToken = "WARRIOR", race = "Orc", sex = 2, guild = "Night Watch" }
    for k, v in pairs(over or {}) do u[k] = v end
    return u
end

local DAE = function() return Store.Key("Dae'gun", "Argent Dawn") end
local ZUL = function() return Store.Key("Zul", "Argent Dawn") end

-- The player's party: `members` is a list of unit rows, party1.. in order (none: alone).
local function party(members)
    local ctx = M.__context
    for k in pairs(M.__units) do M.__units[k] = nil end
    for i, u in ipairs(members) do M.__units["party" .. i] = u end
    ctx.inGroup, ctx.inRaid, ctx.groupSize = #members > 0, false, #members > 0 and #members + 1 or 0
end

-- Each case: a fresh store, a fixed clock, the player in Elwynn Forest outside any instance, the
-- session's open set forgotten, and everything put back after.
local function fresh(fn)
    return function()
        local before = Store.Attach({})
        Groups.Reset()
        local realNow, clock = Groups.now, T0
        Groups.now = function() return clock end
        local ctx = M.__context
        local saved = { zone = ctx.zone, subZone = ctx.subZone, inGroup = ctx.inGroup, inRaid = ctx.inRaid,
            groupSize = ctx.groupSize, inInstance = ctx.inInstance, instanceType = ctx.instanceType,
            instanceName = ctx.instanceName, difficultyName = ctx.difficultyName }
        ctx.zone, ctx.subZone, ctx.inInstance, ctx.instanceType = "Elwynn Forest", "Goldshire", false, "none"
        local ok, err = pcall(fn, function(s) clock = clock + s end)
        for k in pairs(M.__units) do M.__units[k] = nil end
        for k, v in pairs(saved) do ctx[k] = v end
        Groups.now = realNow
        Groups.Reset()
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function loot(text, guid)
    -- CHAT_MSG_LOOT: text, playerName, languageName, channelName, playerName2, specialFlags,
    -- zoneChannelID, channelIndex, channelBaseName, languageID, lineID, guid
    NS.addon.OnGroupsLoot(NS.addon, "CHAT_MSG_LOOT", text, "", "", "", "", "", 0, 0, "", 0, 1, guid)
end

-- ── the plan's cases ────────────────────────────────────────────────────────────────────────

test("groups_open_close", fresh(function(tick)
    party({ member(), member{ name = "Zul", guid = "Player-1-0B" } })
    Groups.Sync()
    local dae, zul = Groups.For(DAE()), Groups.For(ZUL())
    assertEqual(#dae, 1, "joining opens one entry per member")
    assertEqual(#zul, 1)
    assertEqual(dae[1].start, T0)
    assertEqual(dae[1].stop, nil, "an open entry has no stop")
    assertEqual(dae[1].where, "Elwynn Forest", "the zone where the group was formed")
    -- a second roster pass while nothing changed continues the entry, never a new one
    tick(60)
    Groups.Sync()
    assertEqual(#Groups.For(DAE()), 1)
    -- Zul leaves
    tick(540)
    party({ member() })
    Groups.Sync()
    zul = Groups.For(ZUL())
    assertEqual(zul[1].stop, T0 + 600, "a member who left is closed at the roster change")
    assertEqual(Groups.For(DAE())[1].stop, nil, "the one who stayed is still open")
    -- the group goes into an instance: the open entry takes its name and difficulty
    M.__context.inInstance, M.__context.instanceType = true, "party"
    M.__context.instanceName, M.__context.difficultyName = "The Stonevault", "Mythic"
    NS.addon.OnGroupsWorld(NS.addon, "PLAYER_ENTERING_WORLD")
    dae = Groups.For(DAE())
    assertEqual(dae[1].where, "The Stonevault", "an instance names the entry")
    assertEqual(dae[1].difficulty, "Mythic")
    assertEqual(Groups.For(ZUL())[1].where, "Elwynn Forest", "a closed entry never moves")
    -- the player leaves the group: every open entry closes
    tick(1200)
    party({})
    Groups.Sync()
    assertEqual(Groups.For(DAE())[1].stop, T0 + 1800)
    -- joining again is a second entry, newest first
    tick(100)
    M.__context.inInstance, M.__context.instanceType = false, "none"
    party({ member() })
    Groups.Sync()
    dae = Groups.For(DAE())
    assertEqual(#dae, 2, "a second group is a second entry")
    assertEqual(dae[1].start, T0 + 1900, "newest first")
    assertEqual(dae[1].stop, nil)
    assertEqual(dae[2].stop, T0 + 1800)
end))

test("groups_places: an entry and each item keep the zone and the sub-zone, an old one still reads", fresh(function(tick)
    M.__context.subZone = "Goldshire"
    party({ member() })
    Groups.Sync()
    local entry = Groups.For(DAE())[1]
    assertEqual(entry.zone, "Elwynn Forest")
    assertEqual(entry.sub, "Goldshire")
    -- the dungeon names the entry, so the sub-zone is the dungeon's
    M.__context.inInstance, M.__context.instanceType = true, "party"
    M.__context.instanceName, M.__context.zone, M.__context.subZone = "The Deadmines", "The Deadmines", "Mast Room"
    NS.addon.OnGroupsWorld(NS.addon, "PLAYER_ENTERING_WORLD")
    entry = Groups.For(DAE())[1]
    assertEqual(entry.where, "The Deadmines")
    -- red under: a sub-zone of the city the group was formed in
    assertEqual(entry.sub, "Mast Room")
    tick(30)
    M.__context.subZone = "Ironclad Cove"
    NS.addon.OnGroupsLoot(NS.addon, "CHAT_MSG_LOOT", ("%s receives loot: %s."):format("Dae'gun-ArgentDawn", SWORD))
    local item = Groups.For(DAE())[1].loot[1]
    assertEqual(item[2], SWORD)
    assertEqual(item[3], "The Deadmines")
    assertEqual(item[4], "Ironclad Cove")
    -- an entry stored before places were kept
    Store.Person(DAE()).groups[1] = { start = T0, stop = T0 + 5, zone = "Westfall", loot = { { T0, CLOTH } } }
    entry = Groups.For(DAE())[1]
    assertEqual(entry.where, "Westfall")
    assertEqual(entry.sub, nil)
    assertEqual(entry.loot[1][3], nil)
end))

test("groups_loot_other_member", fresh(function(tick)
    -- chat names a member from another realm "Name-Realm" (the realm without spaces) and one from
    -- the player's own realm by the bare name
    party({ member(), member{ name = "Zul", realm = "Stormrage", guid = "Player-2-0B" },
        member{ name = "Homie", realm = false, guid = "Player-0-0C" } })
    Groups.Sync()
    tick(30)
    loot("Dae'gun-ArgentDawn receives loot: " .. SWORD .. ".")
    local dae = Groups.For(DAE())
    assertEqual(#dae[1].loot, 1, "a member's loot line lands on their open entry")
    assertEqual(dae[1].loot[1][1], T0 + 30)
    assertEqual(dae[1].loot[1][2], SWORD)
    loot("Homie receives loot: " .. SWORD .. ".")
    assertEqual(#Groups.For(Store.Key("Homie"))[1].loot, 1, "a same-realm member by the bare name")
    -- a stack, bonus loot
    loot("Zul-Stormrage receives loot: " .. CLOTH .. "x5.")
    local zul = Groups.For(Store.Key("Zul", "Stormrage"))
    assertEqual(#zul[1].loot, 1, "a stack")
    assertEqual(zul[1].loot[1][2], CLOTH, "the link without the count")
    loot("Dae'gun-ArgentDawn receives bonus loot: " .. CLOTH .. ".")
    assertEqual(#Groups.For(DAE())[1].loot, 2, "bonus loot is loot")
    -- a looter who is not in the group, a secret line, a line with no item: nothing stored
    loot("Stranger receives loot: " .. SWORD .. ".")
    assertEqual(Store.Person(Store.Key("Stranger")), nil, "a non-member's loot is not recorded")
    loot(T.secret("Dae'gun-ArgentDawn receives loot: " .. SWORD .. "."))
    loot("Dae'gun-ArgentDawn receives loot: [Not a link].")
    assertEqual(#Groups.For(DAE())[1].loot, 2, "a secret line and a line without an item are skipped")
    -- a player hyperlink is unwrapped; a name that places nobody falls back to the event's GUID
    loot("|Hplayer:Dae'gun-ArgentDawn|h[Dae'gun-ArgentDawn]|h receives loot: " .. SWORD .. ".")
    assertEqual(#Groups.For(DAE())[1].loot, 3, "a player hyperlink is unwrapped")
    loot("Daegun receives loot: " .. CLOTH .. ".", "Player-1-0A")
    assertEqual(#Groups.For(DAE())[1].loot, 4, "the event's GUID places a looter the name does not")
    loot("Daegun receives loot: " .. CLOTH .. ".", T.secret("Player-1-0A"))
    assertEqual(#Groups.For(DAE())[1].loot, 4, "a secret GUID is not used")
    -- not grouped: nothing is read
    party({})
    Groups.Sync()
    loot("Dae'gun-ArgentDawn receives loot: " .. SWORD .. ".")
    assertEqual(#Groups.For(DAE())[1].loot, 4, "out of a group no line is recorded")
end))

test("groups_ignores_own_loot", fresh(function()
    party({ member() })
    Groups.Sync()
    loot("You receive loot: " .. SWORD .. ".")
    loot("You receive loot: " .. CLOTH .. "x3.")
    loot("You receive item: " .. SWORD .. ".")
    -- the player named in the third person (a log or a rewrite) is not a member either
    loot(M.__context.name .. " receives loot: " .. SWORD .. ".", M.__playerGUID)
    assertEqual(#Groups.For(DAE())[1].loot, 0, "the player's own loot is never recorded")
    assertEqual(Store.Person(Store.Key(M.__context.name)), nil, "and the player never becomes a person")
end))

test("groups_count", fresh(function(tick)
    assertEqual(Groups.Count(DAE()), 0, "never grouped")
    assertEqual(select(2, Groups.Count(DAE())), nil)
    party({ member() })
    Groups.Sync()
    tick(600)
    party({})
    Groups.Sync()
    local n, last = Groups.Count(DAE())
    assertEqual(n, 1)
    assertEqual(last, T0 + 600, "the last group's end")
    tick(3600)
    party({ member() })
    Groups.Sync()
    tick(60)
    n, last = Groups.Count(DAE())
    assertEqual(n, 2)
    assertEqual(last, T0 + 4260, "an open group is now")
end))

-- ── the edges ───────────────────────────────────────────────────────────────────────────────

test("groups: a /reload inside the group continues the entry, a stale one closes where it was last seen",
    fresh(function(tick)
        party({ member(), member{ name = "Zul", guid = "Player-1-0B" } })
        Groups.Sync()
        tick(300)
        NS.addon.OnGroupsLogout(NS.addon, "PLAYER_LOGOUT")
        -- the session ends: the open set is forgotten, the saved entries are not
        Groups.Reset()
        tick(30)
        party({ member() })
        Groups.Sync()
        assertEqual(#Groups.For(DAE()), 1, "still grouped after the reload: the same entry")
        assertEqual(Groups.For(DAE())[1].stop, nil)
        assertEqual(Groups.For(ZUL())[1].stop, T0 + 300, "gone after the reload: closed at the logout stamp")
    end))

test("groups: a pass before the client has loaded the roster closes nothing", fresh(function(tick)
    party({ member() })
    Groups.Sync()
    tick(60)
    -- still in the group, but no member answers yet (login, a zone change)
    for k in pairs(M.__units) do M.__units[k] = nil end
    M.__context.groupSize = 0
    Groups.Sync()
    assertEqual(Groups.For(DAE())[1].stop, nil, "the member's entry stays open")
    party({ member() })
    Groups.Sync()
    assertEqual(#Groups.For(DAE()), 1, "and the next real pass continues it")
end))

-- BW-VFY-M2: a member whose name is still loading ("Unknown") is still in the group: their entry
-- is neither closed nor reopened, so one membership stays one entry
local function loading(u)
    local l = {}
    for k, v in pairs(u) do l[k] = v end
    l.name = M.UNKNOWNOBJECT
    return l
end

test("groups: a member still loading after a reload keeps their entry, never a second one", fresh(function(tick)
    local real = M.UNKNOWNOBJECT
    M.UNKNOWNOBJECT = "Unknown"
    local zul = member{ name = "Zul", guid = "Player-1-0B" }
    party({ member(), zul })
    Groups.Sync()
    tick(300)
    NS.addon.OnGroupsLogout(NS.addon, "PLAYER_LOGOUT")
    Groups.Reset()
    tick(30)
    -- the first pass of the new session: Zul's name has not loaded yet
    party({ member(), loading(zul) })
    Groups.Sync()
    local still = Groups.For(ZUL())[1]
    tick(1)
    party({ member(), zul })
    Groups.Sync()
    -- mid-session: Zul reads Unknown for one pass, then answers again
    tick(60)
    party({ member(), loading(zul) })
    Groups.Sync()
    tick(1)
    party({ member(), zul })
    Groups.Sync()
    M.UNKNOWNOBJECT = real
    -- red under: a pass that treats a loading member as gone (closed, then reopened)
    assertEqual(still.stop, nil, "the loading member's saved entry is not closed at the logout stamp")
    assertEqual(#Groups.For(ZUL()), 1, "one continuous membership is one entry")
    assertEqual(Groups.For(ZUL())[1].stop, nil)
    assertEqual((Groups.Count(ZUL())), 1, "Grouped 1x, not 2x")
end))

test("groups: a loading member with no readable GUID holds every close until the next pass", fresh(function(tick)
    local real = M.UNKNOWNOBJECT
    M.UNKNOWNOBJECT = "Unknown"
    local zul = member{ name = "Zul", guid = "Player-1-0B" }
    local mor = member{ name = "Mor", guid = "Player-1-0D" }
    party({ member(), zul, mor })
    Groups.Sync()
    tick(60)
    -- Dae'gun leaves while Zul reads Unknown with no GUID: nobody can be told apart, nobody closes
    party({ mor, { name = "Unknown", guid = T.secret("Player-1-0B") } })
    Groups.Sync()
    local held = Groups.For(ZUL())[1].stop
    local daeHeld = Groups.For(DAE())[1].stop
    tick(5)
    party({ mor, zul })
    Groups.Sync()
    M.UNKNOWNOBJECT = real
    assertEqual(held, nil, "the unreadable member's entry is held open")
    assertEqual(daeHeld, nil, "a close waits for a pass that reads everyone")
    assertEqual(#Groups.For(ZUL()), 1)
    assertEqual(Groups.For(DAE())[1].stop, T0 + 65, "the next full pass closes the one who left")
end))

test("groups: a member's secret name is skipped, and a group-only person survives the prune", fresh(function()
    party({ member{ name = T.secret("Hidden"), guid = "Player-1-0C" }, member() })
    Groups.Sync()
    assertEqual(#Groups.For(DAE()), 1)
    local r = Store.Attach(nil)
    Store.Attach(r)
    local people = 0
    for _ in pairs(r.people) do people = people + 1 end
    assertEqual(people, 1, "the secret-named member is not stored")
    -- grouped with someone never in sight: no sighting, but the group keeps them past the prune
    assertTrue(Store.Prune(T0 + 10, 50))
    assertTrue(Store.Person(DAE()) ~= nil, "a person with a recent group is kept")
end))

test("groups: purge and forget drop the entries", fresh(function()
    party({ member() })
    Groups.Sync()
    Store.Purge()
    assertEqual(#Groups.For(DAE()), 0)
    assertEqual(Groups.Count(DAE()), 0)
    Groups.Reset()
    Groups.Sync()
    assertEqual(#Groups.For(DAE()), 1, "a purge mid-group opens afresh at the next roster pass")
    Store.Forget(DAE())
    assertEqual(#Groups.For(DAE()), 0)
end))

test("groups_events_wired: the roster, loot, world and logout events, and a stood-down addon records nothing",
    function()
        local iNS, m = T.enableAddon()
        local registered = {}
        for _, r in ipairs(m.__registrations()) do
            if r.kind ~= "message" then registered[r.event] = true end
        end
        for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "CHAT_MSG_LOOT", "PLAYER_ENTERING_WORLD",
                                 "PLAYER_LOGOUT" }) do
            assertTrue(registered[event], event .. " is registered")
        end
        m.__units.party1 = member()
        m.__context.inGroup, m.__context.groupSize = true, 2
        m.__fireEvent("GROUP_ROSTER_UPDATE")
        for _ = 1, 3 do m.__fireTimers() end
        local key = iNS.Store.Key("Dae'gun", "Argent Dawn")
        assertEqual(#iNS.Groups.For(key), 1, "a fired roster event opened the entry")
        iNS.SetByPath("enabled", false)
        m.__fireEvent("CHAT_MSG_LOOT", "Dae'gun receives loot: " .. SWORD .. ".")
        assertEqual(#iNS.Groups.For(key)[1].loot, 0, "a stood-down addon reads no loot")
        assertEqual(iNS.Groups.Sync(), false, "a stood-down sync does nothing")
    end)
