-- tests/test_inspect.lua — modules/Inspect.lua: the inspect cache, its throttled queue, the combat
-- rule, what lands on the person and the events that feed it (spec §3, §5, BW-INSPECT).
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, Inspect = NS.Store, NS.Inspect
local T0 = 1800000000
local HELM = "|cffa335ee|Hitem:19019::::::::60:::::|h[Crown]|h|r"
local BLADE = "|cffa335ee|Hitem:19020::::::::60:::::|h[Blade]|h|r"

local function unitRow(over)
    local u = { name = "Dae'gun", realm = "Argent Dawn", guid = "Player-1-0A", level = 70, class = "Warrior",
        classToken = "WARRIOR", race = "Orc", sex = 2, guild = "Night Watch",
        items = { [1] = HELM, [16] = BLADE }, ilvl = 612.4, spec = 71, talents = "CkEAAAAA" }
    for k, v in pairs(over or {}) do u[k] = v end
    return u
end

local DAE = function() return Store.Key("Dae'gun", "Argent Dawn") end
local ZUL = function() return Store.Key("Zul", "Argent Dawn") end

-- Each case: a fresh store and queue, both clocks held, out of combat, the inspect settings, the
-- units and the mock's inspect records put back after.
local function fresh(fn)
    return function()
        local before = Store.Attach({})
        Inspect.Reset()
        local realNow, realStamp, clock = Inspect.now, Inspect.stamp, 100
        Inspect.now = function() return clock end
        Inspect.stamp = function() return T0 + clock end
        local cap = NS.db.profile.capture
        local saved = { inspect = cap.inspect, world = cap.world }
        local realCombat = M.InCombatLockdown
        local ctx = M.__context
        local savedCtx = { zone = ctx.zone, inGroup = ctx.inGroup, inRaid = ctx.inRaid, groupSize = ctx.groupSize }
        ctx.zone = "Elwynn Forest"
        M.__notified, M.__inspectCleared, M.__itemRequests = {}, 0, {}
        local ok, err = pcall(fn, function(s) clock = clock + s end)
        M.InCombatLockdown = realCombat
        for k in pairs(M.__units) do M.__units[k] = nil end
        for k, v in pairs(savedCtx) do ctx[k] = v end
        for k, v in pairs(saved) do cap[k] = v end
        Inspect.now, Inspect.stamp = realNow, realStamp
        Inspect.Reset()
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function ready(guid)
    NS.addon.OnInspectHonor(NS.addon, "INSPECT_HONOR_UPDATE")   -- the PvP figures are in: no flight waits
    NS.addon.OnInspectReady(NS.addon, "INSPECT_READY", guid)
    M.__fireTimers()   -- the read waits READ_DELAY for the links to settle
end

local function inCombat(on)
    M.InCombatLockdown = function() return on end
end

test("inspect_forget_drops_asked: Forget and Purge drop an inspect asked for, at any stage, and a new request stores", fresh(function(tick)
    local function seen()
        M.__units.target = unitRow()
        NS.Capture.FromUnit("target", "target")
    end
    for _, how in ipairs({ "Forget", "Purge" }) do
        for _, stage in ipairs({ "queued", "sent", "answered", "stored" }) do
            Inspect.Reset()
            tick(60)
            seen()
            M.__units.target.items[5] = nil
            M.__units.target.ids = { [5] = 777 }   -- a slot still loading keeps the read going
            Inspect.Request("target", true)
            if stage ~= "queued" then Inspect.Pump() end
            if stage == "answered" then NS.addon.OnInspectReady(NS.addon, "INSPECT_READY", "Player-1-0A") end
            if stage == "stored" then ready("Player-1-0A") end
            Store[how](DAE())
            if stage == "sent" then NS.addon.OnInspectReady(NS.addon, "INSPECT_READY", "Player-1-0A") end
            for _ = 1, 8 do
                tick(1)
                M.__fireTimers()
            end
            -- red under: a queue and a flight that outlive the person
            assertEqual(Store.Person(DAE()), nil, how .. " while " .. stage)
        end
    end
    Inspect.Reset()
    tick(60)
    seen()
    M.__units.target.ids = { [5] = 777 }
    Inspect.Request("target", true)
    Inspect.Pump()
    ready("Player-1-0A")
    Store.Forget(DAE())
    -- red under: a request that joins the forgotten read and stores nothing
    Inspect.Request("target", true)
    tick(5)
    Inspect.Pump()
    ready("Player-1-0A")
    assertTrue(Store.Person(DAE()).inspect ~= nil, "asked again by hand: stored")
end))

test("inspect_other_character: a sighting of another character of the same name takes the old one's inspect away", fresh(function()
    M.__units.target = unitRow()
    Inspect.Request("target", true)
    Inspect.Pump()
    ready("Player-1-0A")
    local p = Store.Person(DAE())
    p.stats = { t = T0, p = "gc:81", guid = "Player-1-0A" }
    NS.Capture.FromUnit("target", "target")
    assertTrue(p.inspect ~= nil and p.stats ~= nil, "the same character keeps them")
    M.__units.target = unitRow{ guid = "Player-1-0C", level = 10, class = "Mage", classToken = "MAGE" }
    NS.Capture.FromUnit("target", "target")
    assertEqual(p.guid, "Player-1-0C")
    -- red under: a level 10 shown in the old character's gear
    assertEqual(p.inspect, nil)
    assertEqual(p.stats, nil)
end))

-- ── the plan's cases ────────────────────────────────────────────────────────────────────────

test("inspect_queue_throttle", fresh(function(tick)
    M.__units.party1 = unitRow()
    M.__units.party2 = unitRow{ name = "Zul", guid = "Player-1-0B" }
    assertEqual(Inspect.Request("party1", false), "queued")
    assertEqual(Inspect.Request("party2", false), "queued")
    assertEqual(Inspect.Request("party1", false), "queued", "a second request for a queued player is the same job")
    assertEqual(Inspect.QueueState().queued, 2, "one job per player")
    Inspect.Pump()
    assertEqual(#M.__notified, 1, "one inspect in flight at a time")
    assertEqual(M.__notified[1], "party1", "first come, first sent")
    -- red under: a queue that sends the next job as soon as the reply lands
    ready("Player-1-0A")
    Inspect.Pump()
    assertEqual(#M.__notified, 1, "the next send waits for the spacing")
    tick(Inspect.SPACING - 0.5)
    Inspect.Pump()
    assertEqual(#M.__notified, 1, "still inside the spacing")
    tick(0.5)
    Inspect.Pump()
    assertEqual(#M.__notified, 2, "the spacing has run: the next job is sent")
    assertEqual(M.__notified[2], "party2")
    -- a manual request jumps the auto queue
    M.__units.party3 = unitRow{ name = "Mox", guid = "Player-1-0C" }
    M.__units.party4 = unitRow{ name = "Pell", guid = "Player-1-0D" }
    ready("Player-1-0B")
    Inspect.Request("party3", false)
    Inspect.Request("party4", true)
    tick(Inspect.SPACING)
    Inspect.Pump()
    assertEqual(M.__notified[3], "party4", "a manual request is sent before the auto ones")
end))

test("inspect_skips_in_combat", fresh(function(tick)
    M.__units.target = unitRow()
    inCombat(true)
    -- red under: an auto inspect that ignores combat
    assertEqual(Inspect.Request("target", false), "combat", "an auto inspect is not queued in combat")
    assertEqual(Inspect.QueueState().queued, 0)
    assertEqual(Inspect.Request("target", true), "queued", "a manual one waits for combat to end")
    Inspect.Pump()
    assertEqual(#M.__notified, 0, "nothing is sent in combat")
    assertTrue(Inspect.QueueState().parked, "the queue is parked")
    inCombat(false)
    NS.addon.OnInspectRegen(NS.addon, "PLAYER_REGEN_ENABLED")
    tick(0)
    M.__fireTimers()
    assertEqual(#M.__notified, 1, "combat's end sends the waiting job")
    -- an auto job queued before combat waits through it too
    M.__units.party1 = unitRow{ name = "Zul", guid = "Player-1-0B" }
    ready("Player-1-0A")
    tick(Inspect.SPACING)
    Inspect.Request("party1", false)
    inCombat(true)
    Inspect.Pump()
    assertEqual(#M.__notified, 1, "a job queued before combat is not sent during it")
end))

test("inspect_stores_on_person", fresh(function()
    M.__units.target = unitRow()
    local updates = {}
    local target = NS.NewBusTarget()
    target:RegisterMessage(NS.MSG.PERSON_UPDATED, function(_, key) updates[#updates + 1] = key end)
    Inspect.Request("target", true)
    Inspect.Pump()
    ready("Player-1-0A")
    target:UnregisterAllMessages()
    local p = Store.Person(DAE())
    assertTrue(p ~= nil and p.inspect ~= nil, "the inspect is on the person")
    local i = p.inspect
    assertEqual(i.t, T0 + 100, "stamped with the clock")
    assertEqual(i.ilvl, 612.4)
    assertEqual(i.items[1], HELM)
    assertEqual(i.items[16], BLADE)
    assertEqual(i.items[2], nil, "an empty slot stores nothing")
    assertEqual(i.spec, 71)
    -- Retail reads the loadout string; WoW Forever declares no talent read (probe P-TALENTS)
    assertEqual(i.talents, (not T.forever) and "CkEAAAAA" or nil)
    assertTrue(#updates >= 1 and updates[#updates] == DAE(), "PERSON_UPDATED names the person")
    assertEqual(M.__inspectCleared, 1, "our own inspect is released after the read")
    assertEqual(Inspect.QueueState().inFlight, nil, "the flight is over")
end))

-- ── the rest of the contract ───────────────────────────────────────────────────────────────

test("inspect: an auto request inside the TTL is fresh; a manual one inspects again", fresh(function(tick)
    M.__units.target = unitRow()
    Inspect.Request("target", false)
    Inspect.Pump()
    ready("Player-1-0A")
    tick(Inspect.TTL - 1)
    assertEqual(Inspect.Request("target", false), "fresh", "a recent inspect is not repeated automatically")
    assertEqual(Inspect.Request("target", true), "queued", "the card's Inspect always asks")
    Inspect.Pump()
    assertEqual(#M.__notified, 2)
    ready("Player-1-0A")
    tick(Inspect.TTL)
    assertEqual(Inspect.Request("target", false), "queued", "past the TTL the auto inspect runs again")
end))

test("inspect: the switches, non-players, the player and a stood-down addon", fresh(function()
    M.__units.target = unitRow()
    NS.db.profile.capture.inspect = false
    assertEqual(Inspect.Request("target", false), "off", "Inspect automatically off")
    assertEqual(Inspect.Request("target", true), "queued", "the manual inspect ignores the switch")
    Inspect.Reset()
    NS.db.profile.capture.inspect = true
    NS.db.profile.capture.world = false
    assertEqual(Inspect.Request("target", false), "off", "Record in the open world off stops the auto inspect")
    NS.db.profile.capture.world = true
    M.__units.focus = unitRow{ player = false, guid = "Creature-0-1" }
    assertEqual(Inspect.Request("focus", true), nil, "a creature is never inspected")
    assertEqual(Inspect.Request("player", true), nil, "nor the player")
    assertEqual(Inspect.Request("nameplate9", true), nil, "nor nobody")
    M.__units.mouseover = unitRow{ guid = T.secret("Player-1-0Z") }
    assertEqual(Inspect.Request("mouseover", true), nil, "a secret GUID is skipped")
end))

test("inspect: a job whose unit cannot be inspected or left is dropped", fresh(function(tick)
    M.__units.party1 = unitRow{ canInspect = false }
    M.__units.party2 = unitRow{ name = "Zul", guid = "Player-1-0B", inRange = false }
    M.__units.party3 = unitRow{ name = "Mox", guid = "Player-1-0C" }
    Inspect.Request("party1", false)
    Inspect.Request("party2", false)
    Inspect.Request("party3", false)
    M.__units.party3 = nil
    M.__units.raid7 = unitRow{ name = "Mox", guid = "Player-1-0C" }
    M.__context.inGroup, M.__context.inRaid, M.__context.groupSize = true, true, 7
    Inspect.Pump()
    assertEqual(#M.__notified, 1, "the two blocked jobs are dropped, the third is sent")
    assertEqual(M.__notified[1], "raid7", "a token that moved is found again by GUID")
    assertEqual(Inspect.QueueState().queued, 0)
    tick(Inspect.SPACING)
end))

test("inspect: no reply frees the queue after the timeout", fresh(function(tick)
    M.__units.party1 = unitRow()
    M.__units.party2 = unitRow{ name = "Zul", guid = "Player-1-0B" }
    Inspect.Request("party1", false)
    Inspect.Request("party2", false)
    Inspect.Pump()
    assertEqual(Inspect.QueueState().inFlight, "Player-1-0A")
    tick(Inspect.READY_TIMEOUT)
    M.__fireTimers()   -- the timeout
    assertEqual(Inspect.QueueState().inFlight, nil, "the timeout ends the flight")
    assertEqual(Inspect.Counters().timeouts, 1)
    tick(Inspect.SPACING)
    Inspect.Pump()
    assertEqual(M.__notified[2], "party2", "and the queue moves on")
    assertEqual(Store.Person(DAE()), nil, "a timed-out inspect stores nothing")
end))

test("inspect: someone else's inspect of a player in sight is read too", fresh(function()
    M.__units.target = unitRow{ name = "Zul", guid = "Player-1-0B" }
    ready("Player-1-0B")
    local p = Store.Person(ZUL())
    assertTrue(p and p.inspect and p.inspect.ilvl == 612.4, "an INSPECT_READY nobody here asked for still fills the cache")
    assertEqual(M.__inspectCleared, 0, "a foreign inspect is never cleared by us")
    -- a foreign NotifyInspect restarts the spacing
    M.__units.party1 = unitRow()
    Inspect.OnNotifyInspect()
    Inspect.Request("party1", false)
    Inspect.Pump()
    assertEqual(#M.__notified, 0, "the spacing counts anyone's inspect")
end))

test("inspect: a secret link or level is skipped, an empty read stores nothing", fresh(function(tick)
    M.__units.target = unitRow{ items = { [1] = T.secret(HELM), [16] = BLADE }, ilvl = T.secret(600) }
    Inspect.Request("target", true)
    Inspect.Pump()
    ready("Player-1-0A")
    local i = Store.Person(DAE()).inspect
    assertEqual(i.items[1], nil, "the secret link is dropped")
    assertEqual(i.items[16], BLADE)
    assertEqual(i.ilvl, nil, "the secret level is dropped")
    -- an empty read (the client cleared its inspect before the read) keeps the last one
    M.__units.target = unitRow{ items = {}, ilvl = 0 }
    tick(Inspect.SPACING)
    Inspect.Request("target", true)
    Inspect.Pump()
    ready("Player-1-0A")
    assertEqual(Store.Person(DAE()).inspect.items[16], BLADE, "the empty read changed nothing")
end))

test("inspect: Blizzard's inspect window holds the queue", fresh(function()
    M.__units.target = unitRow()
    local realFrame = rawget(M, "InspectFrame")
    M.InspectFrame = { IsShown = function() return true end }
    Inspect.Request("target", true)
    Inspect.Pump()
    assertEqual(#M.__notified, 0, "the player's own inspect is never taken over")
    M.InspectFrame = realFrame
    M.__fireTimers()   -- the recheck once the window has closed
    assertEqual(#M.__notified, 1, "the queue moves on once the window closes")
end))

test("inspect: target and roster events request auto inspects, combat's end resumes", fresh(function()
    M.__units.target = unitRow()
    NS.addon.OnInspectTarget(NS.addon, "PLAYER_TARGET_CHANGED")
    assertEqual(Inspect.QueueState().queued + (Inspect.QueueState().inFlight and 1 or 0), 1, "the target is requested")
    Inspect.Reset()
    M.__units.target = nil
    M.__units.party1 = unitRow{ name = "Zul", guid = "Player-1-0B" }
    M.__units.party2 = unitRow{ name = "Mox", guid = "Player-1-0C" }
    M.__context.inGroup, M.__context.inRaid, M.__context.groupSize = true, false, 3
    NS.addon.OnInspectRoster(NS.addon, "GROUP_ROSTER_UPDATE")
    NS.addon.OnInspectRoster(NS.addon, "GROUP_ROSTER_UPDATE")
    M.__fireTimers()   -- the roster pass waits for the burst to settle
    local s = Inspect.QueueState()
    assertEqual(s.queued + (s.inFlight and 1 or 0), 2, "each member is requested once")
end))

test("inspect: a person met only by an inspect is kept by it through the prune", fresh(function()
    M.__units.target = unitRow()
    Inspect.Request("target", true)
    Inspect.Pump()
    ready("Player-1-0A")
    local p = Store.Person(DAE())
    assertEqual(p.lastSeen, nil, "no sighting was recorded here")
    local now = T0 + 100 + 10 * 86400
    repeat until Store.Prune(now, 1000)
    -- red under: a lastActive that reads only sightings and groups
    assertTrue(Store.Person(DAE()) ~= nil, "ten days after the inspect the person is kept")
    now = T0 + 100 + 400 * 86400
    repeat until Store.Prune(now, 1000)
    assertEqual(Store.Person(DAE()), nil, "past Keep people for they go")
end))

test("inspect_events_wired: the events are registered, and a stood-down addon inspects nothing", function()
    local iNS, m = T.enableAddon()
    local registered = {}
    for _, r in ipairs(m.__registrations()) do
        if r.kind ~= "message" then registered[r.event] = true end
    end
    for _, event in ipairs({ "INSPECT_READY", "INSPECT_HONOR_UPDATE", "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE",
        "PLAYER_REGEN_ENABLED", "NAME_PLATE_UNIT_ADDED", "UPDATE_MOUSEOVER_UNIT" }) do
        assertTrue(registered[event], event .. " is registered")
    end
    m.__units.target = unitRow()
    iNS.SetByPath("enabled", false)
    assertEqual(iNS.Inspect.Request("target", true), nil, "a stood-down addon queues nothing")
    iNS.Inspect.Pump()
    m.__fireHooks("NotifyInspect")
    assertEqual(#m.__notified, 0)
    assertFalse(iNS.Inspect.QueueState().parked and iNS.Inspect.QueueState().queued > 0)
end)

-- ── gear that loads late (the UX redesign's F3) ─────────────────────────────────────────────────

local OTHER = "|cffa335ee|Hitem:777::::::::60:::::|h[Other]|h|r"

-- Send a manual inspect of the target and read its reply once.
local function inspectTarget()
    Inspect.Request("target", true)
    Inspect.Pump()
    ready("Player-1-0A")
end

test("inspect_slots: every gear slot is an item, empty or pending; WoW Forever's ranged slot is one", fresh(function()
    local count = T.forever and 17 or 16
    assertEqual(#Inspect.GEAR_SLOTS, count)
    local set = {}
    for _, slot in ipairs(Inspect.GEAR_SLOTS) do set[slot] = true end
    assertTrue(not set[4] and not set[19], "shirt and tabard are not gear")
    assertEqual(set[18] == true, T.forever, "the ranged slot, on WoW Forever alone")
    M.__units.target = unitRow{ ids = { [5] = 12927 } }
    inspectTarget()
    local i = Store.Person(DAE()).inspect
    assertEqual(i.slots[1], "item")
    -- red under: a read that takes a missing link for an empty slot
    assertEqual(i.slots[5], "pending", "an id with no link is not loaded yet")
    assertEqual(i.items[5], nil)
    assertEqual(i.slots[2], "empty", "neither an id nor a link")
    assertEqual(i.slots[4], nil, "the shirt has no state")
    local n = 0
    for _ in pairs(i.slots) do n = n + 1 end
    assertEqual(n, count)
    assertEqual(#M.__itemRequests, 1, "the client is asked for the missing item")
    assertEqual(M.__itemRequests[1], 12927)
end))

test("inspect_retry: a pending slot is read again until its link loads, and only then is the inspect released", fresh(function(tick)
    local u = unitRow{ ids = { [5] = 777 } }
    M.__units.target = u
    M.__units.party1 = unitRow{ name = "Zul", guid = "Player-1-0B" }
    inspectTarget()
    Inspect.Request("party1", true)
    assertEqual(Store.Person(DAE()).inspect.items[1], HELM, "what was read is stored at once")
    -- red under: a client's inspect released after the first read
    assertEqual(M.__inspectCleared, 0, "the client's inspect is held for the retries")
    assertEqual(Inspect.QueueState().inFlight, "Player-1-0A", "one in flight still")
    tick(Inspect.SPACING)
    M.__fireTimers()
    assertEqual(Store.Person(DAE()).inspect.slots[5], "pending", "still loading")
    assertEqual(#M.__notified, 1, "the next job waits for the last read")
    u.items[5] = OTHER
    M.__fireTimers()
    local i = Store.Person(DAE()).inspect
    assertEqual(i.items[5], OTHER, "the late link lands")
    assertEqual(i.slots[5], "item")
    assertEqual(i.slots[2], "empty")
    assertEqual(M.__inspectCleared, 1, "released once, after the last read")
    assertEqual(#M.__itemRequests, 1, "each item is asked for once")
    assertEqual(Inspect.Counters().stored >= 1, true)
    M.__fireTimers()
    assertEqual(M.__notified[2], "party1", "the queue moves on")
end))

test("inspect_retry_bounded: the retries stop after about three seconds, and the partial read is tried again soon", fresh(function(tick)
    M.__units.target = unitRow{ ids = { [5] = 777 } }
    assertTrue(Inspect.RETRIES * Inspect.RETRY_EVERY >= 2 and Inspect.RETRIES * Inspect.RETRY_EVERY <= 4)
    local stored = Inspect.Counters().stored
    inspectTarget()
    for _ = 1, Inspect.RETRIES do
        assertEqual(M.__inspectCleared, 0)
        M.__fireTimers()
    end
    assertEqual(M.__inspectCleared, 1, "the last retry releases the inspect")
    assertEqual(Inspect.QueueState().inFlight, nil)
    assertEqual(Inspect.Counters().stored, stored + 1, "one read, counted once")
    -- an incomplete read is not fresh for the whole delay, nor asked again at every target swap
    tick(Inspect.PARTIAL_TTL - 1)
    assertEqual(Inspect.Request("target", false), "fresh", "a target swap does not spam")
    tick(1)
    -- red under: an incomplete read that starts the re-inspect delay
    assertEqual(Inspect.Request("target", false), "queued")
end))

test("inspect_retry_leaves: a target who leaves during the retries keeps what was read", fresh(function(tick)
    M.__units.target = unitRow{ ids = { [5] = 777 } }
    inspectTarget()
    M.__units.target = unitRow{ name = "Zul", guid = "Player-1-0B" }
    M.__fireTimers()
    local i = Store.Person(DAE()).inspect
    assertEqual(i.items[1], HELM)
    assertEqual(i.slots[5], "pending")
    assertEqual(Store.Person(ZUL()), nil, "the next target's gear is not read as theirs")
    assertEqual(M.__inspectCleared, 1, "the inspect is released")
    tick(Inspect.SPACING)
    assertEqual(Inspect.Request("target", true), "queued")
    Inspect.Pump()
    assertEqual(#M.__notified, 2, "the queue is free")
end))

test("inspect_retry_moved: the player is followed to another unit during the retries", fresh(function()
    local u = unitRow{ ids = { [5] = 777 } }
    M.__units.target = u
    inspectTarget()
    M.__units.target, M.__units.focus = nil, u
    u.items[5] = OTHER
    M.__fireTimers()
    assertEqual(Store.Person(DAE()).inspect.items[5], OTHER)
end))

test("inspect_retry_standdown: a stood-down addon reads no more", fresh(function()
    M.__units.target = unitRow{ ids = { [5] = 777 } }
    inspectTarget()
    Inspect.Reset()
    assertEqual(M.__inspectCleared, 1, "the inspect is released")
    M.__units.target.items[5] = OTHER
    M.__fireTimers()
    assertEqual(Store.Person(DAE()).inspect.items[5], nil, "no retry runs")
end))

test("inspect_partial_keeps: a later partial read keeps a known link of the same item, and takes a changed one", fresh(function(tick)
    M.__units.target = unitRow{ items = { [1] = HELM, [5] = OTHER, [16] = BLADE } }
    inspectTarget()
    tick(Inspect.SPACING)
    M.__fireTimers()
    -- the helm is the same item, the chest another one, the blade is gone
    M.__units.target = unitRow{ items = { [2] = OTHER }, ids = { [1] = 19019, [5] = 888 } }
    inspectTarget()
    local i = Store.Person(DAE()).inspect
    -- red under: a read that replaces the slots whole
    assertEqual(i.items[1], HELM, "the same item keeps the link it had")
    assertEqual(i.slots[1], "item")
    assertEqual(i.items[5], nil, "another item: the old link is wrong")
    assertEqual(i.slots[5], "pending")
    assertEqual(i.items[16], nil, "an emptied slot is empty")
    assertEqual(i.slots[16], "empty")
    assertEqual(i.items[2], OTHER)
end))

test("inspect_level_only: an item level with no item anywhere is gear not loaded, never a bare player", fresh(function()
    M.__units.target = unitRow()
    inspectTarget()
    M.__fireTimers()
    local u = unitRow{ items = {} }
    M.__units.target = u
    NS.addon.OnInspectReady(NS.addon, "INSPECT_READY", "Player-1-0A")
    M.__fireTimers()
    -- red under: sixteen empty slots over the links already known
    assertEqual(Store.Person(DAE()).inspect.items[1], HELM, "the known links stay")
    u.items = { [1] = OTHER }
    M.__fireTimers()
    local i = Store.Person(DAE()).inspect
    assertEqual(i.items[1], OTHER, "the retry reads every slot")
    assertEqual(i.slots[16], "empty", "and now knows the empty ones")
end))

test("inspect_link_whole: an item's enchant, gems and suffix stay in the stored link", fresh(function()
    local link = "|cffa335ee|Hitem:19019:3789:192985::::-23:1234:60:71::13:2:1:2:::::|h[Crown of the Owl]|h|r"
    M.__units.target = unitRow{ items = { [1] = link } }
    inspectTarget()
    assertEqual(Store.Person(DAE()).inspect.items[1], link)
end))

test("inspect_hidden_item: a slot whose id is a secret holds an item, so the known link stays", fresh(function(tick)
    local restore = T.kit.installSecretValue(M)
    local ok, err = pcall(function()
        M.__units.target = unitRow()
        inspectTarget()
        tick(Inspect.SPACING)
        M.__units.target = unitRow{ items = { [16] = BLADE }, ids = { [1] = T.secret(19019) } }
        inspectTarget()
        local i = Store.Person(DAE()).inspect
        -- red under: a secret id read as an empty slot
        assertEqual(i.slots[1], "item")
        assertEqual(i.items[1], HELM)
    end)
    restore()
    if not ok then error(err, 0) end
end))

test("inspect_retry_quiet: a retry that learns nothing stores nothing and tells nobody", fresh(function()
    local updates = 0
    local target = NS.NewBusTarget()
    target:RegisterMessage(NS.MSG.PERSON_UPDATED, function() updates = updates + 1 end)
    M.__units.target = unitRow{ items = {}, ids = {} }
    inspectTarget()
    local after = updates
    for _ = 1, Inspect.RETRIES do M.__fireTimers() end
    target:UnregisterAllMessages()
    assertEqual(after, 1, "the first read is stored")
    -- red under: a store at every retry
    assertEqual(updates, 1, "nothing new, nothing sent")
    assertEqual(Store.Person(DAE()).inspect.slots[1], "pending")
end))

-- ── incomplete reads (the UX redesign's F4) ─────────────────────────────────────────────────────

-- Run the retries of the read in progress out.
local function runRetries()
    for _ = 1, Inspect.RETRIES do M.__fireTimers() end
end

test("inspect_partial_kept_link: a read with a slot not loaded is incomplete, even when a kept link fills it", fresh(function(tick)
    M.__units.target = unitRow()
    inspectTarget()
    assertEqual(Store.Person(DAE()).inspect.partial, nil, "every slot answered: complete")
    tick(Inspect.SPACING)
    M.__units.target = unitRow{ items = { [16] = BLADE }, ids = { [1] = 19019 } }
    inspectTarget()
    runRetries()
    local i = Store.Person(DAE()).inspect
    assertEqual(i.slots[1], "item", "the known link fills the slot")
    -- red under: a delay read off the merged slots
    assertEqual(i.partial, true)
    tick(Inspect.PARTIAL_TTL)
    assertEqual(Inspect.Request("target", false), "queued", "asked again soon")
    M.__units.target.items[1] = HELM
    Inspect.Pump()
    ready("Player-1-0A")
    assertEqual(Store.Person(DAE()).inspect.partial, nil, "a whole read ends it")
    tick(Inspect.PARTIAL_TTL)
    assertEqual(Inspect.Request("target", false), "fresh")
end))

test("inspect_extra_slots: the shirt and the tabard keep a known link and take one that loads on a retry", fresh(function(tick)
    M.__units.target = unitRow{ items = { [1] = HELM, [4] = OTHER, [19] = BLADE } }
    inspectTarget()
    tick(Inspect.SPACING)
    M.__units.target = unitRow{ items = { [1] = HELM }, ids = { [4] = 777, [19] = 888 } }
    inspectTarget()
    local i = Store.Person(DAE()).inspect
    -- red under: an extra slot read for its link alone
    assertEqual(i.items[4], OTHER, "the same shirt, its link not loaded")
    assertEqual(i.items[19], nil, "another tabard: the old link is wrong")
    assertEqual(i.slots[4], nil, "no state of its own")
    assertEqual(i.partial, nil, "and never makes the read incomplete")
    tick(Inspect.SPACING)
    M.__units.target = unitRow{ items = { [1] = HELM }, ids = { [5] = 12927, [19] = 19020 } }
    inspectTarget()
    assertEqual(Store.Person(DAE()).inspect.items[4], nil, "a shirt taken off")
    M.__units.target.items[19] = BLADE
    M.__fireTimers()
    -- red under: a retry that stores only when a gear slot changed
    assertEqual(Store.Person(DAE()).inspect.items[19], BLADE)
end))

test("inspect_partial_carries: an incomplete read keeps the level, spec and talents it has no answer for", fresh(function(tick)
    M.__units.target = unitRow()
    inspectTarget()
    local talents = Store.Person(DAE()).inspect.talents
    tick(Inspect.SPACING)
    M.__units.target = { name = "Dae'gun", realm = "Argent Dawn", guid = "Player-1-0A", ids = { [1] = 19019 } }
    inspectTarget()
    local i = Store.Person(DAE()).inspect
    -- red under: an ids-only read that replaces the whole inspect
    assertEqual(i.ilvl, 612.4)
    assertEqual(i.spec, 71)
    assertEqual(i.talents, talents)
    -- the read completes, still without a level: nothing has answered it
    M.__units.target.items = { [1] = HELM }
    M.__fireTimers()
    i = Store.Person(DAE()).inspect
    assertEqual(i.partial, nil)
    assertEqual(i.ilvl, 612.4)
    tick(Inspect.SPACING)
    M.__units.target = unitRow{ ilvl = 620, spec = 72, talents = false, ids = { [5] = 777 } }
    inspectTarget()
    i = Store.Person(DAE()).inspect
    assertEqual(i.ilvl, 620, "a later read answers them")
    assertEqual(i.spec, 72)
    assertEqual(i.talents, nil, "another specialization: the old talents are wrong")
end))
