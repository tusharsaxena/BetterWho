-- tests/test_inspect_nearby.lua — modules/Inspect.lua past the gear: whose talent trees and PvP figures a
-- read may take, the flight held for INSPECT_HONOR_UPDATE, the nearby pass behind the queue, and the
-- cap on the inspects it alone made (modules/Store.lua's prune).
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local Store, Inspect, Capture = NS.Store, NS.Inspect, NS.Capture
local T0 = 1800000000
local HELM = "|cffa335ee|Hitem:19019::::::::60:::::|h[Crown]|h|r"
local A, B = "Player-1-0A", "Player-1-0B"

local function unitRow(over)
    local u = { name = "Dae'gun", realm = "Argent Dawn", guid = A, level = 70, class = "Warrior",
        classToken = "WARRIOR", race = "Orc", sex = 2, items = { [1] = HELM }, ilvl = 612, spec = 71 }
    for k, v in pairs(over or {}) do u[k] = v end
    return u
end

local function zul(over)
    local u = unitRow{ name = "Zul", guid = B }
    for k, v in pairs(over or {}) do u[k] = v end
    return u
end

local function person(name) return Store.Person(Store.Key(name or "Dae'gun", "Argent Dawn")) end

local CAP = { "inspect", "inspectNearby", "world", "cities", "zones" }

-- Each case: a fresh store and queue, both clocks held, out of combat, no leftover timer; the capture
-- settings, the units, the zone and the client's inspect data put back after.
local function fresh(fn)
    return function()
        local before = Store.Attach({})
        Inspect.Reset()
        NS.addon:CancelAllTimers()
        local clock = 100
        -- no statistics owed: whether they are hangs on what an earlier suite asked this player for, so these
        -- cases would pass or fail with the order of the suites
        local missing = NS.InspectStats.Missing
        NS.InspectStats.Missing = function() return false end
        local real = { now = Inspect.now, stamp = Inspect.stamp, cnow = Capture.now, combat = M.InCombatLockdown }
        Inspect.now = function() return clock end
        Inspect.stamp = function() return T0 + clock end
        Capture.now = Inspect.stamp
        local cap, saved, ctx = NS.db.profile.capture, {}, M.__context
        for _, k in ipairs(CAP) do saved[k] = cap[k] end
        local zone = ctx.zone
        ctx.zone = "Elwynn Forest"
        M.__notified, M.__inspectCleared, M.__inspect = {}, 0, { trees = { { name = "Arms", points = 31 },
            { name = "Fury", points = 20 } }, honor = 5, kills = 77 }
        local ok, err = pcall(fn, function(s) clock = clock + s end)
        for k in pairs(M.__units) do M.__units[k] = nil end
        for _, k in ipairs(CAP) do cap[k] = saved[k] end
        NS.PageRows.ApplyCache()
        M.__inspect, ctx.zone = {}, zone
        Inspect.now, Inspect.stamp, Capture.now, M.InCombatLockdown = real.now, real.stamp, real.cnow, real.combat
        NS.InspectStats.Missing = missing
        Inspect.Reset()
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local addon = NS.addon
local function honor() addon.OnInspectHonor(addon, "INSPECT_HONOR_UPDATE") end
local function ready(guid) addon.OnInspectReady(addon, "INSPECT_READY", guid) end

-- A nameplate appears: the capture's row, then the inspect's, as the dispatcher runs them.
local function plate(unit)
    addon.OnCaptureNameplate(addon, "NAME_PLATE_UNIT_ADDED", unit)
    addon.OnInspectNameplate(addon, "NAME_PLATE_UNIT_ADDED", unit)
end

local function send(unit)
    Inspect.Request(unit, true)
    Inspect.Pump()
end

-- ── whose figures ───────────────────────────────────────────────────────────────────────────────

test("inspect_figures: our own flight stores the trees and, once the honor update has come, the PvP figures", fresh(function()
    M.__units.target = unitRow()
    send("target")
    ready(A)
    M.__fireTimers()
    local i = person().inspect
    assertEqual(i.trees[1].points, 31)
    assertEqual(i.trees[2].points, 20)
    -- red under: figures read before the client has them
    assertEqual(i.pvp, nil)
    assertEqual(Inspect.QueueState().inFlight, A, "the flight is held for them")
    assertEqual(M.__inspectCleared, 0)
    honor()
    i = person().inspect
    assertEqual(i.pvp.honor, 5)
    assertEqual(i.pvp.kills, 77)
    assertEqual(i.nearby, nil)
    assertEqual(Inspect.QueueState().inFlight, nil, "and ends at once")
    assertEqual(M.__inspectCleared, 1)
end))

test("inspect_figures: an honor update before INSPECT_READY counts, and one that never comes ends the hold", fresh(function(tick)
    M.__units.target = unitRow()
    send("target")
    honor()
    ready(A)
    M.__fireTimers()
    assertEqual(person().inspect.pvp.honor, 5)
    assertEqual(Inspect.QueueState().inFlight, nil, "nothing to wait for")
    tick(Inspect.SPACING)
    M.__units.target = zul()
    send("target")
    ready(B)
    M.__fireTimers()
    assertEqual(Inspect.QueueState().inFlight, B)
    M.__fireTimers()   -- the hold runs out
    assertTrue(Inspect.HONOR_WAIT <= 1.5)
    assertEqual(Inspect.QueueState().inFlight, nil)
    assertEqual(person("Zul").inspect.pvp, nil)
end))

test("inspect_figures: another inspect over ours, or a late update of an earlier one, never lands on the wrong player", fresh(function(tick)
    M.__units.target = unitRow()
    send("target")
    ready(A)
    Inspect.OnNotifyInspect()   -- somebody else asks before the read
    honor()
    M.__fireTimers()
    -- red under: a read that trusts the flight alone
    assertEqual(person().inspect.pvp, nil, "the figures may be the other player's")
    assertEqual(person().inspect.trees, nil)
    Inspect.Reset()
    -- the update came, then somebody else asked before the read
    M.__units.target = zul()
    send("target")
    honor()
    ready(B)
    Inspect.OnNotifyInspect()
    M.__fireTimers()
    -- red under: an update once seen that outlives the inspect it was for
    assertEqual(person("Zul").inspect.pvp, nil)
    Inspect.Reset()
    -- a reply that never came, then the next player: the first update is the old one's
    M.__units.target, M.__units.focus = unitRow(), zul()
    send("target")
    tick(Inspect.READY_TIMEOUT)
    M.__fireTimers()
    send("focus")
    assertEqual(Inspect.QueueState().inFlight, B)
    honor()
    ready(B)
    M.__fireTimers()
    -- red under: any update since the send taken for ours
    assertEqual(person("Zul").inspect.pvp, nil)
    assertEqual(Inspect.QueueState().inFlight, B, "still waiting for its own")
    honor()
    assertEqual(person("Zul").inspect.pvp.kills, 77)
end))

-- The PvP figures as the client answers them once `kills`' update is in.
local function lateHonor(kills)
    M.__inspect.kills = kills
    honor()
end

test("inspect_figures: two updates still owed are two not taken, one of them settled in an earlier flight", fresh(function(tick)
    local C = "Player-1-0C"
    M.__units.target, M.__units.focus = unitRow(), zul()
    M.__units.party1 = unitRow{ name = "Mox", guid = C }
    send("target")
    tick(Inspect.READY_TIMEOUT)
    M.__fireTimers()                 -- A never answered
    send("focus")
    lateHonor(111)                   -- A's, late
    ready(B)
    M.__fireTimers()
    tick(Inspect.SPACING)
    M.__fireTimers()                 -- B's hold runs out without its own
    assertEqual(Inspect.QueueState().inFlight, nil)
    assertEqual(person("Zul").inspect.pvp, nil)
    send("party1")
    assertEqual(Inspect.QueueState().inFlight, C)
    lateHonor(222)                   -- B's, late
    ready(C)
    M.__fireTimers()
    -- red under: an update that settles every one owed
    assertEqual(person("Mox").inspect.pvp, nil, "Zul's figures")
    lateHonor(333)
    assertEqual(person("Mox").inspect.pvp.kills, 333, "its own")
end))

test("inspect_figures: two inspects of another addon owe two updates, and an old one owes none", fresh(function(tick)
    M.__units.target = unitRow()
    Inspect.OnNotifyInspect()
    tick(1)
    Inspect.OnNotifyInspect()
    tick(Inspect.SPACING)
    send("target")
    assertEqual(Inspect.QueueState().inFlight, A)
    lateHonor(111)
    lateHonor(222)
    ready(A)
    M.__fireTimers()
    -- red under: one doubt for any number of updates owed
    assertEqual(person().inspect.pvp, nil)
    lateHonor(333)
    assertEqual(person().inspect.pvp.kills, 333)
    M.__fireTimers()
    M.__units.target = zul()
    Inspect.OnNotifyInspect()
    tick(Inspect.HONOR_OWED)
    send("target")
    lateHonor(444)
    ready(B)
    M.__fireTimers()
    assertEqual(person("Zul").inspect.pvp.kills, 444, "nothing is waited for past HONOR_OWED")
end))

test("inspect_figures: someone else's inspect gives its player's trees, never PvP figures", fresh(function()
    M.__units.target = unitRow()
    honor()
    ready(A)
    M.__fireTimers()
    assertEqual(person().inspect.trees[1].points, 31, "the client's inspect is theirs")
    assertEqual(person().inspect.pvp, nil)
    M.__units.focus = zul()
    ready(B)
    ready(A)
    M.__fireTimers()
    assertEqual(person("Zul").inspect.trees, nil, "A's reply came after B's")
end))

test("inspect_figures: a read without them keeps the last, and a changed specialization drops the trees", fresh(function(tick)
    local who = { name = "Dae'gun", realm = "Argent Dawn", guid = A }
    local trees = { { name = "Arms", icon = 1, points = 31 } }
    Store.SetInspect(who, { t = T0, items = { [1] = HELM }, spec = 71, trees = trees, pvp = { honor = 5 } })
    Store.SetInspect(who, { t = T0 + 1, items = { [1] = HELM }, spec = 71 })
    local i = person().inspect
    assertEqual(i.trees[1].points, 31)
    assertEqual(i.pvp.honor, 5)
    assertEqual(i.treesT, T0, "each with the time it was read")
    assertEqual(i.pvp.t, T0)
    tick(1)
    Store.SetInspect(who, { t = T0 + 2, items = { [1] = HELM }, spec = 72 })
    i = person().inspect
    assertEqual(i.trees, nil)
    assertEqual(i.treesT, nil)
    assertEqual(i.pvp.honor, 5, "the figures are the character's")
    Store.SetInspect(who, { t = T0 + 3, items = { [1] = HELM }, spec = 72, trees = { { points = T.secret(1) } } })
    assertEqual(person().inspect.trees, nil, "a secret is dropped")
end))

test("inspect_rating: an inspect brings the Mythic+ rating, from a unit no sighting asked", fresh(function()
    M.__units.nameplate3 = unitRow{ mplus = 1999 }
    ready(A)
    M.__fireTimers()
    local m = person().mplus
    assertEqual(m and m.score, (not T.forever) and 1999 or nil)
end))

-- ── nearby players ──────────────────────────────────────────────────────────────────────────────

test("nearby: a nameplate is inspected when nothing waits, marked, and once inside the delay", fresh(function(tick)
    M.__units.nameplate1 = unitRow()
    plate("nameplate1")
    assertEqual(Inspect.QueueState().nearby, 1)
    assertEqual(#M.__notified, 0, "never inside the event")
    M.__fireTimers()
    assertEqual(M.__notified[1], "nameplate1")
    honor()
    ready(A)
    M.__fireTimers()
    assertEqual(person().inspect.nearby, true)
    assertEqual(person().inspect.items[1], HELM)
    assertEqual(Store.NearbyCount(), 1)
    plate("nameplate1")
    assertEqual(Inspect.QueueState().nearby, 0, "fresh: not noted again")
    tick(Inspect.TTL)
    plate("nameplate1")
    assertEqual(Inspect.QueueState().nearby, 1)
end))

test("nearby: ten seconds after any inspect, and behind everything queued", fresh(function(tick)
    M.__units.target = unitRow()
    send("target")
    honor()
    ready(A)
    M.__fireTimers()
    M.__units.nameplate1 = zul()
    M.__units.mouseover = M.__units.nameplate1
    addon.OnCaptureMouseover(addon)
    addon.OnInspectMouseover(addon, "UPDATE_MOUSEOVER_UNIT")
    M.__units.mouseover = nil
    tick(Inspect.NEARBY_SPACING - 1)
    M.__fireTimers()
    assertEqual(#M.__notified, 1, "not yet")
    M.__units.party1 = unitRow{ name = "Mox", guid = "Player-1-0C" }
    M.__context.inGroup, M.__context.inRaid, M.__context.groupSize = true, false, 2
    tick(1)
    Inspect.Request("party1", false)
    M.__fireTimers()
    -- red under: a nearby job sent ahead of a member's
    assertEqual(M.__notified[2], "party1")
    honor()
    ready("Player-1-0C")
    M.__fireTimers()
    M.__context.inGroup, M.__context.groupSize = false, 0
    M.__fireTimers()
    assertEqual(#M.__notified, 2)
    tick(Inspect.NEARBY_SPACING)
    M.__fireTimers()
    assertEqual(M.__notified[3], "nameplate1", "the mouse has moved on: found by the nameplate")
end))

test("nearby: gone players are dropped, far ones wait, and the note stays small", fresh(function(tick)
    M.__units.nameplate1, M.__units.nameplate2 = unitRow(), zul{ inRange = false }
    plate("nameplate1")
    plate("nameplate2")
    M.__units.nameplate1 = nil
    M.__fireTimers()
    assertEqual(#M.__notified, 0)
    assertEqual(Inspect.QueueState().nearby, 1, "the far one stays noted")
    M.__units.nameplate2.inRange = true
    tick(Inspect.NEARBY_SPACING)
    M.__fireTimers()
    assertEqual(M.__notified[1], "nameplate2")
    for i = 1, 30 do
        M.__units["nameplate" .. i] = unitRow{ name = "Zed" .. string.char(96 + i % 26 + 1), guid = "Player-2-" .. i }
        plate("nameplate" .. i)
    end
    assertEqual(Inspect.QueueState().nearby, Inspect.NEARBY_QUEUE)
end))

test("nearby: never with a switch off, in combat, in an unrecorded zone, or for a creature", fresh(function()
    local cap = NS.db.profile.capture
    M.__units.nameplate1 = unitRow()
    plate("nameplate1")
    Inspect.Reset()
    NS.addon:CancelAllTimers()
    for _, key in ipairs({ "inspectNearby", "inspect", "world" }) do
        NS.SetByPath("capture." .. key, false)
        addon.OnInspectNameplate(addon, "NAME_PLATE_UNIT_ADDED", "nameplate1")
        assertEqual(Inspect.QueueState().nearby, 0, key .. " off")
        NS.SetByPath("capture." .. key, true)
    end
    M.InCombatLockdown = function() return true end
    plate("nameplate1")
    assertEqual(Inspect.QueueState().nearby, 0, "in combat")
    M.InCombatLockdown = function() return false end
    M.__units.nameplate2 = { name = "Hogger", guid = "Creature-0-1", player = false }
    plate("nameplate2")
    assertEqual(Inspect.QueueState().nearby, 0, "a creature")
    plate("nameplate1")
    cap.zones = { "Elwynn Forest" }
    M.__fireTimers()
    -- red under: an inspect where nothing is recorded
    assertEqual(#M.__notified, 0)
    assertEqual(Inspect.QueueState().nearby, 0)
end))

test("nearby: a fight parks it, and its end takes it up again", fresh(function()
    M.__units.nameplate1 = unitRow()
    plate("nameplate1")
    M.InCombatLockdown = function() return true end
    M.__fireTimers()
    assertEqual(#M.__notified, 0)
    M.InCombatLockdown = function() return false end
    addon.OnInspectRegen(addon, "PLAYER_REGEN_ENABLED")
    M.__fireTimers()
    M.__fireTimers()
    assertEqual(#M.__notified, 1)
end))

test("nearby: any other inspect clears the mark for good, also one that takes the flight over", fresh(function(tick)
    M.__units.nameplate1 = unitRow()
    plate("nameplate1")
    M.__fireTimers()
    ready(A)
    M.__fireTimers()
    assertEqual(person().inspect.nearby, true, "stored while the flight waits for the figures")
    M.__units.target = M.__units.nameplate1
    -- red under: a target request answered "fresh" by the nearby flight's own first read
    assertEqual(Inspect.Request("target", false), "queued")
    honor()
    assertEqual(person().inspect.nearby, nil)
    assertEqual(#M.__notified, 1, "one inspect did for both")
    -- a later nearby read refreshes the fuller inspect and does not mark it
    M.__units.target = nil
    tick(Inspect.TTL)
    plate("nameplate1")
    M.__fireTimers()
    honor()
    ready(A)
    M.__fireTimers()
    assertEqual(person().inspect.t, T0 + 100 + Inspect.TTL)
    assertEqual(person().inspect.nearby, nil)
end))

test("nearby: Blizzard's inspect window is never taken over, and a stood-down addon notes nobody", fresh(function(tick)
    M.__units.nameplate1 = unitRow()
    M.InspectFrame = { IsShown = function() return true end }
    plate("nameplate1")
    M.__fireTimers()
    M.InspectFrame = nil
    assertEqual(#M.__notified, 0)
    tick(Inspect.NEARBY_SPACING)
    M.__fireTimers()
    assertEqual(#M.__notified, 1)
    local iNS, m = T.enableAddon()
    iNS.SetByPath("enabled", false)
    m.__units.nameplate1 = unitRow()
    iNS.Inspect.Nearby("nameplate1")
    assertEqual(iNS.Inspect.QueueState().nearby, 0)
end))

-- ── the cap ─────────────────────────────────────────────────────────────────────────────────────

-- `n` people whose inspect is `i` seconds after T0, marked nearby.
local function crowd(n)
    local people = {}
    for i = 1, n do
        local key = "Crowd" .. i .. "-argentdawn"
        people[key] = { key = key, name = "Crowd" .. i, levels = {}, guilds = {}, lastSeen = T0,
            inspect = { t = T0 + i, ilvl = 600, items = {}, nearby = true } }
    end
    return people, function(i) return people["Crowd" .. i .. "-argentdawn"] end
end

test("nearby_cap: the prune keeps the newest inspects only the nearby pass made, and every person", fresh(function()
    local over = 10
    local people, at = crowd(Store.NEARBY_CAP + over)
    at(1).note = "kept"
    at(2).tags = { { text = "healer" } }
    at(3).groups = { { start = T0, stop = T0 + 1 } }
    at(4).inspect.nearby = nil
    at(5).rating = 1
    at(6).tags = { { text = "Tank", tone = "info", auto = "TANK" } }   -- added by itself: protects nobody
    Store.Attach({ people = people })
    for _ = 1, 1000 do
        if Store.Prune(T0 + 86400, 1000) then break end
    end
    local left, all = 0, 0
    for i = 1, Store.NEARBY_CAP + over do
        assertTrue(at(i) ~= nil, "the person stays")
        all = all + 1
        if at(i).inspect and i > 5 then left = left + 1 end
    end
    assertEqual(all, Store.NEARBY_CAP + over)
    for i = 1, 5 do assertTrue(at(i).inspect ~= nil, "protected " .. i) end
    assertEqual(left, Store.NEARBY_CAP)
    -- red under: a cap that drops the newest
    assertEqual(at(6).inspect, nil, "the oldest go")
    assertEqual(at(10).inspect, nil)
    assertTrue(at(11).inspect ~= nil)
end))

test("nearby_handler_o1: a nameplate costs the same in a city of ten as in a store of twenty thousand", fresh(function()
    local function cost(n)
        local people = crowd(n)
        Store.Attach({ people = people })
        Inspect.Reset()
        NS.addon:CancelAllTimers()
        M.__units.nameplate1 = unitRow()
        addon.OnCaptureNameplate(addon, "NAME_PLATE_UNIT_ADDED", "nameplate1")
        addon.OnInspectNameplate(addon, "NAME_PLATE_UNIT_ADDED", "nameplate1")
        local count = 0
        debug.sethook(function() count = count + 1 end, "", 1)
        addon.OnInspectNameplate(addon, "NAME_PLATE_UNIT_ADDED", "nameplate1")
        debug.sethook()
        return count
    end
    local small = cost(10)
    assertTrue(small > 0)
    -- red under: a handler that walks the store
    assertEqual(cost(20000), small)
end))
