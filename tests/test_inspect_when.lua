-- tests/test_inspect_when.lua: modules/InspectWhen.lua: what makes an automatic inspect happen (the target, the
-- group until each member is read, the end of a fight, the ready check, a won boss or a finished run, a trade or a
-- duel), what a level change does, and that a raid of forty in a city stays cheap. The timers run on a clock here,
-- and a client that answers each inspect a moment later stands in for the game's.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local Store, Inspect, When, addon = NS.Store, NS.Inspect, NS.InspectWhen, NS.addon
local T0 = 1800000000
local HELM = "|cffa335ee|Hitem:19019::::::::60:::::|h[Crown]|h|r"

local function guidOf(i) return ("Player-1-%04d"):format(i) end

local function member(i, over)
    local letter = string.char(97 + i % 26)
    local u = { name = "Mem" .. letter .. string.char(97 + math.floor(i / 26)), realm = "Argent Dawn", guid = guidOf(i), level = 60,
        class = "Warrior", classToken = "WARRIOR", race = "Orc", sex = 2, items = { [1] = HELM }, ilvl = 60, spec = 71 }
    for k, v in pairs(over or {}) do u[k] = v end
    return u
end

local function personOf(u) return Store.Person(Store.Key(u.name, u.realm)) end
local function isRead(u)
    local p = personOf(u)
    return p ~= nil and p.inspect ~= nil
end

-- What a case works with: the clock, the timers waiting, what was sent, who does not answer.
local w

local function runFor(seconds)
    local stop = w.clock + seconds
    while true do
        local best
        for _, t in ipairs(w.timers) do
            if t.at <= stop and (not best or t.at < best.at) then best = t end
        end
        if not best then break end
        for i, t in ipairs(w.timers) do
            if t == best then table.remove(w.timers, i) break end
        end
        w.clock = math.max(w.clock, best.at)
        w.ran = w.ran + 1
        best.fn()
    end
    w.clock = stop
end

local function party(...)
    local units = { ... }
    M.__context.inGroup, M.__context.inRaid, M.__context.groupSize = #units > 0, false, #units + 1
    for i, u in ipairs(units) do M.__units["party" .. i] = u end
end

local function alone()
    M.__context.inGroup, M.__context.inRaid, M.__context.groupSize = false, false, 0
    for i = 1, 4 do M.__units["party" .. i] = nil end
end

local function fire(method, event, ...) addon[method](addon, event, ...) end
local function roster() fire("OnInspectRoster", "GROUP_ROSTER_UPDATE") end

local function inCombat(on) M.InCombatLockdown = function() return on end end

local function sentTo(guid)
    local n = 0
    for _, s in ipairs(w.sent) do
        if s.guid == guid then n = n + 1 end
    end
    return n
end

local MOCKS = { "InCombatLockdown", "NotifyInspect" }

local function fresh(fn)
    return function()
        local before = Store.Attach({})
        Inspect.Reset()
        NS.InspectStats.Reset()
        addon:CancelAllTimers()
        w = { clock = 100, timers = {}, sent = {}, silent = {}, ran = 0 }
        local ctx, saved, mocks = M.__context, {}, {}
        for k, v in pairs(ctx) do saved[k] = v end
        for _, k in ipairs(MOCKS) do mocks[k] = M[k] end
        local now, stamp, capNow = Inspect.now, Inspect.stamp, NS.Capture.now
        Inspect.now = function() return w.clock end
        Inspect.stamp = function() return T0 + w.clock end
        NS.Capture.now = Inspect.stamp
        local schedule, cancel = addon.ScheduleTimer, addon.CancelTimer
        addon.ScheduleTimer = function(_, run, delay)
            local t = { fn = run, at = w.clock + delay }
            w.timers[#w.timers + 1] = t
            return t
        end
        addon.CancelTimer = function(_, h)
            for i, t in ipairs(w.timers) do
                if t == h then table.remove(w.timers, i) return end
            end
        end
        local statistics, cities = NS.db.profile.capture.statistics, NS.db.profile.capture.cities
        NS.db.profile.capture.statistics = false
        ctx.zone = "Elwynn Forest"
        M.NotifyInspect = function(unit)
            local guid = M.UnitGUID(unit)
            w.sent[#w.sent + 1] = { guid = guid, unit = unit, at = w.clock }
            if w.silent[guid] then return end
            addon:ScheduleTimer(function()
                fire("OnInspectHonor", "INSPECT_HONOR_UPDATE")
                fire("OnInspectReady", "INSPECT_READY", guid)
            end, 0.3)
        end
        alone()
        local ok, err = pcall(fn)
        for k in pairs(M.__units) do M.__units[k] = nil end
        for k in pairs(ctx) do ctx[k] = saved[k] end
        for k, v in pairs(saved) do ctx[k] = v end
        for _, k in ipairs(MOCKS) do M[k] = mocks[k] end
        Inspect.now, Inspect.stamp, NS.Capture.now = now, stamp, capNow
        NS.db.profile.capture.statistics, NS.db.profile.capture.cities = statistics, cities
        NS.Groups.Reset()
        Inspect.Reset()
        addon.ScheduleTimer, addon.CancelTimer = schedule, cancel
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

-- The raid: `far` of its 39 others out of range, and a crowd of nameplates round it in Stormwind.
local function raidInCity(far)
    local units = {}
    M.__context.zone = "Stormwind City"
    M.__context.inGroup, M.__context.inRaid, M.__context.groupSize = true, true, 40
    for i = 1, 39 do
        units[i] = member(i, { inRange = i > far })
        M.__units["raid" .. i] = units[i]
    end
    M.__units.raid40 = member(40, { guid = M.__playerGUID })
    for i = 1, 40 do M.__units["nameplate" .. i] = member(100 + i) end
    NS.Groups.Reset()
    NS.Groups.Sync()   -- the members are known by their group entry, whatever In capital cities says
    return units
end

-- ── the group, until each is read ───────────────────────────────────────────────────────────────

test("when_missing: a member too far away is looked for again until read, and then nothing is left running", fresh(function()
    local near, far = member(1), member(2, { inRange = false })
    party(near, far)
    roster()
    runFor(30)
    assertTrue(isRead(near), "the one in range at once")
    assertTrue(not isRead(far))
    far.inRange = true
    runFor(When.LOOK_MAX + 5)
    -- red under: a job dropped for good because its player was out of range
    assertTrue(isRead(far), "the other once they came near")
    assertEqual(#w.sent, 2, "each asked for once")
    runFor(When.LOOK_MAX)
    assertEqual(#w.timers, 0, "everyone is read: no timer")
end))

test("when_spacing: the looks for a member who never comes near grow apart, one timer at a time, and end with the group", fresh(function()
    party(member(1, { inRange = false }))
    roster()
    runFor(2)
    local before, most = w.ran, 0
    for _ = 1, 360 do
        runFor(10)
        most = math.max(most, #w.timers)
    end
    -- red under: a look every few seconds for as long as the group lasts
    assertTrue(w.ran - before <= 3600 / When.LOOK_MAX + 5, "looks in an hour: " .. w.ran - before)
    assertEqual(most, 1)
    assertEqual(#w.sent, 0)
    alone()
    runFor(When.LOOK_MAX + 1)
    assertEqual(#w.timers, 0, "none when alone")
end))

test("when_off: no timer runs with the settings off, nor in combat, and combat's end takes it up again", fresh(function()
    local far = member(1, { inRange = false })
    for _, key in ipairs({ "inspect", "world" }) do
        NS.SetByPath("capture." .. key, false)
        party(far)
        roster()
        runFor(5)
        assertEqual(#w.timers, 0, key .. " off")
        NS.SetByPath("capture." .. key, true)
    end
    roster()
    runFor(5)
    assertEqual(#w.timers, 1)
    inCombat(true)
    runFor(When.LOOK_MAX + 1)
    assertEqual(#w.timers, 0, "in combat")
    far.inRange = true
    inCombat(false)
    fire("OnInspectAfterCombat", "PLAYER_REGEN_ENABLED")
    runFor(5)
    assertTrue(isRead(far))
end))

test("when_silent: a member whose inspect never answers is given up after a few tries", fresh(function()
    party(member(1))
    w.silent[guidOf(1)] = true
    roster()
    runFor(3600)
    -- red under: an inspect a minute for as long as the group lasts
    assertEqual(#w.sent, When.MISSES)
    assertEqual(#w.timers, 0)
end))

test("when_partial: a member with an item that never loads is given up by the looks, though another stays out of reach", fresh(function()
    party(member(1, { ids = { [5] = 777 } }), member(2, { inRange = false }))
    local looks = When.State().looks
    roster()
    runFor(3600)
    looks = When.State().looks - looks
    assertEqual(personOf(member(1)).inspect.partial, true)
    -- red under: a stored inspect that is never complete taken for a success, and asked for again every minute
    assertEqual(sentTo(guidOf(1)), When.MISSES)
    assertTrue(looks <= 3600 / When.LOOK_MAX + 5 * When.MISSES, "looks: " .. looks)
end))

-- Statistics on, with a client that answers only the members `answers` holds. Runs `fn(count)`, `count(guid)` the
-- comparisons asked for of one.
local function withStatistics(answers, fn)
    local asked, set = {}, M.SetAchievementComparisonUnit
    M.SetAchievementComparisonUnit = function(unit)
        local guid = M.UnitGUID(unit)
        asked[#asked + 1] = guid
        set(unit)
        if answers[guid] then
            addon:ScheduleTimer(function() fire("OnStatisticsReady", "INSPECT_ACHIEVEMENT_READY", guid) end, 0.3)
        end
    end
    NS.db.profile.capture.statistics = true
    local ok, err = pcall(fn, function(guid)
        local n = 0
        for _, g in ipairs(asked) do
            if g == guid then n = n + 1 end
        end
        return n
    end)
    M.SetAchievementComparisonUnit = set
    NS.InspectStats.Reset()
    if not ok then error(err, 0) end
end

test("when_statistics: a look asks for no statistics again of someone who did not answer", fresh(function()
    withStatistics({}, function(count)
        party(member(1), member(2, { inRange = false }))
        roster()
        runFor(3600)
        assertEqual(sentTo(guidOf(1)), 1)
        -- red under: a comparison a minute while another member is out of reach
        assertEqual(count(guidOf(1)), 1)
    end)
end))

test("when_forgotten: a forgotten member is not read again by itself while the group lasts, until asked for by hand", fresh(function()
    local near, far = member(1), member(2, { inRange = false })
    local key = Store.Key(near.name, near.realm)
    party(near, far)
    roster()
    runFor(30)
    assertTrue(isRead(near))
    Store.Forget(key)
    runFor(300)
    -- red under: the look for the missing one, which finds the forgotten one unread
    assertEqual(Store.Person(key), nil)
    fire("OnInspectSoon", "READY_CHECK")
    fire("OnInspectReady", "INSPECT_READY", near.guid)   -- another addon's
    runFor(30)
    assertEqual(Store.Person(key), nil, "nor by a ready check or another addon")
    Store.Record{ name = near.name, realm = near.realm, guid = near.guid, zone = "Durotar", source = "target", t = T0 }
    M.__units.nameplate1 = near
    fire("OnInspectNameplate", "NAME_PLATE_UNIT_ADDED", "nameplate1")
    fire("OnInspectSoon", "READY_CHECK")
    runFor(30)
    assertTrue(not isRead(near), "seen again, but still not read")
    assertEqual(Inspect.Request("party1", true), "queued")
    runFor(10)
    assertTrue(isRead(near), "by hand")
    -- the next group knows nothing of it
    Store.Forget(key)
    alone()
    roster()
    runFor(5)
    assertEqual(Store.Person(key), nil)
    party(near)
    Store.Record{ name = near.name, realm = near.realm, guid = near.guid, zone = "Durotar", source = "group", t = T0 }
    roster()
    runFor(10)
    assertTrue(isRead(near))
    -- alone: not while they stay the target, but once they were met again
    alone()
    roster()
    M.__units.target, M.__units.nameplate1 = near, nil
    Store.Forget(key)
    fire("OnInspectAfterCombat", "PLAYER_REGEN_ENABLED")
    runFor(10)
    assertEqual(Store.Person(key), nil)
    Store.Record{ name = near.name, realm = near.realm, guid = near.guid, zone = "Durotar", source = "target", t = T0 }
    fire("OnInspectTarget", "PLAYER_TARGET_CHANGED")
    runFor(10)
    assertTrue(isRead(near))
end))

test("when_off_queue: turning the automatic inspects off drops the members still waiting, not the one asked for by hand", fresh(function()
    raidInCity(39)
    for _, key in ipairs({ "inspect", "world" }) do
        Inspect.Reset()
        Store.Attach({})
        w.sent = {}
        roster()
        runFor(6)
        M.__units.focus = member(300)
        Inspect.Request("focus", true)
        NS.InspectStats.Reset()
        NS.db.profile.capture.statistics = true
        NS.InspectStats.After(guidOf(1), "raid1")
        local sent = #w.sent
        NS.SetByPath("capture." .. key, false)
        local waiting = NS.InspectStats.Counters().queued
        NS.db.profile.capture.statistics = false
        runFor(300)
        NS.SetByPath("capture." .. key, true)
        assertEqual(waiting, 0, "nobody waits for statistics")
        -- red under: a queue sent to its end with the setting shown as off
        assertEqual(#w.sent, sent + 1, key)
        assertEqual(sentTo(guidOf(300)), 1)
    end
end))

test("when_target: a target too far away is looked for again, for a while and never for ever", fresh(function()
    local u = member(1, { inRange = false })
    M.__units.target = u
    fire("OnInspectTarget", "PLAYER_TARGET_CHANGED")
    runFor(25)
    assertEqual(#w.sent, 0)
    u.inRange = true
    runFor(When.LOOK_MAX)
    assertTrue(isRead(u), "read once they came near")
    assertEqual(#w.timers, 0)
    M.__units.target = member(2, { inRange = false })
    fire("OnInspectTarget", "PLAYER_TARGET_CHANGED")
    runFor(3600)
    assertEqual(#w.timers, 0, "given up")
    M.__units.target = { name = "Hogger", guid = "Creature-0-1", player = false }
    fire("OnInspectTarget", "PLAYER_TARGET_CHANGED")
    assertEqual(#w.timers, 0, "a creature is not looked for")
end))

test("when_swaps: changing targets does not put off the look for a missing member", fresh(function()
    local far = member(1, { inRange = false })
    party(far)
    roster()
    runFor(3)
    far.inRange = true
    for i = 1, 5 do
        M.__units.target = member(10 + i)
        fire("OnInspectTarget", "PLAYER_TARGET_CHANGED")
        runFor(4)
    end
    -- red under: a timer set back at every change of target
    assertTrue(isRead(far))
end))

-- ── the triggers ────────────────────────────────────────────────────────────────────────────────

test("when_combat: the end of a fight asks for the target and for whoever of the group is missing", fresh(function()
    inCombat(true)
    local t, m = member(1), member(2)
    M.__units.target = t
    fire("OnInspectTarget", "PLAYER_TARGET_CHANGED")
    party(m)
    roster()
    runFor(20)
    assertEqual(#w.sent, 0, "nothing in combat")
    inCombat(false)
    fire("OnInspectAfterCombat", "PLAYER_REGEN_ENABLED")
    runFor(15)
    assertTrue(isRead(t))
    assertTrue(isRead(m))
    -- red under: a look that walks the group in combat
    Inspect.Reset()
    party(member(3, { inRange = false }))
    roster()
    runFor(2)
    local looks = When.State().looks
    inCombat(true)
    runFor(120)
    assertEqual(When.State().looks, looks, "no look in combat")
    assertTrue(not When.State().waiting, "and none waiting")
    inCombat(false)
end))

test("when_ready: a ready check asks for the group, and never for a member inspected within the delay", fresh(function()
    local a, b = member(1), member(2)
    party(a)
    roster()
    runFor(10)
    party(a, b)   -- no roster event for this one
    fire("OnInspectSoon", "READY_CHECK")
    runFor(15)
    assertTrue(isRead(b))
    assertEqual(sentTo(guidOf(1)), 1, "the hourly delay holds")
end))

test("when_boss: a won boss or a finished run asks for the missing ones, once out of combat; a lost one does not", fresh(function()
    local far = member(1, { inRange = false })
    local function after(method, event, ...)
        Inspect.Reset()
        far.inRange = true
        fire(method, event, ...)
        runFor(8)
        local got = isRead(far)
        Store.Attach({})
        return got
    end
    party(far)
    assertTrue(after("OnInspectEncounter", "ENCOUNTER_END", 1, "", 1, 5, 1))
    assertTrue(not after("OnInspectEncounter", "ENCOUNTER_END", 1, "", 1, 5, 0), "lost")
    assertTrue(not after("OnInspectEncounter", "ENCOUNTER_END", 1, "", 1, 5, T.secret(1)), "a secret says nothing")
    for _, event in ipairs({ "BOSS_KILL", "LFG_COMPLETION_REWARD", "CHALLENGE_MODE_COMPLETED", "PVP_MATCH_COMPLETE" }) do
        assertTrue(after("OnInspectSoon", event), event)
    end
    inCombat(true)
    assertTrue(not after("OnInspectSoon", "BOSS_KILL"), "still in combat")
    inCombat(false)
    fire("OnInspectAfterCombat", "PLAYER_REGEN_ENABLED")
    runFor(8)
    assertTrue(isRead(far))
end))

test("when_level: a player whose level changed since their last inspect is not fresh any more", fresh(function()
    local u = member(1)
    M.__units.target = u
    fire("OnInspectTarget", "PLAYER_TARGET_CHANGED")
    runFor(10)
    assertEqual(personOf(u).inspect.level, 60, "the level is kept with the inspect")
    assertEqual(Inspect.Request("target", false), "fresh")
    u.level = nil
    assertEqual(Inspect.Request("target", false), "fresh", "a level the client hides says nothing")
    u.level = 61
    -- red under: a delay that ignores a new talent point
    assertEqual(Inspect.Request("target", false), "queued")
    runFor(10)
    assertEqual(personOf(u).inspect.level, 61)
    assertEqual(Inspect.Request("target", false), "fresh")
    M.__units.nameplate1, M.__units.target = u, nil
    u.level = 62
    fire("OnInspectNameplate", "NAME_PLATE_UNIT_ADDED", "nameplate1")
    assertEqual(Inspect.QueueState().nearby, 1, "the nearby pass too")
    personOf(u).inspect.level, u.level = nil, 63
    M.__units.target = u
    assertEqual(Inspect.Request("target", false), "fresh", "an inspect from before levels were kept goes by its time")
end))

test("when_trade: a trade and a duel request inspect that player", fresh(function()
    local a, b, c = member(1), member(2), member(3)
    c.realm = nil
    M.__units.npc = a
    fire("OnInspectTrade", "TRADE_SHOW")
    runFor(8)
    assertTrue(isRead(a))
    M.__units.npc = nil
    M.__units.nameplate7, M.__units.nameplate9 = b, c
    local name, realm = NS.Compat.UnitCharacterName("nameplate7")
    fire("OnInspectDuel", "DUEL_REQUESTED", realm and name .. "-ArgentDawn" or name)
    runFor(8)
    assertTrue(isRead(b), "found by name")
    fire("OnInspectDuel", "DUEL_REQUESTED", c.name)
    runFor(8)
    assertTrue(isRead(c))
    for _, odd in ipairs({ "Nobody", "", T.secret("Mem") }) do fire("OnInspectDuel", "DUEL_REQUESTED", odd) end
    fire("OnInspectDuel", "DUEL_REQUESTED", nil)
    fire("OnInspectTrade", "TRADE_SHOW")
    runFor(8)
    assertEqual(#w.sent, 3)
end))

test("when_wired: every trigger is registered, and a stood-down addon asks for nobody and keeps no timer", function()
    local iNS, m = T.enableAddon()
    local registered = {}
    for _, r in ipairs(m.__registrations()) do
        if r.kind ~= "message" then registered[r.event] = true end
    end
    for _, event in ipairs({ "READY_CHECK", "TRADE_SHOW", "ENCOUNTER_END", "BOSS_KILL",
        "LFG_COMPLETION_REWARD", "CHALLENGE_MODE_COMPLETED", "PVP_MATCH_COMPLETE" }) do
        assertTrue(registered[event], event)
    end
    local rows = {}   -- events other modules hear too, so their own rows are looked for
    for _, row in ipairs(iNS.FEATURE_EVENTS) do rows[row[1] .. ">" .. row[2]] = true end
    assertTrue(rows["PLAYER_REGEN_ENABLED>OnInspectAfterCombat"], "the end of a fight")
    assertTrue(rows["DUEL_REQUESTED>OnInspectDuel"])
    -- red under: a duel to the death kept as a contact and never inspected
    assertTrue(rows["DUEL_TO_THE_DEATH_REQUESTED>OnInspectDuel"])
    m.__units.party1 = member(1, { inRange = false })
    m.__context.inGroup, m.__context.inRaid, m.__context.groupSize = true, false, 2
    m.__fireEvent("READY_CHECK")
    m.__fireTimers()
    assertTrue(iNS.InspectWhen.State().waiting, "a look is due")
    iNS.SetByPath("enabled", false)
    assertTrue(not iNS.InspectWhen.State().waiting)
    iNS.addon.OnInspectSoon(iNS.addon, "READY_CHECK")
    iNS.addon.OnInspectTrade(iNS.addon, "TRADE_SHOW")
    iNS.addon.OnInspectDuel(iNS.addon, "DUEL_REQUESTED", "Mem")
    assertTrue(not iNS.InspectWhen.State().waiting)
    assertEqual(#m.__notified, 0)
end)

-- ── a raid of forty in a city ───────────────────────────────────────────────────────────────────

test("when_raid_city: forty in a city are read one at a time, two seconds apart, the crowd not at all", fresh(function()
    local units = raidInCity(9)
    for _ = 1, 40 do roster() end
    assertEqual(#w.timers, 1, "a burst of forty is one pass")
    for i = 1, 40 do
        fire("OnCaptureNameplate", "NAME_PLATE_UNIT_ADDED", "nameplate" .. i)
        fire("OnInspectNameplate", "NAME_PLATE_UNIT_ADDED", "nameplate" .. i)
    end
    runFor(180)
    assertEqual(#w.sent, 30, "everyone in range, once")
    for i = 2, #w.sent do assertTrue(w.sent[i].at - w.sent[i - 1].at >= Inspect.SPACING, "spaced") end
    for i = 1, 40 do assertEqual(sentTo(guidOf(100 + i)), 0, "a nameplate in the crowd") end
    local before = w.ran
    runFor(600)
    -- red under: a pass over forty people every second or two
    assertTrue(w.ran - before <= 600 / When.LOOK_MAX + 2, "looks in ten minutes: " .. w.ran - before)
    for _, u in ipairs(units) do u.inRange = true end
    runFor(120)
    for i, u in ipairs(units) do assertTrue(isRead(u), "member " .. i) end
    assertEqual(#w.sent, 39)
    runFor(When.LOOK_MAX)
    assertEqual(#w.timers, 0)
end))

test("when_look_cost: a look at forty members who are still missing is far under a frame's work", fresh(function()
    raidInCity(39)
    roster()
    runFor(2)
    local count = 0
    debug.sethook(function() count = count + 1 end, "", 1)
    runFor(When.LOOK_EVERY)
    debug.sethook()
    assertTrue(count > 0 and count < 120000, "instructions: " .. count)
end))

test("when_raid_statistics: a raid read before gets its statistics one by one, everyone once, a silent one too", fresh(function()
    local units, answers = raidInCity(39), {}
    for i, u in ipairs(units) do
        u.statistics = { [588] = "7" }
        answers[u.guid] = i % 2 == 0 or nil
        Store.SetInspect(u, { t = Inspect.stamp(), ilvl = 60 })
    end
    withStatistics(answers, function(count)
        for _ = 1, 5 do
            fire("OnInspectSoon", "READY_CHECK")
            runFor(NS.InspectStats.KEEP / 5)
        end
        for i, u in ipairs(units) do
            -- red under: a queue of ten, nobody looking for the rest; and a silent one asked at each ready check
            assertEqual(count(u.guid), 1, "member " .. i)
            assertEqual(Store.Statistics(Store.Key(u.name, u.realm)) ~= nil, answers[u.guid] == true, "member " .. i)
        end
        assertEqual(#w.sent, 0, "nobody's gear is read again")
    end)
end))

test("when_statistics_by_hand: the one asked for by hand is next, whatever a raid's pass puts behind", fresh(function()
    local units = raidInCity(39)
    for _, u in ipairs(units) do Store.SetInspect(u, { t = Inspect.stamp(), ilvl = 60 }) end
    withStatistics({}, function(count)
        fire("OnInspectSoon", "READY_CHECK")
        runFor(3)
        M.__units.focus = member(300)
        Inspect.Request("focus", true)
        runFor(1)
        fire("OnInspectSoon", "READY_CHECK")
        runFor(3 * NS.InspectStats.READY_TIMEOUT)
        -- red under: a full queue that drops the oldest, whoever asked
        assertEqual(count(guidOf(300)), 1)
    end)
end))

test("when_by_hand: a request by hand is sent next, however many of a raid wait, and a full queue takes it", fresh(function()
    NS.db.profile.capture.cities = "skipPlates"   -- strangers fill the queue below
    raidInCity(0)
    roster()
    runFor(3)
    assertTrue(Inspect.QueueState().queued >= 30, "the raid waits")
    M.__units.target = member(77)
    assertEqual(Inspect.Request("target", true), "queued")
    local sent = #w.sent
    runFor(6)
    -- red under: one queue for both, first come first served
    assertEqual(w.sent[sent + 1].guid, guidOf(77))
    for i = 1, 60 do
        M.__units.focus = member(200 + i)
        Inspect.Request("focus", false)
    end
    assertTrue(Inspect.QueueState().queued <= Inspect.QUEUE_CAP)
    M.__units.target = member(78)
    Inspect.Request("target", true)
    sent = #w.sent
    runFor(6)
    assertEqual(w.sent[sent + 1].guid, guidOf(78))
end))

test("when_lookups_city: with lookups only, the group is still read in a capital and a targeted stranger is not", fresh(function()
    local cap = NS.db.profile.capture
    local saved = cap.cities
    cap.cities = "lookups"
    local a, b = member(1), member(2)
    M.__context.zone = "Stormwind City"
    party(a)
    M.__units.target = b
    NS.Groups.Reset()
    roster()
    runFor(3)
    Store.Record{ name = a.name, realm = a.realm, guid = a.guid, zone = "Durotar", source = "who", t = T0 }   -- as the group's own pass
    runFor(30)
    cap.cities = saved
    assertTrue(isRead(a))
    assertEqual(sentTo(guidOf(2)), 0)
    assertEqual(#w.timers, 0, "and nobody is looked for")
end))
