local _, NS = ...
-- modules/Inspect.lua — NS.Inspect, the inspect cache (spec §3 way in 4, §5 the card's Gear): another
-- player's item level, worn items, spec, talents and PvP figures, read through the client's inspect one
-- player at a time and stored on the person (NS.Store.SetInspect), so the card shows them long after the
-- player has gone. Adapted from Drop Watcher's inspect broker, cut down to what a card needs.
--
-- WHAT IS STORED. person.inspect = { t, ilvl, items = {[slot] = link}, slots = {[slot] = state}, partial,
-- spec, talents, trees, treesT, ranks, pvp, nearby, level } (docs/schema.md): `t` the time of the read, `ilvl` the client's
-- equipped item level, `items` the links that answered, `slots` what is known of each of the GEAR_SLOTS
-- (below), `partial` true for a read that ended with a slot whose link never came (a known link may still
-- fill it), `spec` the specialization id (class-wide on WoW Forever, forever-quirks-§6), `talents` the
-- loadout import string, `trees` the points spent in each talent tree (read at `treesT`), `ranks` each
-- talent's rank (modules/Talents.lua),
-- `pvp` the honor level, the kills and the ratings (read at its own `t`), and `nearby` true while only the nearby pass has asked (below). Each read
-- replaces the last, but never drops a link already known for an item it saw without its link, and an
-- incomplete one keeps what it does not answer (Store.SetInspect); a read with neither an item nor an item
-- level (the client cleared its inspect first) stores nothing.
-- Secret values are skipped field by field (spec §6.1).
--
-- AUTO AND MANUAL. Request(unit, manual). Auto requests come from modules/InspectWhen.lua (the target, the
-- group, a trade, a duel; it also tries again for whoever is out of range); they run only with *Inspect
-- automatically* (`capture.inspect`) and *Record in the open world* (`capture.world`) on, only out
-- of combat, and never again inside TTL seconds of the person's last inspect (PARTIAL_TTL when that one
-- ended with slots still pending: soon, but not at every target swap), unless the player's level is another than
-- at that inspect (`level`). A manual request (the card's
-- Inspect, the unit-frame menu) ignores the switches and the TTL and goes ahead of every auto
-- job. None inspects a non-player, the player, or a unit whose name or GUID is secret. Turning either switch off
-- drops the auto jobs that wait (DropAutomatic).
--
-- THE QUEUE. One job per GUID, manual ones first, each in arrival order, at most QUEUE_CAP. One
-- NotifyInspect is in flight at a time, at least SPACING seconds after the last one (anyone's: the
-- NotifyInspect hook counts other addons' and Blizzard's). The whole queue waits in combat (a manual
-- job queued in combat is sent when PLAYER_REGEN_ENABLED arrives) and while Blizzard's inspect window
-- is open, so the player's own inspect is never taken over. At send time the job's unit is found
-- again by GUID (a token can move); a job whose player is gone, cannot be inspected or is out of
-- range is dropped from the queue: modules/InspectWhen.lua's looks bring a target or a group member back.
--
-- NEARBY. With *Inspect nearby players* (`capture.inspectNearby`) on besides the two switches above, a
-- player whose nameplate appears or who is under the mouse is noted, the last NEARBY_QUEUE of them, and one is
-- inspected when nothing else waits: NEARBY_SPACING seconds after the last inspect (anyone's), out of
-- combat, inside the same TTL, and never where a sighting from that nameplate or from the mouse is not recorded
-- (NS.Capture.IsExcludedFor: a zone never recorded, by default a capital). One who
-- has gone or cannot be inspected is dropped; one still too far away is tried again at the next turn.
-- THE HANDLER is O(1), for a crowded city: one flag (NEARBY_ON, the three switches resolved), one GUID, two lookups in the store and a look
-- through the few noted. Someone the store does not know by GUID is no player or was not recorded, so
-- nobody else needs reading: modules/Capture.lua's row for the same event runs first (load order). An
-- inspect nobody but this pass asked for is stored `nearby = true`; a request for the target, the group or
-- by hand while it is in flight takes it over. The store keeps the newest Store.NEARBY_CAP of them, at the
-- retention prune, which also runs after every NEARBY_PRUNE of them in a long session.
--
-- WHOSE FIGURES. The talent trees and the PvP figures come from calls that name no player: they answer for
-- whoever the client inspected last. `current` is that player's GUID: set by their INSPECT_READY,
-- forgotten at the next NotifyInspect, anyone's, and when the inspect is released. The trees are read only
-- while `current` is the read's player. The PvP figures come later, with INSPECT_HONOR_UPDATE, which names
-- nobody either, so they are read only for a flight of our own that nobody has taken over, once that event
-- has come since it was sent, and a flight that has all its gear waits for it, HONOR_WAIT seconds after its
-- INSPECT_READY at most. Every NotifyInspect, anyone's, is owed one update for HONOR_OWED seconds (`owed`,
-- the times they were sent), and each update that comes settles the oldest. A flight sent while some are owed
-- has that many in `doubt`: as many updates are taken for the earlier players' and not used. An update that
-- never comes so costs the flights close behind it their figures, never gives them another player's.
--
-- THE READ. INSPECT_READY for the job in flight is read READ_DELAY seconds later. The client knows a
-- worn item's id at once but answers no link until it has loaded the item (forever-quirks-§2), so each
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
-- THE TALENTS' RANKS are read once the trees are, a frame's share of nodes at a time (NS.Talents.Step), before
-- the retries and the wait for the PvP figures, and only while `current` is still the read's player: another
-- inspect in between ends them and the split stays without its nodes. The PvP figures that come in meanwhile
-- are read at the next frame, not after the ranks.
--
-- FORGOTTEN MEANWHILE. A read stores several times. Once its player has no inspect any more (Forget, Purge), it
-- stores nothing further. A player forgotten while in a group is not inspected by itself again until that group ends,
-- and one forgotten outside a group not before they are met again (`forgotten`): an inspect would make them known
-- once more. A request by hand ends it. The session remembers it, nothing is saved.
--
-- THE STATISTICS are another request (modules/InspectStats.lua), which each stored read hands its player to
-- once it is over and the queue may move on. A target, a group member or a nearby player whose inspect is still
-- fresh is handed over too while they have none stored, with no inspect; a nearby one in the nearby turn.
--
-- COSTS. Memory only besides the stored read: the queue and the flight. modules/Capture.lua records
-- the inspect's sighting from the same INSPECT_READY; this module never records sightings. The
-- inspect of a player already known is stored whatever the sighting exclusions say (they gate sightings, as
-- for groups). An automatic one of a stranger is not made where a target is not recorded; one made by hand (ByHand)
-- makes them known, but in a zone never recorded it is only shown (Store.ShowInspect).
--
-- THE EDGE. INSPECT_READY, INSPECT_HONOR_UPDATE, NAME_PLATE_UNIT_ADDED,
-- UPDATE_MOUSEOVER_UNIT and PLAYER_REGEN_ENABLED are NS.FEATURE_EVENTS rows, shared with the other modules' rows through core/BetterWho.lua's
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
Inspect.NEARBY_ON     = true   -- the three switches of a nearby inspect all on (NEARBY); kept here by
                               -- settings/PageRows.lua, since a crowd's events ask it
Inspect.QUEUE_CAP     = 40     -- jobs; a raid's worth
Inspect.RECHECK       = 1      -- seconds between looks while Blizzard's inspect window holds the queue
Inspect.RETRY_EVERY   = 0.6    -- seconds between two reads of the slots still pending
Inspect.RETRIES       = 5      -- reads after the first, about three seconds in all
Inspect.PARTIAL_TTL   = 60     -- seconds: TTL for a person whose last inspect ended with pending slots
Inspect.HONOR_WAIT    = 1.5    -- seconds after INSPECT_READY a flight waits for INSPECT_HONOR_UPDATE at most
Inspect.HONOR_OWED    = 10     -- seconds an earlier inspect's INSPECT_HONOR_UPDATE may still come in
Inspect.NEARBY_SPACING = 10    -- seconds between any inspect and a nearby one
Inspect.NEARBY_QUEUE  = 8      -- nearby players noted at once, the newest
Inspect.NEARBY_PRUNE  = 250    -- nearby inspects stored between two prunes in one session
Inspect.FIRST_TALENT  = 10     -- the level of the first talent point (readFlight)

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
local nearby, nearbyStored = {}, 0   -- the players noted, oldest first; the inspects stored since a prune
local inFlight, lastNotifyAt
local current, owed = nil, {}     -- WHOSE FIGURES
local misses = {}                 -- [guid] = the target's, group's and manual inspects in a row that missed (Inspect.Misses)
local forgotten = {}              -- [guid] = a player taken out of the store: true while their group lasts, then false
local timers = {}
local notifying = false   -- true while this module calls NotifyInspect, so the hook knows its own
local counters = { requested = 0, sent = 0, stored = 0, timeouts = 0, nearby = 0, ranks = 0 }

local addon = NS.addon

-- What the debug lines say of a request not taken, by Request's answer.
local REFUSED = { otherside = "the other faction", off = "a switch is off", combat = "a fight", forgotten = "forgotten",
    fresh = "fresh", unrecorded = "a stranger where targets are not recorded" }
local windowHolds = false   -- the trace said that Blizzard's inspect window holds the queue

-- How a debug line names the player `guid`: as the store does, else by the GUID.
local function nameOf(guid) return (NS.Store.LastInspect(guid)) or guid end

local function cancel(name)
    local h = timers[name]
    if h then addon:CancelTimer(h) end
    timers[name] = nil
end

--- The session's counts for the diagnostics report: { requested, sent, stored, timeouts, nearby (the
--- sends the nearby pass asked for), ranks (the reads that got every talent's rank) }.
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
--- parked (combat holds it), nearby (the players noted) }.
--- @return table
function Inspect.QueueState()
    return { queued = #queue, inFlight = inFlight and inFlight.guid or nil, parked = parked(),
        nearby = #nearby }
end

-- The flight is over: its timeout canceled, whether it brought anything noted, and the client's inspect released
-- when it was ours and Blizzard's inspect window has not taken it.
local function endFlight()
    local f = inFlight
    if f and not (f.nearby or f.dropped) then
        misses[f.guid] = (f.partial or not f.stored) and (misses[f.guid] or 0) + 1 or nil
    end
    inFlight = nil
    cancel("ready")
    if f and f.ours and not NS.Compat.IsInspectFrameShown() then
        current = nil
        NS.Compat.ClearInspectPlayer()
    end
end

--- Forget the queue, the flight and the timers (the stand-down, the suites). Stored reads stay.
function Inspect.Reset()
    if inFlight then endFlight() end
    for name in pairs(timers) do cancel(name) end
    queue, seq, lastNotifyAt = {}, 0, nil
    nearby, current, owed, misses, forgotten, windowHolds = {}, nil, {}, {}, {}, false
    if NS.InspectWhen then NS.InspectWhen.Reset() end
end

-- ── finding a player's unit ──────────────────────────────────────────────────────────────────

local function holds(unit, guid) return NS.Compat.UnitGUID(unit) == guid end

local function isNamed(unit, key)
    local who = NS.Compat.UnitPlayer(unit)
    return who ~= nil and NS.Store.Key(who.name, who.realm) == key
end

local PLATES = {}
for i = 1, 40 do PLATES[i] = "nameplate" .. i end

-- The first of target, focus, mouseover, the group and the nameplates for which `matches(unit, wanted)`. Walked
-- when an inspect is sent and read and for a duel, never for an event of the crowd's.
local function findUnit(matches, wanted)
    for _, list in ipairs({ { "target", "focus", "mouseover" }, NS.Compat.GroupUnits(), PLATES }) do
        for _, unit in ipairs(list) do
            if matches(unit, wanted) then return unit end
        end
    end
    return nil
end

-- The unit holding `guid` now, the hint first.
local function unitFor(guid, hint)
    if hint and holds(hint, guid) then return hint end
    return findUnit(holds, guid)
end

--- The unit holding the player `guid` now, the unit `hint` first, or nil (modules/InspectStats.lua's too).
--- @param guid string
--- @param hint string|nil
--- @return string|nil
function Inspect.UnitFor(guid, hint) return unitFor(guid, hint) end

--- The unit in sight of the player called `name` ("Name" or "Name-Realm", as an event gives it), or nil.
--- @param name string|nil
--- @return string|nil
function Inspect.UnitNamed(name)
    if NS.Compat.IsSecret(name) then return nil end
    local key = NS.Store.Key(name)
    return key and findUnit(isNamed, key) or nil
end

-- ── the read ─────────────────────────────────────────────────────────────────────────────────

-- A read in progress is `rd` = { guid, unit, flight, t, tries, items, slots, ids, ilvl, spec, talents,
-- trees, unspent (the client answered, with no point in any tree), nodes (the ranks' read, false once it is over), ranks, pvp, mplus, nearby, held, stored }: `items`, `slots` and `ids` by slot, filled over the first read
-- and its retries.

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

--- Read the gear of `unit` into `rd` = { items = {}, slots = {}, ids = {} }, again for what is still pending: also the
--- player's own (modules/Self.lua). Answers whether anything changed; `rd.bare` is true when nothing was in any slot.
--- @param rd table
--- @param unit string
--- @return boolean
function Inspect.ReadGear(rd, unit) return readGear(rd, unit) end

--- How many gear slots of `slots` hold an item whose link has not come.
--- @param slots table
--- @return number
function Inspect.Pending(slots) return countSlots(slots, "pending") end

-- Whether the PvP figures the client holds are this read's player's (WHOSE FIGURES).
local function honorIsTheirs(rd)
    local f = rd.flight
    return f ~= nil and f == inFlight and f.ours and f.honor == true and current == rd.guid
end

-- Set `rd[field]` to `v`; answers whether that changed it.
local function learn(rd, field, v)
    if rd[field] == v then return false end
    rd[field] = v
    return true
end

-- Read what only this read's own flight may answer: the talent trees and the PvP figures, and who asked.
-- "No point in any tree" is taken only from someone too low to have one: the client may say it before the talents are
-- in (34 of the owner's 261 players inspected at level 60 had none stored, 2026-12-30), and it would take their known
-- trees away. From anyone else it is no answer. Answers whether anything changed.
local function readFlight(rd, who)
    local Compat = NS.Compat
    local changed = false
    if not rd.trees and current == rd.guid then
        local trees, unspent = Compat.InspectTrees(rd.spec, who.class)
        changed = learn(rd, "trees", trees)
        local low = who.level ~= nil and who.level < Inspect.FIRST_TALENT
        changed = learn(rd, "unspent", not trees and low and unspent or nil) or changed
    end
    if not rd.pvp and honorIsTheirs(rd) then changed = learn(rd, "pvp", Compat.InspectPvP()) or changed end
    return learn(rd, "nearby", rd.flight and rd.flight.nearby or nil) or changed
end

-- Read what is not gear: the level, the spec, the talents and the PvP figures, and who asked. Each answer
-- once known stays, but the level, which the client may still raise. Answers whether anything changed.
local function readFigures(rd, unit, who)
    local Compat = NS.Compat
    local changed = learn(rd, "ilvl", Compat.InspectItemLevel(unit) or rd.ilvl)
    changed = learn(rd, "spec", rd.spec or Compat.InspectSpecID(unit)) or changed
    changed = learn(rd, "talents", rd.talents or Compat.InspectTalents(unit)) or changed
    changed = readFlight(rd, who) or changed
    if rd.mplus == nil then rd.mplus = Compat.MythicPlusRating(unit) or false end
    who.mplus = rd.mplus or nil
    return changed
end

-- A read was stored for the first time: count it, and prune once a session has stored enough nearby ones.
local function noteStored(rd)
    rd.stored = true
    if rd.flight then rd.flight.stored = true end
    counters.stored = counters.stored + 1
    if not rd.nearby then return end
    nearbyStored = nearbyStored + 1
    if nearbyStored < Inspect.NEARBY_PRUNE then return end
    nearbyStored = 0
    NS.Capture.SchedulePrune()
end

-- Whether the read `rd` of the player `who` is shown and not kept: a stranger's in a zone never recorded, and all of
-- that read, wherever it ends.
local function isGuest(rd, who)
    if NS.Store.LastInspect(rd.guid, NS.Store.Key(who.name, who.realm)) then return false end
    rd.guest = rd.guest or (not rd.stored and NS.Capture.IsExcludedFor((NS.Compat.ZoneText()), "inspect", true))
    return rd.guest
end

-- Store what the read `rd` knows so far on the player `who`, or show it (isGuest).
local function store(rd, who)
    local guest = isGuest(rd, who)
    if rd.stored and not guest and not select(2, NS.Store.LastInspect(rd.guid)) then return end   -- FORGOTTEN MEANWHILE
    local set = guest and NS.Store.ShowInspect or NS.Store.SetInspect
    local key = set(who, { t = rd.t, ilvl = rd.ilvl, items = rd.items, slots = rd.slots,
        ids = rd.ids, spec = rd.spec, talents = rd.talents, trees = rd.trees, ranks = rd.ranks, pvp = rd.pvp,
        unspent = rd.unspent, nearby = rd.nearby })
    if key and not rd.stored then noteStored(rd) end
end

-- What a read knows of the talents, for its line. "none spent" is believed of the lowest levels alone (readFlight).
local function talentsOf(rd)
    if rd.trees then return "read" end
    return rd.unspent and "none spent" or "no answer"
end

-- The one line of a read, once it is over; `who` is nil when no unit holds its player any more.
local function traceRead(rd, who)
    if not NS.State.debug then return end
    local outcome = rd.stored and (rd.guest and "shown, not kept" or "stored") or "nothing to store"
    NS.Debug(TAG, "read %s: %s%s, %s tries, %s slots pending, talents=%s, pvp=%s", nameOf(rd.guid), outcome,
        who and "" or ", then out of sight", rd.tries + 1, countSlots(rd.slots, "pending"), talentsOf(rd), rd.pvp ~= nil)
end

-- Read `unit` (which holds the read's GUID) and store what is better than before.
local function read(rd, unit, who)
    local changed = readGear(rd, unit)
    changed = readFigures(rd, unit, who) or changed
    if changed then store(rd, who) end
end

-- Read what came in since the last frame of the ranks' read and store it.
local function readBetween(rd, who)
    if readFlight(rd, who) then store(rd, who) end
end

-- Read a frame's share of the talents' ranks (THE TALENTS' RANKS); answers whether some are left.
local function readRanks(rd, who)
    if rd.nodes == false or not rd.trees then return false end
    if current == rd.guid then rd.nodes = rd.nodes or NS.Talents.Begin(rd.spec, who.class) or false
    else rd.nodes = false end
    if not rd.nodes then return false end
    if not NS.Talents.Step(rd.nodes) then return true end
    rd.ranks, rd.nodes = rd.nodes.ranks, false
    if rd.ranks then
        counters.ranks = counters.ranks + 1
        store(rd, who)
    end
    return false
end

-- ── the pump ─────────────────────────────────────────────────────────────────────────────────

local schedulePump, armNearby

local function onTimeout()
    timers.ready = nil
    if not inFlight then return end
    counters.timeouts = counters.timeouts + 1
    if NS.State.debug then NS.Debug(TAG, "no reply for %s", nameOf(inFlight.guid)) end
    endFlight()
    schedulePump(0)
end

-- How many inspects are still owed their INSPECT_HONOR_UPDATE; those past HONOR_OWED are forgotten.
local function countOwed()
    local now = Inspect.now()
    while owed[1] and now - owed[1] >= Inspect.HONOR_OWED do table.remove(owed, 1) end
    return #owed
end

-- An inspect was asked for now, by anyone: the spacing starts again, its update is owed, and the figures
-- that name no player are nobody's until its INSPECT_READY.
local function noteAsked()
    countOwed()
    lastNotifyAt, current = Inspect.now(), nil
    owed[#owed + 1] = lastNotifyAt
end

-- Send `job` to `unit`.
local function send(job, unit)
    inFlight = { guid = job.guid, unit = unit, ours = true, nearby = job.nearby, manual = job.manual, doubt = countOwed() }
    noteAsked()
    counters.sent = counters.sent + 1
    if job.nearby then counters.nearby = counters.nearby + 1 end
    notifying = true
    local ok, err = pcall(NS.Compat.NotifyInspect, unit)
    notifying = false
    if not ok then
        inFlight = nil
        error(err, 0)
    end
    timers.ready = addon:ScheduleTimer(onTimeout, Inspect.READY_TIMEOUT)
    windowHolds = false
    if NS.State.debug then
        NS.Debug(TAG, "sent for %s (%s)", nameOf(job.guid), job.manual and "by hand" or job.nearby and "nearby" or "automatic")
    end
end

-- Blizzard's own inspect window holds the queue: one line, however long it is looked at.
local function waitForWindow()
    if not windowHolds then
        windowHolds = true
        NS.Debug(TAG, "%s waiting: the client's own inspect window is open", #queue)
    end
    schedulePump(Inspect.RECHECK)
end

-- The first job whose player can be inspected now, with its unit; the jobs before it that cannot
-- are dropped.
local function pick()
    while #queue > 0 do
        local job = table.remove(queue, 1)
        local unit = unitFor(job.guid, job.unit)
        if unit and Inspect.InReach(unit) then return job, unit end
        if NS.State.debug then NS.Debug(TAG, "dropped %s: %s", nameOf(job.guid), unit and "cannot inspect now" or "gone") end
    end
    return nil
end

--- Move the queue on: send the next job when nothing is in flight, the queue is not parked (combat,
--- Blizzard's inspect window) and the spacing has run. Re-arms itself while it waits on the spacing
--- or the inspect window; combat's end (PLAYER_REGEN_ENABLED) re-arms it after a fight. With nothing
--- queued the turn is the nearby players'.
function Inspect.Pump()
    if NS.IsStoodDown() or inFlight or parked() then return end
    if #queue == 0 then return armNearby() end
    if NS.Compat.IsInspectFrameShown() then return waitForWindow() end
    local wait = lastNotifyAt and (lastNotifyAt + Inspect.SPACING - Inspect.now()) or 0
    if wait > 0 then return schedulePump(wait) end
    local job, unit = pick()
    if job then return send(job, unit) end
    armNearby()
end

schedulePump = function(delay)
    if timers.pump or NS.IsStoodDown() then return end
    timers.pump = addon:ScheduleTimer(function()
        timers.pump = nil
        Inspect.Pump()
    end, delay)
end

-- How long the stored inspect `ins` counts as fresh: TTL, or PARTIAL_TTL for an incomplete one (one
-- stored before `partial` was kept says so by a pending slot).
local function freshFor(ins)
    if not ins.partial and countSlots(ins.slots or {}, "pending") == 0 then return Inspect.TTL end
    return math.min(Inspect.PARTIAL_TTL, Inspect.TTL)
end

-- Whether the stored inspect `last` (nil for none) of a player now at `level` (nil when the client hides it) is
-- recent enough not to be asked for again: another level is another build.
local function isFresh(last, level)
    if not (last and last.t) or Inspect.stamp() - last.t >= freshFor(last) then return false end
    return level == nil or last.level == nil or last.level == level
end

-- Whether a nearby player at `level` with the stored inspect `last` has nothing to be asked for.
local function isSettled(guid, last, level)
    return isFresh(last, level) and not NS.InspectStats.Missing(guid)
end

-- Whether the player `guid`, whom the store has under `key` (nil: does not know), was forgotten and is to stay so
-- (FORGOTTEN MEANWHILE).
local function isForgotten(guid, key)
    local grouped = forgotten[guid]
    return grouped == true or (grouped == false and key == nil)
end

-- ── nearby players ───────────────────────────────────────────────────────────────────────────

-- The first noted player who can be inspected now, with their unit and whether only their statistics are
-- missing. One who has gone, cannot be inspected, was inspected meanwhile or is not recorded here is dropped; one
-- out of range stays noted.
local function pickNearby()
    local i, zone = 1, (NS.Compat.ZoneText())
    while nearby[i] do
        local job = nearby[i]
        local unit = unitFor(job.guid, job.unit)
        local _, last = NS.Store.LastInspect(job.guid)
        local level = unit and NS.Compat.UnitLevel(unit)
        if not unit or isSettled(job.guid, last, level) or NS.Capture.IsExcludedFor(zone, job.source)
            or not NS.Compat.CanInspect(unit) then
            table.remove(nearby, i)
        elseif NS.Compat.InInspectRange(unit) then
            table.remove(nearby, i)
            return job, unit, isFresh(last, level)
        else
            i = i + 1
        end
    end
    return nil
end

-- Inspect one noted player, when nothing else is waiting. A flight or a queued job ends in Pump, which
-- arms this again.
local function pumpNearby()
    if NS.IsStoodDown() or inFlight or #queue > 0 or parked() then return end
    if not Inspect.NEARBY_ON then
        nearby = {}
        return
    end
    if NS.Compat.IsInspectFrameShown() then return armNearby(Inspect.NEARBY_SPACING) end
    if lastNotifyAt and lastNotifyAt + Inspect.NEARBY_SPACING > Inspect.now() then return armNearby() end
    local job, unit, fresh = pickNearby()
    if job and not fresh then return send(job, unit) end
    if job then NS.InspectStats.After(job.guid, unit) end
    armNearby(Inspect.NEARBY_SPACING)
end

-- Arm the nearby turn: NEARBY_SPACING seconds after the last inspect, and not before `atLeast` seconds.
armNearby = function(atLeast)
    if #nearby == 0 or timers.nearby or inFlight or NS.IsStoodDown() then return end
    local wait = lastNotifyAt and lastNotifyAt + Inspect.NEARBY_SPACING - Inspect.now() or 0
    timers.nearby = addon:ScheduleTimer(function()
        timers.nearby = nil
        pumpNearby()
    end, math.max(0, wait, atLeast or 0))
end

--- Note the player `unit` shows (a nameplate, the mouse) for a nearby inspect (NEARBY). O(1): one GUID, the
--- store's two lookups, the zone the capture has just read for the same event and the few already noted. The zone is
--- read again at the turn (pickNearby).
--- @param unit string
--- @param source string "nameplate" or "mouseover"
function Inspect.Nearby(unit, source)
    if NS.IsStoodDown() or not Inspect.NEARBY_ON or parked() then return end
    local guid = NS.Compat.UnitGUID(unit)
    if not guid then return end
    local key, last = NS.Store.LastInspect(guid)
    if not key or isForgotten(guid, key) or NS.Capture.IsExcludedFor(NS.Capture.LastZone(), source)
        or isSettled(guid, last, last and NS.Compat.UnitLevel(unit))
        or NS.Capture.WasOtherSide(guid) then return end
    for _, job in ipairs(nearby) do
        if job.guid == guid then
            job.unit = unit
            if source == "mouseover" then job.source = source end   -- pointing at someone outranks their nameplate
            return
        end
    end
    if #nearby >= Inspect.NEARBY_QUEUE then table.remove(nearby, 1) end
    nearby[#nearby + 1] = { guid = guid, unit = unit, source = source, nearby = true }
    armNearby()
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

-- Whether a player the store does not know may not be made known here by an automatic inspect.
local function isUnrecorded()
    return NS.Capture.IsExcludedFor((NS.Compat.ZoneText()), "target")
end

-- Why an auto request for `who` is not queued, or nil when it may be.
local function autoRefusal(who)
    if not Inspect.IsAuto() then return "off" end
    if parked() then return "combat" end
    local key, last = NS.Store.LastInspect(who.guid, NS.Store.Key(who.name, who.realm))
    if isForgotten(who.guid, key) then return "forgotten" end
    if isFresh(last, who.level) then return "fresh" end
    return not key and isUnrecorded() and "unrecorded" or nil
end

-- What modules/InspectWhen.lua asks before it asks for anyone.

--- Whether the switches of the automatic inspects are on.
--- @return boolean
function Inspect.IsAuto() return setting("inspect") ~= false and setting("world") ~= false end

--- Why an automatic request for `who` (Compat.UnitPlayer's shape) would not be queued, as Request answers it, or
--- nil when it would.
--- @param who table
--- @param unit string the unit it was read from
--- @return string|nil
function Inspect.Refusal(who, unit)
    return NS.Capture.IsOtherSide(unit, who.faction) and "otherside" or autoRefusal(who)
end

--- One debug line on a target `who` whom nothing asks for by itself, and why; none for the same again.
--- @param who table
--- @param why string|nil Refusal's answer; nil: out of reach, and looked for again
function Inspect.TraceTarget(who, why)
    NS.DebugChanged("Inspect.target", TAG, "target %s not inspected by itself: %s", who.name, why and REFUSED[why] or "out of reach")
end

--- Whether the player `guid` is queued or in flight already, for more than the nearby pass.
--- @param guid string
--- @return boolean
function Inspect.IsAsked(guid)
    if inFlight and inFlight.guid == guid and not (inFlight.nearby or inFlight.dropped) then return true end
    return findJob(guid) ~= nil
end

--- Whether an inspect of the player `guid` is queued, in flight or being read, whoever asked for it: what the card's
--- bar calls scanning (modules/ScanBar.lua).
--- @param guid string
--- @return boolean
function Inspect.IsReading(guid)
    if inFlight and inFlight.guid == guid and not inFlight.dropped then return true end
    return timers["read:" .. guid] ~= nil or findJob(guid) ~= nil
end

--- Whether `unit` can be inspected from here.
--- @param unit string
--- @return boolean
function Inspect.InReach(unit) return NS.Compat.CanInspect(unit) and NS.Compat.InInspectRange(unit) end

--- How many inspects of the player `guid` in a row stored nothing (no answer, or an empty one) or ended with an item
--- still loading.
--- @param guid string
--- @return number
function Inspect.Misses(guid) return misses[guid] or 0 end

--- Whether the inspect of the player `guid` now asked for or answered is one the player made: by hand here, or in
--- Blizzard's own inspect window.
--- @param guid string
--- @return boolean
function Inspect.ByHand(guid)
    if inFlight and inFlight.guid == guid and inFlight.manual then return true end
    return NS.Compat.InspectWindowGUID() == guid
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

-- The player `unit` is, or nil and why they may not be asked for: "otherside", or nothing for no player.
local function askable(unit)
    if NS.IsStoodDown() then return nil end
    local who = NS.Compat.UnitPlayer(unit)
    if not (who and who.guid) then return nil end
    if NS.Capture.IsOtherSide(unit, who.faction) then return nil, "otherside" end
    return who
end

-- One debug line for a request by hand: for `who`, or refused for `why`.
local function traceByHand(who, why)
    if not NS.State.debug then return end
    if who then NS.Debug(TAG, "asked for by hand: %s", nameOf(who.guid))
    else NS.Debug(TAG, "not asked for by hand: %s", REFUSED[why] or "no other player there") end
end

--- Ask for `unit`'s inspect. `manual` (the card, a unit menu) ignores the switches and the TTL and
--- jumps the auto queue; one already in flight for a nearby player becomes this request's. Answers "queued" (queued, already queued or in flight), or for an auto
--- request, "otherside" (the other faction's player, by hand too), "off" (a switch), "combat", "forgotten" (FORGOTTEN MEANWHILE), "fresh" (inspected inside TTL seconds, or
--- PARTIAL_TTL) or "unrecorded" (a stranger, where a target is not recorded); nil for
--- a stood-down addon, no unit, a non-player, the player or a secret name or GUID.
--- @param unit string
--- @param manual boolean|nil
--- @return string|nil
function Inspect.Request(unit, manual)
    local who, why = askable(unit)
    if manual then traceByHand(who, why) end
    if not who then return why end
    local guid = who.guid
    counters.requested = counters.requested + 1
    local mine = inFlight and inFlight.guid == guid and not inFlight.dropped
    if manual then
        forgotten[guid] = nil
    else
        local refusal = autoRefusal(who)
        -- the flight's own first read is what makes its player fresh
        if refusal and not (mine and refusal == "fresh") then
            if refusal == "fresh" and NS.InspectStats.Missing(guid) then NS.InspectStats.After(guid, unit) end
            return refusal
        end
    end
    if mine then
        inFlight.nearby, inFlight.manual = nil, inFlight.manual or manual
        return "queued"
    end
    if enqueue(guid, unit, manual) then schedulePump(0)
    else NS.DebugChanged("Inspect.full", TAG, "automatic requests left out: %s are waiting already", #queue) end
    return "queued"
end

local function without(list, guid)
    local out = {}
    for _, job in ipairs(list) do
        if job.guid ~= guid then out[#out + 1] = job end
    end
    return out
end

--- Drop every inspect asked for of the player `guid` (nil: of everyone), for Store.Forget and Store.Purge,
--- so none stores the person again, nor an automatic one later (FORGOTTEN MEANWHILE). One sent and not answered stays
--- in flight, `dropped`, until its INSPECT_READY or timeout, since that answer is still to come.
--- @param guid string|nil
function Inspect.Forget(guid)
    if guid then forgotten[guid] = #NS.Compat.GroupUnits() > 0 end
    NS.Self.Drop(guid)
    queue, nearby = guid and without(queue, guid) or {}, guid and without(nearby, guid) or {}
    for name in pairs(timers) do
        if name == "read:" .. (guid or "") or (not guid and name:find("^read:")) then cancel(name) end
    end
    if not inFlight or (guid and inFlight.guid ~= guid) then return end
    if not inFlight.readyAt then
        inFlight.dropped = true
        return
    end
    endFlight()
    schedulePump(0)
end

--- The group changed: with it over, a member forgotten in it is one met outside (FORGOTTEN MEANWHILE).
function Inspect.OnRoster()
    if next(forgotten) == nil or #NS.Compat.GroupUnits() > 0 then return end
    for guid in pairs(forgotten) do forgotten[guid] = false end
end

--- An automatic inspect's switch was turned off (settings/PageRows.lua, ApplyCache): nobody waits for one any more,
--- nor for the statistics behind one. What was asked for by hand stays, and so does the inspect in flight.
function Inspect.DropAutomatic()
    local kept = {}
    for _, job in ipairs(queue) do
        if job.manual then kept[#kept + 1] = job end
    end
    queue, nearby = kept, {}
    NS.InspectStats.DropAutomatic()
end

--- NotifyInspect was called (the hook). Anyone's call restarts the spacing; another's call while
--- ours is in flight takes the client's inspect over, so ours is not cleared after the read, and the
--- figures that name no player are nobody's until its INSPECT_READY.
function Inspect.OnNotifyInspect()
    if notifying or NS.IsStoodDown() then return end
    noteAsked()
    if inFlight then inFlight.ours = false end
end

-- ── the events (NS.FEATURE_EVENTS rows; methods of NS.addon) ─────────────────────────────────

local step

-- Run `rd`'s next step in `delay` seconds.
local function stepIn(rd, delay)
    local name = "read:" .. rd.guid
    timers[name] = addon:ScheduleTimer(function()
        timers[name] = nil
        step(rd)
    end, delay)
end

-- Hold `rd`'s flight for its INSPECT_HONOR_UPDATE, once and for what is left of HONOR_WAIT; answers
-- whether it is held. A nearby player's never keeps a queued one waiting.
local function holdForHonor(rd)
    local f = rd.flight
    if rd.held or not f or f ~= inFlight or not f.ours or f.honor or f.doubt > 0 or current ~= rd.guid
        or not NS.Compat.HasInspectPvP() then
        return false
    end
    if f.nearby and #queue > 0 then return false end
    local left = f.readyAt + Inspect.HONOR_WAIT - Inspect.now()
    if left <= 0 then return false end
    rd.held, f.held = true, rd
    stepIn(rd, left)
    return true
end

-- One step of the read `rd`: read what is not known yet, then wait for the next step or, with nothing
-- left to wait for, end the read and its flight.
step = function(rd)
    local unit = unitFor(rd.guid, rd.unit)
    local who = unit and NS.Compat.UnitPlayer(unit)
    if who then
        if rd.nodes then readBetween(rd, who) else read(rd, unit, who) end
        if readRanks(rd, who) then return stepIn(rd, 0) end
        if rd.tries < Inspect.RETRIES and countSlots(rd.slots, "pending") > 0 then
            rd.tries = rd.tries + 1
            return stepIn(rd, Inspect.RETRY_EVERY)
        end
        if holdForHonor(rd) then return end
    end
    traceRead(rd, who)
    if rd.flight and inFlight == rd.flight then
        rd.flight.partial = countSlots(rd.slots, "pending") > 0
        endFlight()
        schedulePump(0)
    end
    if who and rd.stored then NS.InspectStats.After(rd.guid, unit, rd.flight and rd.flight.manual) end
end

-- Whether an inspect nobody here asked for may be stored: not one of a player who was forgotten, nor one that would
-- make a stranger known where a target is not recorded, unless the player made it.
local function mayStore(guid, unit)
    if Inspect.ByHand(guid) then
        forgotten[guid] = nil
        return true
    end
    local who = NS.Compat.UnitPlayer(unit)
    if not who then return false end
    local key = NS.Store.LastInspect(guid, NS.Store.Key(who.name, who.realm))
    return not isForgotten(guid, key) and (key ~= nil or not isUnrecorded())
end

-- The unit to read the inspect of `guid` from, answered to our flight `f` or to nobody here (nil); nil for none.
local function unitToRead(guid, f)
    if f and f.dropped then return nil end
    local unit = unitFor(guid, f and f.unit)
    if unit and NS.Capture.IsOtherSide(unit, NS.Compat.UnitFaction(unit)) then return nil end
    if f then return unit end
    return unit and mayStore(guid, unit) and unit or nil
end

addon.OnInspectReady = function(_, _, guid)
    if NS.IsStoodDown() or type(guid) ~= "string" or NS.Compat.IsSecret(guid) then return end
    current = guid
    local f = inFlight and inFlight.guid == guid and inFlight or nil
    if f then
        f.readyAt = f.readyAt or Inspect.now()
        cancel("ready")
    end
    local unit = unitToRead(guid, f)
    if not unit then
        if f then endFlight() schedulePump(0) end
        return
    end
    cancel("read:" .. guid)
    stepIn({ guid = guid, unit = unit, flight = f, t = Inspect.stamp(), tries = 0, items = {}, slots = {},
        ids = {} }, Inspect.READ_DELAY)
end

-- The PvP figures of an inspect are in (WHOSE FIGURES): the oldest one owed them, so ours once a flight of our
-- own has none before it. A flight held for it reads on at once.
addon.OnInspectHonor = function()
    if NS.IsStoodDown() then return end
    if countOwed() > 0 then table.remove(owed, 1) end
    local f = inFlight
    if not f or not f.ours or f.honor then return end
    if f.doubt > 0 then
        f.doubt = f.doubt - 1
        return
    end
    f.honor = true
    local rd = f.held
    if not rd then return end
    f.held = nil
    cancel("read:" .. rd.guid)
    step(rd)
end

addon.OnInspectNameplate = function(_, _, unit) Inspect.Nearby(unit, "nameplate") end
addon.OnInspectMouseover = function() Inspect.Nearby("mouseover", "mouseover") end

addon.OnInspectRegen = function()
    if NS.IsStoodDown() or (#queue == 0 and #nearby == 0) then return end
    schedulePump(0)
end

local EV = NS.FEATURE_EVENTS
EV[#EV + 1] = { "INSPECT_READY", "OnInspectReady" }
EV[#EV + 1] = { "INSPECT_HONOR_UPDATE", "OnInspectHonor" }
EV[#EV + 1] = { "NAME_PLATE_UNIT_ADDED", "OnInspectNameplate" }
EV[#EV + 1] = { "UPDATE_MOUSEOVER_UNIT", "OnInspectMouseover" }
EV[#EV + 1] = { "PLAYER_REGEN_ENABLED", "OnInspectRegen" }

-- Installed once, at load: a hook cannot be removed, so it checks the latch itself.
NS.Compat.HookNotifyInspect(function() Inspect.OnNotifyInspect() end)

-- The stand-down cancels every timer after its steps run (core/BetterWho.lua); this releases an
-- inspect in flight and forgets the queue. The stand-up has nothing to rebuild: requests start it.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() Inspect.Reset() end
