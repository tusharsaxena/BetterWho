local _, NS = ...
-- modules/Inspect.lua — NS.Inspect, the inspect cache (spec §3 way in 4, §5 the card's Gear): another
-- player's item level, worn items, spec and talents, read through the client's inspect one player at
-- a time and stored on the person (NS.Store.SetInspect), so the card shows them long after the player
-- has gone. Adapted from Drop Watcher's inspect broker, cut down to what a card needs.
--
-- WHAT IS STORED. person.inspect = { t, ilvl, items = {[slot] = link}, slots = {[slot] = state}, partial,
-- spec, talents } (docs/schema.md): `t` the time of the read, `ilvl` the client's equipped item level, `items`
-- the links that answered, `slots` what is known of each of the GEAR_SLOTS (below), `partial` true for a read
-- that ended with a slot whose link never came (a known link may still fill it), `spec` the
-- specialization id (class-wide on WoW Forever, forever-quirks-§6) and `talents` the loadout import string
-- (Retail only, probe P-TALENTS). Each read replaces the last, but never drops a link already
-- known for an item it saw without its link, and an incomplete one keeps the last level, spec and
-- talents it does not answer (Store.SetInspect); a read with neither an item nor an item
-- level (the client cleared its inspect first) stores nothing.
-- Secret values are skipped field by field (spec §6.1).
--
-- AUTO AND MANUAL. Request(unit, manual). Auto requests come from PLAYER_TARGET_CHANGED (the target)
-- and the roster (each member, one pass a second after a burst settles); they run only with *Inspect
-- automatically* (`capture.inspect`) and *Record in the open world* (`capture.world`) on, only out
-- of combat, and never again inside TTL seconds of the person's last inspect (PARTIAL_TTL when that one
-- ended with slots still pending: soon, but not at every target swap). A manual request (the card's
-- Inspect, the unit-frame menu) ignores the switches and the TTL and goes ahead of every auto
-- job. Neither inspects a non-player, the player, or a unit whose name or GUID is secret.
--
-- THE QUEUE. One job per GUID, manual ones first, each in arrival order, at most QUEUE_CAP. One
-- NotifyInspect is in flight at a time, at least SPACING seconds after the last one (anyone's: the
-- NotifyInspect hook counts other addons' and Blizzard's). The whole queue waits in combat (a manual
-- job queued in combat is sent when PLAYER_REGEN_ENABLED arrives) and while Blizzard's inspect window
-- is open, so the player's own inspect is never taken over. At send time the job's unit is found
-- again by GUID (a token can move); a job whose player is gone, cannot be inspected or is out of
-- range is dropped, not retried: the next target change or roster pass asks again.
--
-- THE READ. INSPECT_READY for the job in flight is read READ_DELAY seconds later. The client knows a
-- worn item's id at once but answers no link until it has loaded the item (midnight-quirks §3), so each
-- slot is one of three: "item" (its link), "pending" (an item, no link yet) or "empty" (neither). What
-- was read is stored at once; the client is asked to load the pending items, and their slots are read
-- again every RETRY_EVERY seconds, RETRIES times at most, each better read stored over the last. An item
-- level with no item in any slot is gear that has not arrived, not a bare player: every slot is pending.
-- A retry that finds nothing in a pending slot leaves it pending (the client let the inspect go). The
-- retries end when nothing is pending, when they run out, or when no unit holds the GUID any more; only
-- then is the flight over and the client's inspect released (ClearInspectPlayer), unless Blizzard's
-- inspect window has taken it, and only then does the queue move on. An
-- INSPECT_READY nobody here asked for (the player's own inspect, another addon's) is read the same
-- way when the player is in sight, for free. No reply within READY_TIMEOUT seconds ends the flight and
-- the queue moves on.
--
-- COSTS. Memory only besides the stored read: the queue and the flight. modules/Capture.lua records
-- the inspect's sighting from the same INSPECT_READY; this module never records sightings. The
-- inspect is stored whatever the sighting exclusions say (they gate sightings, as for groups).
--
-- THE EDGE. INSPECT_READY, PLAYER_TARGET_CHANGED, GROUP_ROSTER_UPDATE and PLAYER_REGEN_ENABLED are
-- NS.FEATURE_EVENTS rows, shared with the other modules' rows through core/BetterWho.lua's
-- dispatcher. The stand-down releases an inspect in flight and forgets the queue; the hook stays
-- installed (it cannot be removed) and does nothing while stood down.

NS.Inspect = NS.Inspect or {}
local Inspect = NS.Inspect

local TAG = "Inspect"

Inspect.SPACING       = 2      -- seconds between two NotifyInspect calls (anyone's)
Inspect.READY_TIMEOUT = 4      -- seconds to wait for INSPECT_READY
Inspect.READ_DELAY    = 0.2    -- seconds after INSPECT_READY before the links are read
Inspect.TTL           = 3600   -- seconds: an auto request inside this of the last inspect is not sent;
                               -- *Re-inspect delay*, kept here by settings/PageRows.lua
Inspect.ROSTER_DELAY  = 1      -- seconds: a burst of GROUP_ROSTER_UPDATE becomes one pass
Inspect.QUEUE_CAP     = 40     -- jobs; a raid's worth
Inspect.RECHECK       = 1      -- seconds between looks while Blizzard's inspect window holds the queue
Inspect.RETRY_EVERY   = 0.6    -- seconds between two reads of the slots still pending
Inspect.RETRIES       = 5      -- reads after the first, about three seconds in all
Inspect.PARTIAL_TTL   = 60     -- seconds: TTL for a person whose last inspect ended with pending slots

--- The gear slots in the card's order: head, neck, shoulders, back, chest, wrists, hands, waist, legs,
--- feet, the two rings, the two trinkets, main hand, off hand; on WoW Forever the ranged slot last.
Inspect.GEAR_SLOTS = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17 }
-- Read with no state and no retry of their own: the shirt and the tabard, which are not gear.
local EXTRA_SLOTS = { 4, 19 }
local ranged = NS.Compat.ForClient({ "forever" }) and Inspect.GEAR_SLOTS or EXTRA_SLOTS
ranged[#ranged + 1] = 18

--- The clock the spacing and timeouts read (seconds, GetTime). A field so the suites can hold it.
--- @return number
function Inspect.now() return GetTime() end

--- The clock a stored read is stamped with (seconds, time()). A field so the suites can hold it.
--- @return number
function Inspect.stamp() return time() end

local queue, seq = {}, 0
local inFlight, lastNotifyAt
local timers = {}
local notifying = false   -- true while this module calls NotifyInspect, so the hook knows its own
local counters = { requested = 0, sent = 0, stored = 0, timeouts = 0 }

local addon = NS.addon

local function cancel(name)
    local h = timers[name]
    if h then addon:CancelTimer(h) end
    timers[name] = nil
end

--- The session's counts for the diagnostics report: { requested, sent, stored, timeouts }.
--- @return table
function Inspect.Counters()
    local out = {}
    for k, v in pairs(counters) do out[k] = v end
    return out
end

local function setting(key)
    local p = NS.db and NS.db.profile
    local cap = p and p.capture
    local v = cap and cap[key]
    if v == nil then v = NS.defaults.profile.capture[key] end
    return v
end

local function parked()
    return NS.Compat.InCombatLockdown()
end

--- The queue as the diagnostics report and the suites read it: { queued, inFlight (the GUID or nil),
--- parked (combat holds it) }.
--- @return table
function Inspect.QueueState()
    return { queued = #queue, inFlight = inFlight and inFlight.guid or nil, parked = parked() }
end

-- The flight is over: its timeout canceled, and the client's inspect released when it was ours and
-- Blizzard's inspect window has not taken it.
local function endFlight()
    local f = inFlight
    inFlight = nil
    cancel("ready")
    if f and f.ours and not NS.Compat.IsInspectFrameShown() then NS.Compat.ClearInspectPlayer() end
end

--- Forget the queue, the flight and the timers (the stand-down, the suites). Stored reads stay.
function Inspect.Reset()
    if inFlight then endFlight() end
    for name in pairs(timers) do cancel(name) end
    queue, seq, lastNotifyAt = {}, 0, nil
end

-- ── finding a player's unit ──────────────────────────────────────────────────────────────────

local function names(unit, guid)
    return NS.Compat.UnitGUID(unit) == guid
end

-- The unit holding `guid` now: the hint first, then target, focus, mouseover and the group.
local function unitFor(guid, hint)
    if hint and names(hint, guid) then return hint end
    for _, unit in ipairs({ "target", "focus", "mouseover" }) do
        if names(unit, guid) then return unit end
    end
    for _, unit in ipairs(NS.Compat.GroupUnits()) do
        if names(unit, guid) then return unit end
    end
    return nil
end

-- ── the read ─────────────────────────────────────────────────────────────────────────────────

-- A read in progress is `rd` = { guid, unit, flight, t, tries, items, slots, ids, ilvl, spec, talents,
-- stored }: `items`, `slots` and `ids` by slot, filled over the first read and its retries.

-- Read one slot of `unit` into `rd`; answers whether that taught anything new.
local function readSlot(rd, unit, slot)
    local link = NS.Compat.InventoryItemLink(unit, slot)
    if link then
        rd.items[slot], rd.slots[slot] = link, "item"
        return true
    end
    local id, hidden = NS.Compat.InventoryItemID(unit, slot)
    local news = rd.slots[slot] == nil
    if news then rd.slots[slot] = (id or hidden) and "pending" or "empty" end
    if id and id ~= rd.ids[slot] then
        rd.ids[slot], news = id, true
        NS.Compat.RequestItemData(id)
    end
    return news
end

-- Read one of the EXTRA_SLOTS: its link, else its id (true for a hidden one), by which the store keeps a
-- link it knows. Answers whether a link or a new id came.
local function readExtra(rd, unit, slot)
    if rd.items[slot] then return false end
    local link = NS.Compat.InventoryItemLink(unit, slot)
    if link then
        rd.items[slot] = link
        return true
    end
    local id, hidden = NS.Compat.InventoryItemID(unit, slot)
    id = id or hidden
    if not id or id == rd.ids[slot] then return false end
    rd.ids[slot] = id
    NS.Compat.RequestItemData(id)
    return true
end

-- How many of `slots` are in `state`.
local function countSlots(slots, state)
    local n = 0
    for _, s in pairs(slots) do
        if s == state then n = n + 1 end
    end
    return n
end

-- Read the gear slots not settled yet, and the extra ones; answers whether anything changed.
local function readGear(rd, unit)
    local changed, wasBare = false, rd.bare
    if wasBare then rd.slots = {} end
    for _, slot in ipairs(Inspect.GEAR_SLOTS) do
        local state = rd.slots[slot]
        if state == nil or state == "pending" then changed = readSlot(rd, unit, slot) or changed end
    end
    rd.bare = countSlots(rd.slots, "empty") == #Inspect.GEAR_SLOTS
    if rd.bare then
        for _, slot in ipairs(Inspect.GEAR_SLOTS) do rd.slots[slot] = "pending" end
    end
    changed = changed and not (wasBare and rd.bare)
    for _, slot in ipairs(EXTRA_SLOTS) do changed = readExtra(rd, unit, slot) or changed end
    return changed
end

-- Read `unit` (which holds the read's GUID) and store what is better than before.
local function read(rd, unit, who)
    local Compat = NS.Compat
    local changed = readGear(rd, unit)
    local ilvl = Compat.InspectItemLevel(unit) or rd.ilvl
    local spec = rd.spec or Compat.InspectSpecID(unit)
    local talents = rd.talents or Compat.InspectTalents(unit)
    if ilvl ~= rd.ilvl or spec ~= rd.spec or talents ~= rd.talents then changed = true end
    rd.ilvl, rd.spec, rd.talents = ilvl, spec, talents
    if not changed then return end
    local key = NS.Store.SetInspect(who, { t = rd.t, ilvl = rd.ilvl, items = rd.items, slots = rd.slots,
        ids = rd.ids, spec = rd.spec, talents = rd.talents })
    if key and not rd.stored then
        rd.stored = true
        counters.stored = counters.stored + 1
    end
    NS.Debug(TAG, "read %s (try %d): %s, %d slots pending", tostring(key or rd.guid), rd.tries,
        key and "stored" or "nothing to store", countSlots(rd.slots, "pending"))
end

-- ── the pump ─────────────────────────────────────────────────────────────────────────────────

local schedulePump

local function onTimeout()
    timers.ready = nil
    if not inFlight then return end
    counters.timeouts = counters.timeouts + 1
    NS.Debug(TAG, "no reply for %s", tostring(inFlight.guid))
    endFlight()
    schedulePump(0)
end

-- Send `job` to `unit`.
local function send(job, unit)
    inFlight = { guid = job.guid, unit = unit, ours = true }
    lastNotifyAt = Inspect.now()
    counters.sent = counters.sent + 1
    notifying = true
    local ok, err = pcall(NS.Compat.NotifyInspect, unit)
    notifying = false
    if not ok then
        inFlight = nil
        error(err, 0)
    end
    timers.ready = addon:ScheduleTimer(onTimeout, Inspect.READY_TIMEOUT)
end

-- The first job whose player can be inspected now, with its unit; the jobs before it that cannot
-- are dropped.
local function pick()
    while #queue > 0 do
        local job = table.remove(queue, 1)
        local unit = unitFor(job.guid, job.unit)
        if unit and NS.Compat.CanInspect(unit) and NS.Compat.InInspectRange(unit) then return job, unit end
        NS.Debug(TAG, "dropped %s: %s", tostring(job.guid), unit and "cannot inspect now" or "gone")
    end
    return nil
end

--- Move the queue on: send the next job when nothing is in flight, the queue is not parked (combat,
--- Blizzard's inspect window) and the spacing has run. Re-arms itself while it waits on the spacing
--- or the inspect window; combat's end (PLAYER_REGEN_ENABLED) re-arms it after a fight.
function Inspect.Pump()
    if NS.IsStoodDown() or inFlight or #queue == 0 or parked() then return end
    if NS.Compat.IsInspectFrameShown() then return schedulePump(Inspect.RECHECK) end
    local wait = lastNotifyAt and (lastNotifyAt + Inspect.SPACING - Inspect.now()) or 0
    if wait > 0 then return schedulePump(wait) end
    local job, unit = pick()
    if job then send(job, unit) end
end

schedulePump = function(delay)
    if timers.pump or NS.IsStoodDown() then return end
    timers.pump = addon:ScheduleTimer(function()
        timers.pump = nil
        Inspect.Pump()
    end, delay)
end

-- ── the public surface ───────────────────────────────────────────────────────────────────────

local function findJob(guid)
    for i, job in ipairs(queue) do
        if job.guid == guid then return job, i end
    end
    return nil
end

-- Insert `job` behind the last job of its rank (manual ahead of auto).
local function insert(job)
    local at = #queue + 1
    if job.manual then
        at = 1
        while queue[at] and queue[at].manual do at = at + 1 end
    end
    table.insert(queue, at, job)
end

-- How long the stored inspect `ins` counts as fresh: TTL, or PARTIAL_TTL for an incomplete one (one
-- stored before `partial` was kept says so by a pending slot).
local function freshFor(ins)
    if not ins.partial and countSlots(ins.slots or {}, "pending") == 0 then return Inspect.TTL end
    return math.min(Inspect.PARTIAL_TTL, Inspect.TTL)
end

-- Why an auto request is not queued, or nil when it may be.
local function autoRefusal(key)
    if setting("inspect") == false or setting("world") == false then return "off" end
    if parked() then return "combat" end
    local p = key and NS.Store.Person(key)
    local last = p and p.inspect
    if last and last.t and Inspect.stamp() - last.t < freshFor(last) then return "fresh" end
    return nil
end

-- Queue `guid`'s inspect, or refresh the job already queued for it (a manual request jumps the auto
-- queue). Answers false when a full auto queue drops the request.
local function enqueue(guid, unit, manual)
    local job, i = findJob(guid)
    if job then
        job.unit = unit
        if manual and not job.manual then
            table.remove(queue, i)
            job.manual = true
            insert(job)
        end
        return true
    end
    if #queue >= Inspect.QUEUE_CAP and not manual then return false end
    seq = seq + 1
    insert({ guid = guid, unit = unit, manual = manual and true or false, seq = seq })
    return true
end

--- Ask for `unit`'s inspect. `manual` (the card, a unit menu) ignores the switches and the TTL and
--- jumps the auto queue. Answers "queued" (queued, already queued or in flight), or for an auto
--- request "off" (a switch), "combat" or "fresh" (inspected inside TTL seconds, or PARTIAL_TTL); nil for
--- a stood-down addon, no unit, a non-player, the player or a secret name or GUID.
--- @param unit string
--- @param manual boolean|nil
--- @return string|nil
function Inspect.Request(unit, manual)
    if NS.IsStoodDown() then return nil end
    local who = NS.Compat.UnitPlayer(unit)
    if not (who and who.guid) then return nil end
    local guid = who.guid
    counters.requested = counters.requested + 1
    if not manual then
        local refusal = autoRefusal(NS.Store.KeyForGUID(guid) or NS.Store.Key(who.name, who.realm))
        if refusal then return refusal end
    end
    if inFlight and inFlight.guid == guid then return "queued" end
    if enqueue(guid, unit, manual) then schedulePump(0) end
    return "queued"
end

--- NotifyInspect was called (the hook). Anyone's call restarts the spacing; another's call while
--- ours is in flight takes the client's inspect over, so ours is not cleared after the read.
function Inspect.OnNotifyInspect()
    if notifying or NS.IsStoodDown() then return end
    lastNotifyAt = Inspect.now()
    if inFlight then inFlight.ours = false end
end

-- ── the events (NS.FEATURE_EVENTS rows; methods of NS.addon) ─────────────────────────────────

-- One step of the read `rd`: read what is not known yet, then wait for the next step or, with nothing
-- left to wait for, end the read and its flight.
local function step(rd)
    local unit = unitFor(rd.guid, rd.unit)
    local who = unit and NS.Compat.UnitPlayer(unit)
    if who then
        read(rd, unit, who)
        if rd.tries < Inspect.RETRIES and countSlots(rd.slots, "pending") > 0 then
            rd.tries = rd.tries + 1
            local name = "read:" .. rd.guid
            timers[name] = addon:ScheduleTimer(function()
                timers[name] = nil
                step(rd)
            end, Inspect.RETRY_EVERY)
            return
        end
    end
    if rd.flight and inFlight == rd.flight then
        endFlight()
        schedulePump(0)
    end
end

addon.OnInspectReady = function(_, _, guid)
    if NS.IsStoodDown() or type(guid) ~= "string" or NS.Compat.IsSecret(guid) then return end
    local f = inFlight and inFlight.guid == guid and inFlight or nil
    if f then cancel("ready") end
    local unit = unitFor(guid, f and f.unit)
    if not unit then
        if f then endFlight() schedulePump(0) end
        return
    end
    local name = "read:" .. guid
    cancel(name)
    timers[name] = addon:ScheduleTimer(function()
        timers[name] = nil
        step({ guid = guid, unit = unit, flight = f, t = Inspect.stamp(), tries = 0, items = {}, slots = {},
            ids = {} })
    end, Inspect.READ_DELAY)
end

addon.OnInspectTarget = function()
    if NS.IsStoodDown() then return end
    Inspect.Request("target", false)
end

addon.OnInspectRoster = function()
    if timers.roster or NS.IsStoodDown() then return end
    timers.roster = addon:ScheduleTimer(function()
        timers.roster = nil
        for _, unit in ipairs(NS.Compat.GroupUnits()) do Inspect.Request(unit, false) end
    end, Inspect.ROSTER_DELAY)
end

addon.OnInspectRegen = function()
    if NS.IsStoodDown() or #queue == 0 then return end
    schedulePump(0)
end

local EV = NS.FEATURE_EVENTS
EV[#EV + 1] = { "INSPECT_READY", "OnInspectReady" }
EV[#EV + 1] = { "PLAYER_TARGET_CHANGED", "OnInspectTarget" }
EV[#EV + 1] = { "GROUP_ROSTER_UPDATE", "OnInspectRoster" }
EV[#EV + 1] = { "PLAYER_REGEN_ENABLED", "OnInspectRegen" }

-- Installed once, at load: a hook cannot be removed, so it checks the latch itself.
NS.Compat.HookNotifyInspect(function() Inspect.OnNotifyInspect() end)

-- The stand-down cancels every timer after its steps run (core/BetterWho.lua); this releases an
-- inspect in flight and forgets the queue. The stand-up has nothing to rebuild: requests start it.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() Inspect.Reset() end
