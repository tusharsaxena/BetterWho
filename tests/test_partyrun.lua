-- tests/test_partyrun.lua: modules/PartyRun.lua, which group the player is in and when the party summary is
-- asked for (BetterWho#6): the complete signals, the boss kill and the way out, the group's end, what holds
-- the ask, one ask a run, who joined since, a battleground's own run, a /reload, another character, the roles.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, Groups, PR = NS.Store, NS.Groups, NS.PartyRun
local T0 = 1800000000
local ctx = M.__context

local PEOPLE = {
    Sefa = { class = "Hunter", classToken = "HUNTER", guid = "Player-1-0A" },
    Bram = { class = "Warrior", classToken = "WARRIOR", guid = "Player-1-0B" },
    Lena = { class = "Priest", classToken = "PRIEST", guid = "Player-1-0C" },
    Odo = { class = "Druid", classToken = "DRUID", guid = "Player-1-0D" },
}
local function K(name) return Store.Key(name, "Argent Dawn") end

-- Each case: a fresh store, a clock the case moves (`w.tick`), the asks recorded in `w.asks`, alone outside,
-- and everything put back after.
local function fresh(fn)
    return function()
        local root = {}
        local before = Store.Attach(root)
        local realNow, realAsk, cfg = Groups.now, NS.PartySummary.Ask, NS.db.profile.party
        local saved, w = {}, { root = root, asks = {}, clock = T0 }
        for _, k in ipairs({ "zone", "subZone", "inGroup", "inRaid", "groupSize", "inInstance", "instanceType",
            "instanceName", "instanceMapID", "difficultyName" }) do saved[k] = ctx[k] or false end
        local realDead, realCombat = M.UnitIsDeadOrGhost, M.InCombatLockdown
        Groups.Reset()
        PR.Reset()
        Groups.now = function() return w.clock end
        NS.PartySummary.Ask = function(run) w.asks[#w.asks + 1] = run end
        local party = {}
        for k, v in pairs(cfg) do party[k] = v end
        NS.db.profile.party = party
        ctx.zone, ctx.subZone, ctx.inInstance, ctx.instanceType = "Elwynn Forest", "Goldshire", false, "none"
        ctx.inGroup, ctx.groupSize = false, 0
        function w.tick(s) w.clock = w.clock + s end
        local ok, err = pcall(fn, w, party)
        for k in pairs(M.__units) do M.__units[k] = nil end
        for k, v in pairs(saved) do ctx[k] = v or nil end
        M.UnitIsDeadOrGhost, M.InCombatLockdown = realDead, realCombat
        NS.db.profile.party = cfg
        Groups.now, NS.PartySummary.Ask = realNow, realAsk
        Groups.Reset()
        PR.Reset()
        Store.Attach(before)
        for _ = 1, 3 do M.__fireTimers() end
        if not ok then error(err, 0) end
    end
end

-- The timers run out.
local function later() M.__fireTimers() end

local function fire(method, ...) NS.addon[method](NS.addon, method, ...) end

-- The player's party: names of PEOPLE in party1.. order (none: alone). `roles[name]` is an assigned role.
local function party(names, roles)
    for k in pairs(M.__units) do M.__units[k] = nil end
    for i, name in ipairs(names) do
        local u = { name = name, realm = "Argent Dawn", level = 60, race = "Human", role = roles and roles[name] }
        for k, v in pairs(PEOPLE[name]) do u[k] = v end
        M.__units["party" .. i] = u
    end
    ctx.inGroup, ctx.inRaid, ctx.groupSize = #names > 0, false, #names > 0 and #names + 1 or 0
    Groups.Sync()
end

-- Where the player is, as a loading screen brings them there: an instance of `kind`, or outside.
local function go(name, kind, map)
    ctx.inInstance, ctx.instanceType = name ~= nil, kind or "none"
    ctx.instanceName, ctx.instanceMapID = name, map
    fire("OnGroupsWorld")
    fire("OnPartyWorld")
end

local function kill(id, won) fire("OnPartyEncounter", id, "A boss", 1, 5, won == false and 0 or 1) end
local function names(run)
    local out = {}
    for i, m in ipairs(run.members) do out[i] = Store.Person(m.key).name end
    table.sort(out)
    return table.concat(out, ",")
end

test("partyrun_not_you: the summary has no row for your own character, whom the history knows", fresh(function(w)
    party({ "Sefa", "Bram" })
    go("Blackmaw Hold", "party", 36)
    local you = NS.Compat.OwnPlayer()
    Store.SetInspect(you, { t = T0, ilvl = 60 })
    -- a saved group that names you, however it came to
    for _, s in pairs(w.root.partyRun) do s.run.members[Store.Key(you.name, you.realm)] = { joined = T0 } end
    w.tick(1800)
    fire("OnPartyComplete")
    assertEqual(#w.asks, 1)
    -- red under: your own row, to rate yourself by
    assertEqual(names(w.asks[1]), "Bram,Sefa")
end))

test("partyrun_complete: the client's word that the run is complete asks at once, and only once", fresh(function(w)
    party({ "Sefa", "Bram" })
    fire("OnPartyComplete")
    assertEqual(#w.asks, 0, "nothing is complete out in the world")
    go("Blackmaw Hold", "party", 36)
    w.tick(1800)
    fire("OnPartyComplete")
    assertEqual(#w.asks, 1)
    local run = w.asks[1]
    assertEqual(run.kind, "dungeon")
    assertEqual(run.place, "Blackmaw Hold")
    assertEqual(run.start, T0)
    assertEqual(run.stop, T0 + 1800)
    assertEqual(names(run), "Bram,Sefa")
    assertEqual(PR.Last(), run)
    -- red under: a second ask from the way out, the last boss or the group's end
    fire("OnPartyComplete")
    kill(5)
    go(nil)
    w.tick(120)
    later()
    party({})
    w.tick(10)
    later()
    assertEqual(#w.asks, 1)
    assertEqual(w.root.partyRun, nil, "nothing kept once the group is over")
end))

test("partyrun_left: out of the instance for a minute after a won boss asks; a lost one or a quick return does not", fresh(function(w)
    party({ "Sefa", "Bram" })
    go("Blackmaw Hold", "party", 36)
    w.tick(1800)
    kill(5, false)
    go(nil)
    w.tick(90)
    later()
    assertEqual(#w.asks, 0, "nobody died but the party")
    go("Blackmaw Hold", "party", 36)
    kill(5)
    local left = w.clock
    go(nil)
    w.tick(30)
    later()
    go("Blackmaw Hold", "party", 36)
    w.tick(60)
    later()
    -- red under: a corpse run or a reconnect read as leaving
    assertEqual(#w.asks, 0)
    go(nil)
    w.tick(60)
    later()
    assertEqual(#w.asks, 1)
    assertEqual(w.asks[1].stop, left + 90, "the run ends where they walked out")
end))

test("partyrun_boss_kill: BOSS_KILL counts too, a secret answer does not, nor a boss out in the world", fresh(function(w)
    party({ "Sefa" })
    fire("OnPartyBossKill", 9, "A world boss")
    go("Blackmaw Hold", "party", 36)
    w.tick(600)
    fire("OnPartyEncounter", 5, "A boss", 1, 5, T.secret(1))
    go(nil)
    fire("OnPartyBossKill", 9, "A world boss")
    w.tick(90)
    later()
    assertEqual(#w.asks, 0)
    go("Blackmaw Hold", "party", 36)
    fire("OnPartyBossKill", T.secret(5), "A boss")
    go(nil)
    w.tick(90)
    later()
    assertEqual(#w.asks, 1, "a kill with no readable id is still a kill")
end))

test("partyrun_ghost: nothing is asked of the dead, and a long corpse run is no way out", fresh(function(w)
    local dead = false
    M.UnitIsDeadOrGhost = function() return dead end
    party({ "Sefa", "Bram" })
    go("Blackmaw Hold", "party", 36)
    w.tick(1800)
    kill(5)
    dead = true
    go(nil)   -- released: a ghost outside
    for _ = 1, 4 do
        w.tick(60)
        later()
    end
    dead = false
    go("Blackmaw Hold", "party", 36)
    w.tick(300)
    later()
    -- red under: four minutes of running back read as four minutes out
    assertEqual(#w.asks, 0)
    dead = true
    go(nil)
    party({})
    w.tick(10)
    later()
    assertEqual(#w.asks, 0, "a ghost thrown out of the group")
    dead = false
    fire("OnPartyFree")
    assertEqual(#w.asks, 1)
end))

test("partyrun_group_ends: the player alone asks, once nobody is back a moment later", fresh(function(w)
    party({ "Sefa", "Bram" })
    w.tick(600)
    party({})
    later()
    party({ "Sefa", "Bram" })   -- the client between two rosters
    w.tick(60)
    later()
    -- red under: a battleground's raid handing the party back read as the end
    assertEqual(#w.asks, 0)
    party({ "Sefa" })
    w.tick(300)
    party({})
    w.tick(5)
    later()
    assertEqual(#w.asks, 1)
    local run = w.asks[1]
    assertEqual(run.kind, "world")
    assertEqual(run.place, "Elwynn Forest")
    assertEqual(run.stop, T0 + 960, "when they were alone, not when it was sure")
    assertEqual(names(run), "Bram,Sefa", "one who left early is listed")
    -- another group at once is another run
    party({ "Lena" })
    w.tick(300)
    party({ "Odo" })
    assertEqual(#w.asks, 2, "a group with nobody of the last one")
    assertEqual(names(w.asks[2]), "Lena")
end))

test("partyrun_held: combat and test mode hold the ask, their end lets it through", fresh(function(w)
    local fighting = true
    M.InCombatLockdown = function() return fighting end
    party({ "Sefa" })
    w.tick(600)
    party({})
    w.tick(5)
    later()
    -- red under: a window over a fight
    assertEqual(#w.asks, 0)
    assertTrue(PR.Counters().held)
    fighting = false
    fire("OnPartyFree")
    assertEqual(#w.asks, 1)

    NS.ToggleTestMode()
    local ok, err = pcall(function()
        party({ "Bram" })
        w.tick(600)
        party({})
        w.tick(5)
        later()
        assertEqual(#w.asks, 1, "a real group over the sample one")
    end)
    if NS.IsTestMode() then NS.ToggleTestMode() end
    NS.Window.Hide()
    if not ok then error(err, 0) end
    assertEqual(#w.asks, 2)
    assertEqual(names(w.asks[2]), "Bram")
end))

test("partyrun_next: another dungeon is a run of its own, the same one again only once a boss dies twice", fresh(function(w)
    party({ "Sefa", "Bram" })
    go("Blackmaw Hold", "party", 36)
    w.tick(1200)
    kill(5)
    go(nil)
    w.tick(20)
    go("Paper Halls", "party", 99)   -- straight into the next one
    assertEqual(#w.asks, 1)
    assertEqual(w.asks[1].place, "Blackmaw Hold")
    local second = w.clock
    w.tick(1200)
    kill(6)
    go(nil)
    w.tick(60)
    later()
    assertEqual(#w.asks, 2)
    assertEqual(w.asks[2].place, "Paper Halls")
    assertEqual(w.asks[2].start, second)
    -- back into the same one for what was left there: the run that was asked about
    go("Paper Halls", "party", 99)
    w.tick(600)
    kill(7)
    go(nil)
    w.tick(60)
    later()
    -- red under: a pause for repairs asked about twice
    assertEqual(#w.asks, 2)
    -- reset and run again: its boss dies a second time
    go("Paper Halls", "party", 99)
    local third = w.clock
    w.tick(600)
    kill(6)
    fire("OnPartyBossKill", 6, "A boss")   -- the client's other word for the same kill
    fire("OnPartyComplete")
    assertEqual(#w.asks, 3)
    go(nil)
    w.tick(60)
    later()
    assertEqual(#w.asks, 3)
    assertEqual(w.asks[3].start, third)
    -- and complete again on a later visit
    go("Paper Halls", "party", 99)
    w.tick(600)
    fire("OnPartyComplete")
    fire("OnPartyComplete")
    assertEqual(#w.asks, 4)
end))

test("partyrun_unfinished: a dungeon left with no boss dead gives its name to the group, and the next takes it over", fresh(function(w)
    party({ "Sefa" })
    go("Blackmaw Hold", "party", 36)
    w.tick(60)
    go(nil)
    w.tick(300)
    go("Molten Sample", "raid", 409)
    w.tick(300)
    go(nil)
    party({})
    w.tick(5)
    later()
    assertEqual(#w.asks, 1)
    assertEqual(w.asks[1].place, "Molten Sample")
    assertEqual(w.asks[1].kind, "raid")
    assertEqual(w.asks[1].start, T0)
end))

test("partyrun_battleground: its end asks, or leaving it where the client says nothing; each match is its own", fresh(function(w)
    party({ "Sefa" })
    go("Sample Gulch", "pvp", 489)
    party({ "Sefa", "Bram", "Lena" })
    w.tick(900)
    fire("OnPartyComplete")
    assertEqual(#w.asks, 1)
    assertEqual(w.asks[1].kind, "battleground")
    assertEqual(names(w.asks[1]), "Bram,Lena,Sefa")
    go(nil)
    party({ "Sefa" })
    w.tick(300)
    go("Sample Gulch", "pvp", 489)
    party({ "Sefa", "Odo" })
    w.tick(900)
    go(nil)
    party({ "Sefa" })
    w.tick(60)
    later()
    assertEqual(#w.asks, 2)
    -- red under: the first match's strangers in the second one's list
    assertEqual(names(w.asks[2]), "Odo,Sefa")
end))

test("partyrun_settings: the switches, the kinds, the least time together, read when it asks", fresh(function(w, cfg)
    local function group(secs)
        party({ "Sefa", "Bram" })
        w.tick(30)
        party({ "Sefa" })
        w.tick(secs - 30)
        party({})
        w.tick(5)
        later()
    end
    group(119)
    assertEqual(#w.asks, 0, "too short to ask about")
    assertEqual(PR.Counters().skipped, 1)
    assertEqual(PR.Last(), nil)
    group(600)
    assertEqual(#w.asks, 1)
    -- red under: someone who left after half a minute listed
    assertEqual(names(w.asks[1]), "Sefa")
    cfg.world = false
    group(600)
    cfg.world, cfg.enabled = true, false
    group(600)
    assertEqual(#w.asks, 1)
    cfg.enabled, cfg.minMinutes = true, 0
    group(60)
    assertEqual(#w.asks, 2)
    assertEqual(names(w.asks[2]), "Bram,Sefa")
end))

-- A /reload or a logout of `secs`: the client stamps, forgets the session and passes the roster again.
local function away(w, secs)
    fire("OnGroupsLogout")
    fire("OnPartyLogout")
    Groups.Reset()
    PR.Reset()
    w.tick(secs)
end

test("partyrun_reload: a reload keeps the start and the boss kill, and never asks again", fresh(function(w)
    party({ "Sefa", "Bram" })
    go("Blackmaw Hold", "party", 36)
    w.tick(1200)
    kill(5)
    away(w, 20)
    go("Blackmaw Hold", "party", 36)
    w.tick(300)
    go(nil)
    w.tick(60)
    later()
    -- red under: a run that lives in the session alone
    assertEqual(#w.asks, 1)
    assertEqual(w.asks[1].start, T0)
    away(w, 20)
    Groups.Sync()
    party({})
    w.tick(10)
    later()
    assertEqual(#w.asks, 1)
    assertEqual(PR.Last(), nil, "the last one is the session's")
end))

test("partyrun_reload_over: a group that ended meanwhile is asked about after a reload, never hours later", fresh(function(w)
    party({ "Sefa", "Bram" })
    w.tick(1200)
    away(w, 30)
    party({})
    PR.Settle()
    assertEqual(#w.asks, 0, "the roster may still be loading")
    w.tick(5)
    later()
    assertEqual(#w.asks, 1)
    assertEqual(w.asks[1].stop, T0 + 1200, "it ended where it was last seen")
    party({ "Sefa", "Bram" })
    w.tick(1200)
    away(w, 4 * 3600)
    party({})
    w.tick(5)
    later()
    assertEqual(#w.asks, 1, "an old group stays gone")
    assertEqual(w.root.partyRun, nil)
    -- the same people hours later are a new group
    party({ "Sefa", "Bram" })
    w.tick(1200)
    away(w, 4 * 3600)
    party({ "Sefa", "Bram" })
    local start = w.clock
    w.tick(300)
    party({})
    w.tick(5)
    later()
    assertEqual(#w.asks, 2)
    assertEqual(w.asks[2].start, start)
end))

test("partyrun_reload_held: an ask held by a fight outlives a reload in it", fresh(function(w)
    M.InCombatLockdown = function() return true end
    party({ "Sefa" })
    w.tick(600)
    party({})
    w.tick(5)
    later()
    away(w, 20)
    fire("OnPartyFree")
    M.InCombatLockdown = function() return false end
    Groups.Sync()
    assertEqual(#w.asks, 1)
    assertEqual(w.root.partyRun, nil)
end))

test("partyrun_reload_waiting: a reload on the way out, or as the group ends, loses neither ask", fresh(function(w)
    party({ "Sefa" })
    go("Blackmaw Hold", "party", 36)
    w.tick(1200)
    kill(5)
    go(nil)
    away(w, 20)
    M.__timers = {}
    go(nil)
    w.tick(50)
    later()
    -- red under: a timer that went with the session
    assertEqual(#w.asks, 1)
    assertEqual(w.asks[1].stop, T0 + 1200)
    party({ "Bram" })
    w.tick(600)
    party({})
    away(w, 2)
    M.__timers = {}
    party({})
    w.tick(5)
    later()
    assertEqual(#w.asks, 2)
    assertEqual(w.asks[2].stop, T0 + 1870)
end))

test("partyrun_overlay: the run is kept in the player's own root, never the sample's", fresh(function(w)
    local sample = {}
    Store.Overlay(sample)
    local ok, err = pcall(party, { "Sefa" })
    Store.Overlay(nil)
    if not ok then error(err, 0) end
    assertTrue(w.root.partyRun ~= nil)
    assertEqual(sample.partyRun, nil)
end))

test("partyrun_roles: the assigned role, else the talents when they settle it, else nothing; tagged only when asked", fresh(function(w, cfg)
    local function trees(key, class, ...)
        local list = {}
        for i, n in ipairs({ ... }) do list[i] = { name = "T" .. i, points = n } end
        Store.SetInspect({ name = key, realm = "Argent Dawn", class = class, guid = PEOPLE[key].guid },
            { t = T0, ilvl = 60, trees = list })
    end
    local function tags(name)
        local out = {}
        for i, tag in ipairs(Store.Person(K(name)).tags or {}) do out[i] = tag.auto end
        return table.concat(out, ",")
    end
    party({ "Sefa", "Bram", "Lena", "Odo" }, { Odo = "HEALER" })
    trees("Bram", "WARRIOR", 5, 5, 41)
    trees("Lena", "PRIEST", 10, 30, 11)
    trees("Odo", "DRUID", 0, 51, 0)
    w.tick(60)
    party({})
    w.tick(5)
    later()
    -- red under: a tag for a group nobody asks about
    assertEqual(tags("Sefa") .. tags("Bram") .. tags("Odo"), "")
    party({ "Sefa", "Bram", "Lena", "Odo" }, { Odo = "HEALER" })
    w.tick(600)
    party({})   -- the units are gone, the role is not
    w.tick(5)
    later()
    assertEqual(#w.asks, 1)
    assertEqual(tags("Sefa"), "DAMAGER", "a hunter has no other role")
    assertEqual(tags("Odo"), "HEALER", "assigned")
    -- the trees say it on WoW Forever alone: Retail's are the class's, the spec's and the hero's
    assertEqual(tags("Bram"), T.forever and "TANK" or "")
    assertEqual(tags("Lena"), T.forever and "HEALER" or "", "both of the first two trees heal")
    cfg.roleTags = false
    Store.RemoveTag(K("Sefa"), 1)
    party({ "Bram" }, { Bram = "DAMAGER" })
    w.tick(600)
    party({})
    w.tick(5)
    later()
    assertEqual(#w.asks, 2)
    assertEqual(tags("Bram"), T.forever and "TANK" or "")
end))

test("partyrun_unsettled: Feral, an even split and a hybrid's damage trees settle no role", fresh(function()
    local function role(class, a, b, c)
        return PR.TreeRole(class, { { points = a }, { points = b }, { points = c } })
    end
    assertEqual(role("DRUID", 0, 51, 0), nil)
    assertEqual(role("DRUID", 10, 0, 41), "HEALER")
    assertEqual(role("PALADIN", 26, 25, 0), "HEALER")
    assertEqual(role("PALADIN", 21, 20, 10), nil, "the most points, and still less than half")
    assertEqual(role("WARRIOR", 31, 20, 0), nil)
    assertEqual(role("SHAMAN", 0, 0, 0), nil)
    assertEqual(PR.TreeRole("SHAMAN", { { points = 51 } }), nil)
    assertEqual(PR.TreeRole("MAGE", nil), "DAMAGER")
    assertEqual(PR.TreeRole(nil, nil), nil)
end))

test("partyrun_forgotten: someone forgotten meanwhile is not listed, and a group of nobody is not asked about", fresh(function(w)
    party({ "Sefa", "Bram" })
    w.tick(600)
    party({})
    Store.Forget(K("Bram"))
    w.tick(5)
    later()
    assertEqual(names(w.asks[1]), "Sefa")
    party({ "Sefa" })
    w.tick(600)
    party({})
    Store.Forget(K("Sefa"))
    w.tick(5)
    later()
    assertEqual(#w.asks, 1)
end))

test("partyrun_stand_down: the addon off forgets the session, and what comes after is read afresh", fresh(function(w)
    party({ "Sefa" })
    w.tick(600)
    party({})
    w.tick(5)
    later()
    assertTrue(PR.Last() ~= nil)
    party({ "Bram" })
    for _, step in ipairs(NS.STAND_DOWN) do step() end
    assertEqual(PR.Last(), nil)
    assertEqual(w.root.partyRun[NS.Compat.CharacterKey()].seen, w.clock, "stamped, as the group entries are")
    w.tick(3600)
    party({})
    w.tick(5)
    later()
    assertEqual(#w.asks, 1, "an hour off is not a group that just ended")
    local real = NS.IsStoodDown
    NS.IsStoodDown = function() return true end
    local ok, err = pcall(function()
        fire("OnPartyComplete")
        fire("OnPartyWorld")
        fire("OnPartyFree")
        later()
    end)
    NS.IsStoodDown = real
    if not ok then error(err, 0) end
end))

test("partyrun_events: every signal is a feature event, so a client that lacks one is tolerated", function()
    local _, by = NS.FeatureEvents()
    for _, event in ipairs({ "LFG_COMPLETION_REWARD", "CHALLENGE_MODE_COMPLETED", "PVP_MATCH_COMPLETE",
        "ENCOUNTER_END", "BOSS_KILL", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_ALIVE",
        "PLAYER_UNGHOST", "PLAYER_ROLES_ASSIGNED", "PLAYER_LOGOUT" }) do
        local found = false
        for _, method in ipairs(by[event] or {}) do
            if method:find("^OnParty") then found = type(NS.addon[method]) == "function" end
        end
        assertTrue(found, event)
    end
    assertFalse(PR.Counters().held)
end)

-- ── the review's findings (run-1 to run-8) ──────────────────────────────────────────────────

local function me() return NS.Compat.CharacterKey() end

-- Log `name` in after the last character's logout `secs` ago.
local function login(w, secs, name)
    away(w, secs)
    ctx.name = name
end

test("partyrun_alt: another character has a run of its own, and neither ends nor goes on with the first one's", fresh(function(w)
    local main = ctx.name
    local ok, err = pcall(function()
        party({ "Sefa", "Bram" })
        go("Blackmaw Hold", "raid", 36)
        w.tick(1200)
        kill(5)
        login(w, 60, "Secondchar")
        go(nil)
        party({})
        w.tick(5)
        later()
        -- red under: one saved run for the whole account
        assertEqual(#w.asks, 0, "the first one's group has not ended")
        party({ "Sefa" })
        w.tick(300)
        party({})
        w.tick(5)
        later()
        assertEqual(#w.asks, 1)
        assertEqual(w.asks[1].kind, "world", "a friend of both is no reason to go on with the raid")
        login(w, 60, main)
        go("Blackmaw Hold", "raid", 36)
        party({ "Sefa", "Bram" })
        w.tick(600)
        party({})
        w.tick(5)
        later()
        assertEqual(#w.asks, 2)
        assertEqual(w.asks[2].start, T0)
        assertEqual(names(w.asks[2]), "Bram,Sefa")
        assertEqual(w.root.partyRun, nil)
    end)
    ctx.name = main
    if not ok then error(err, 0) end
end))

test("partyrun_saved_bound: every character's old entry goes at a login, and so does one with no stamp", fresh(function(w)
    w.root.partyRun = { old = { run = {}, seen = T0 - 601 }, bare = { run = {} }, new = { run = {}, seen = T0 - 60 },
        seen = T0 }
    party({ "Sefa" })
    -- red under: only one's own entry looked at, or the table of before characters read as one
    local kept = {}
    for who in pairs(w.root.partyRun) do kept[#kept + 1] = who end
    table.sort(kept)
    local want = { "new", me() }
    table.sort(want)
    assertEqual(table.concat(kept, ","), table.concat(want, ","))
end))

test("partyrun_premade: a party goes on through a battleground, whoever loads in first, and each is asked about once", fresh(function(w)
    party({ "Sefa" })
    w.tick(600)
    ctx.inInstance, ctx.instanceType, ctx.instanceName, ctx.instanceMapID = true, "pvp", "Sample Gulch", 489
    party({ "Bram", "Lena" })
    fire("OnPartyWorld")
    -- red under: the first roster of strangers read as the end of the party
    assertEqual(#w.asks, 0)
    w.tick(20)
    party({ "Bram", "Lena", "Sefa" })
    w.tick(900)
    fire("OnPartyComplete")
    assertEqual(#w.asks, 1)
    assertEqual(w.asks[1].kind, "battleground")
    assertEqual(w.asks[1].start, T0 + 600)
    assertEqual(names(w.asks[1]), "Bram,Lena,Sefa")
    party({ "Bram", "Lena" })   -- the friend is out first
    go(nil)                     -- and the match's roster is still there for a moment
    assertEqual(#w.asks, 1)
    party({ "Sefa" })
    w.tick(300)
    later()
    party({})
    w.tick(5)
    later()
    assertEqual(#w.asks, 2)
    assertEqual(w.asks[2].kind, "world")
    assertEqual(w.asks[2].start, T0)
    assertEqual(names(w.asks[2]), "Sefa", "the match's people are the match's")
    assertEqual(w.root.partyRun, nil)
end))

test("partyrun_two_ends: a match and the party that end in one look are both asked about, in order", fresh(function(w, cfg)
    local function both()
        party({ "Sefa" })
        w.tick(300)
        ctx.inInstance, ctx.instanceType, ctx.instanceName, ctx.instanceMapID = true, "pvp", "Sample Gulch", 489
        party({ "Bram", "Lena" })
        fire("OnPartyWorld")
        w.tick(900)
        go(nil)
        party({ "Sefa" })
        w.tick(57)
        party({})
        w.tick(5)
        later()
    end
    both()
    -- red under: the party's ask written over the match's
    assertEqual(#w.asks, 2)
    assertEqual(w.asks[1].kind, "battleground")
    assertEqual(w.asks[2].kind, "world")
    -- red under: an ask the settings refuse written over one that waits for combat to end
    cfg.world = false
    M.InCombatLockdown = function() return true end
    both()
    M.InCombatLockdown = function() return false end
    fire("OnPartyFree")
    assertEqual(#w.asks, 3)
    assertEqual(w.asks[3].kind, "battleground")
end))

test("partyrun_same_place: a loading screen from one copy of a dungeon into the next, never outside, is seen", fresh(function(w)
    party({ "Sefa", "Bram" })
    go("Blackmaw Hold", "party", 36)
    w.tick(1200)
    kill(5)
    fire("OnPartyComplete")
    assertEqual(#w.asks, 1)
    NS.addon.OnPartyWorld(NS.addon, "PLAYER_ENTERING_WORLD", false, true)
    fire("OnPartyComplete")
    kill(5)
    fire("OnPartyComplete")
    assertEqual(#w.asks, 1, "a /reload is no other copy")
    party({ "Sefa", "Odo" })
    local second = w.clock
    go("Blackmaw Hold", "party", 36)
    w.tick(1200)
    kill(5)
    fire("OnPartyComplete")
    -- red under: the second complete taken for the first one said twice
    assertEqual(#w.asks, 2)
    assertEqual(w.asks[2].start, second)
    assertEqual(names(w.asks[2]), "Odo,Sefa")
end))

test("partyrun_solo_match: a battleground with no party of one's own is asked about, and leaves nothing behind", fresh(function(w)
    go("Sample Gulch", "pvp", 489)
    party({ "Bram", "Lena" })
    w.tick(900)
    away(w, 20)   -- a reload in it
    go("Sample Gulch", "pvp", 489)
    party({})     -- an empty roster in a match ends nothing
    party({ "Bram", "Lena" })
    w.tick(100)
    go(nil)
    party({})
    w.tick(61)
    later()
    assertEqual(#w.asks, 1)
    assertEqual(w.asks[1].stop, T0 + 1020)
    assertEqual(names(w.asks[1]), "Bram,Lena")
    w.tick(5)
    later()
    assertEqual(#w.asks, 1)
    assertEqual(w.root.partyRun, nil)
end))

test("partyrun_match_after_dungeon: the dungeon left for a battleground is asked about once, and is still the party's after it", fresh(function(w)
    party({ "Sefa" })
    go("Blackmaw Hold", "party", 36)
    w.tick(600)
    kill(5)
    go("Sample Gulch", "pvp", 489)
    assertEqual(#w.asks, 1)
    assertEqual(w.asks[1].kind, "dungeon")
    party({ "Sefa", "Bram" })
    w.tick(600)
    go("Blackmaw Hold", "party", 36)
    -- red under: a match left for another instance waiting for its minute outside
    assertEqual(#w.asks, 2)
    assertEqual(w.asks[2].kind, "battleground")
    party({ "Sefa" })
    w.tick(600)
    fire("OnPartyComplete")
    party({})
    w.tick(5)
    later()
    assertEqual(#w.asks, 2, "the same dungeon, asked about already")
end))

test("partyrun_repairs: the only complete, after a break for repairs, is no second run", fresh(function(w)
    party({ "Sefa", "Bram" })
    go("Blackmaw Hold", "party", 36)
    w.tick(1200)
    kill(5)
    go(nil)
    w.tick(61)
    later()
    assertEqual(#w.asks, 1)
    go("Blackmaw Hold", "party", 36)
    w.tick(600)
    kill(6)
    fire("OnPartyComplete")
    -- red under: the first complete read as proof of a reset
    assertEqual(#w.asks, 1)
    go(nil)
    w.tick(90)
    later()
    go("Blackmaw Hold", "party", 36)
    local second = w.clock
    w.tick(600)
    fire("OnPartyComplete")
    assertEqual(#w.asks, 2, "a second complete is")
    assertEqual(w.asks[2].start, second)
end))

test("partyrun_turnover: whoever joined after the ask is asked about at the group's end, and nobody twice", fresh(function(w)
    local skipped = PR.Counters().skipped
    party({ "Sefa" })
    go("Blackmaw Hold", "party", 36)
    w.tick(1200)
    fire("OnPartyComplete")
    go(nil)
    w.tick(60)
    later()
    party({ "Sefa", "Lena" })
    local joined = w.clock
    w.tick(60)
    party({ "Lena", "Odo" })
    w.tick(7200)
    party({ "Lena", "Odo", "Bram" })
    assertEqual(#w.asks, 1)
    w.tick(60)
    party({})
    w.tick(5)
    later()
    -- red under: a group that nobody of the first ask is in ending without a word
    assertEqual(#w.asks, 2)
    assertEqual(names(w.asks[2]), "Lena,Odo", "neither Sefa again nor Bram's one minute")
    assertEqual(w.asks[2].start, joined, "the time together is theirs")
    assertEqual(w.asks[2].stop, w.clock - 5)
    assertEqual(PR.Counters().skipped, skipped)
end))

test("partyrun_joined_between: one who joined between two dungeons is asked about with the second, or as it begins when gone", fresh(function(w)
    party({ "Sefa" })
    go("Blackmaw Hold", "party", 36)
    w.tick(1200)
    fire("OnPartyComplete")
    go(nil)
    party({ "Sefa", "Lena", "Odo" })
    local joined = w.clock
    w.tick(600)
    party({ "Sefa", "Odo" })
    go("Paper Halls", "party", 99)
    -- red under: Lena's ten minutes lost with the run
    assertEqual(#w.asks, 2)
    assertEqual(names(w.asks[2]), "Lena")
    w.tick(60)
    party({})
    w.tick(5)
    later()
    assertEqual(#w.asks, 3)
    assertEqual(names(w.asks[3]), "Odo", "eleven minutes together, one of them in here")
    assertEqual(w.asks[3].members[1].joined, joined)
end))

test("partyrun_held_joiners: those who joined while the ask waited are added to it, and a short group never takes its place", fresh(function(w)
    local dead = true
    M.UnitIsDeadOrGhost = function() return dead end
    party({ "Sefa" })
    go("Blackmaw Hold", "party", 36)
    w.tick(1200)
    fire("OnPartyComplete")
    party({ "Sefa", "Lena" })
    w.tick(600)
    party({})
    w.tick(5)
    later()
    party({ "Odo" })
    w.tick(30)
    party({})
    w.tick(5)
    later()
    dead = false
    fire("OnPartyFree", "PLAYER_ALIVE")
    -- red under: the newest ask alone, whatever it holds
    assertEqual(#w.asks, 1)
    assertEqual(names(w.asks[1]), "Lena,Sefa")
    assertEqual(w.asks[1].start, T0)
end))

test("partyrun_minute_alive: the minute outside starts again when the player is back to life, not when a fight ends", fresh(function(w)
    local dead = false
    M.UnitIsDeadOrGhost = function() return dead end
    party({ "Sefa" })
    go("Blackmaw Hold", "party", 36)
    w.tick(1200)
    kill(5)
    dead = true
    go(nil)
    w.tick(55)
    dead = false
    NS.addon:OnPartyFree("PLAYER_UNGHOST")
    w.tick(6)
    later()
    -- red under: a clock moved only when its timer finds the player dead
    assertEqual(#w.asks, 0)
    w.tick(30)
    NS.addon:OnPartyFree("PLAYER_REGEN_ENABLED")
    w.tick(25)
    PR.Settle()
    assertEqual(#w.asks, 1)
    assertEqual(w.asks[1].stop, T0 + 1200, "the run ended where they walked out")
end))

test("partyrun_early_leaver: one who left during the visit that proves the reset is in the new run's list", fresh(function(w)
    party({ "Sefa", "Bram", "Lena" })
    go("Blackmaw Hold", "party", 36)
    w.tick(1200)
    fire("OnPartyComplete")
    go(nil)
    w.tick(90)
    party({ "Sefa", "Bram" })
    go("Blackmaw Hold", "party", 36)
    local second = w.clock
    w.tick(1500)
    party({ "Sefa" })
    w.tick(60)
    fire("OnPartyComplete")
    assertEqual(#w.asks, 2)
    -- red under: only those still here carried over, or Lena, who left before it
    assertEqual(names(w.asks[2]), "Bram,Sefa")
    for _, m in ipairs(w.asks[2].members) do
        assertEqual(m.joined, second)
        assertEqual(m.left, m.key == K("Bram") and second + 1500 or nil)
    end
end))

test("partyrun_sim_logout: a logout in a simulation leaves the real run stamped, so it is never asked about days later", fresh(function(w)
    party({ "Sefa" })
    w.tick(600)
    party({})
    local ok, err = pcall(function()
        assertTrue(NS.Sim:Start({ scenario = "who" }))
        w.tick(30)
        fire("OnGroupsLogout")
        fire("OnPartyLogout")
        -- red under: the stamp in the simulation's root alone
        assertEqual(w.root.partyRun[me()].seen, T0 + 600)
    end)
    Groups.Reset()
    PR.Reset()
    if NS.Sim:IsActive() then NS.Sim:Stop() end
    NS.Window.Hide()
    if not ok then error(err, 0) end
    M.__timers = {}
    w.tick(86400)
    party({})
    w.tick(5)
    later()
    fire("OnPartyFree")
    assertEqual(#w.asks, 0)
    assertEqual(w.root.partyRun, nil)
end))

test("partyrun_former_member: a new group with someone who had left the old one is another run", fresh(function(w)
    party({ "Sefa", "Bram" })
    w.tick(600)
    party({ "Sefa" })
    w.tick(300)
    party({})
    w.tick(2)
    party({ "Bram" })
    -- red under: anyone ever in the run holding it together
    assertEqual(#w.asks, 1)
    assertEqual(w.asks[1].stop, T0 + 900)
    assertEqual(names(w.asks[1]), "Bram,Sefa")
    later()
    w.tick(600)
    party({})
    w.tick(5)
    later()
    assertEqual(#w.asks, 2)
    assertEqual(w.asks[2].start, T0 + 902)
    assertEqual(names(w.asks[2]), "Bram")
end))

test("partyrun_logout_loading: a logout before the first roster pass does not make an old run new", fresh(function(w)
    party({ "Sefa" })
    w.tick(600)
    away(w, 500)
    fire("OnPartyLogout")   -- and out again before the roster was there
    w.tick(500)
    party({})
    w.tick(5)
    later()
    -- red under: a stamp by a session that never saw the group
    assertEqual(#w.asks, 0)
end))
