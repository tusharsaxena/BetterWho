local _, NS = ...
-- modules/StoreClean.lua — NS.StoreClean, the clean-up of what nameplates in capital cities saved before
-- the capture left them out by default (*In capital cities*): the stored sightings whose source is a nameplate and
-- whose zone is one of this client's capitals (defaults/Capitals.lua). It never runs by itself: the
-- History tab of the Data settings page counts, asks, then runs it (settings/PageRows.lua).
--
-- WHO GOES. A person left with no sighting goes too, unless there is something else to know them by: a
-- note, a rating, a tag they typed, the *Always keep* mark, a group with the player, an inspect, a message or an invite
-- sent from the recruiting view (`contacted`), any other contact (modules/StoreContacts.lua), or one of the player's
-- own rules (modules/StoreKeep.lua). A person who had no sighting left before is not looked at.
--
-- WHO STAYS keeps a summary that agrees with what is left. TIMES SEEN drops by what went, never below
-- what is left nor below 1. `firstSeen` moves to the oldest sighting left only when it was one of those
-- removed (an earlier meeting whose sighting the retention has dropped still counts). `lastSeen` and
-- `lastZone` move to the newest one left only while the last place is a capital: elsewhere, the last
-- report was no capital nameplate. With no sighting left they stand.
--
-- THE STEPS. The walk is the store's own (Store.PeopleWalker: no copy, people met since wait), a slice
-- of Store.CHUNK_MS a frame, held while the player is in combat. It keeps the root it began on, so test
-- mode or a simulation started meanwhile changes nothing. The stand-down drops it: a count is forgotten,
-- a run keeps what it did, and a second run finds the rest. PERSON_UPDATED goes out once, at the end.
--
-- THE FORMAT is modules/Store.lua's packed sighting (docs/schema.md), read here without decoding it all:
-- the zone's id and the "n" of a nameplate. The interned zone names stay, since ids are places in the list.
--
-- LOAD ORDER. LOAD-BEARING: after modules/Store.lua (Store.__parts), and core/BetterWho.lua (NS.addon,
-- NS.STAND_DOWN), read at FILE SCOPE; modules/StoreKeep.lua's parts and Capture.IsCapital at CALL time.

NS.StoreClean = NS.StoreClean or {}
local Clean = NS.StoreClean
local Store, L = NS.Store, NS.L
local parts = Store.__parts

Clean.STEP = 0          -- seconds between two slices (AceTimer floors it at a frame)
Clean.COMBAT_WAIT = 1   -- seconds between two looks while combat holds it

local PLATE = "^[^,]+,([^,]*),[^,]*,[^,]*,[^,]*,n,"   -- a nameplate's packed sighting: its zone id
local HEAD = "^([^,]+),([^,]*)"                         -- any packed sighting: its time, its zone id

local job   -- the count or the run under way, else nil

-- Whether the interned zone `id` (as packed) is a capital. Each id is asked once; a purge meanwhile
-- starts new intern lists, and so new answers.
local function isCapital(jb, id)
    local zones = jb.root.intern.zones
    if jb.zones ~= zones then jb.zones, jb.capital = zones, {} end
    local known = jb.capital[id]
    if known == nil then
        known = NS.Capture.IsCapital(zones[tonumber(id, 36) or 0])
        jb.capital[id] = known
    end
    return known
end

local function isPlate(jb, packed)
    local id = packed:match(PLATE)
    return id ~= nil and isCapital(jb, id)
end

-- How many of `list` go, and the time of the oldest one that does.
local function tally(jb, list)
    local n, oldest = 0, nil
    for i = 1, #list do
        if isPlate(jb, list[i]) then
            n = n + 1
            oldest = oldest or tonumber((list[i]:match(HEAD)), 36)
        end
    end
    return n, oldest
end

local function sweep(jb, list)
    local n = 0
    for i = 1, #list do
        local v = list[i]
        if not isPlate(jb, v) then
            n = n + 1
            list[n] = v
        end
    end
    for i = #list, n + 1, -1 do list[i] = nil end
end

-- Whether `p` stays with no sighting left (WHO GOES), by the rules `rules`.
local function known(p, rules)
    return parts.kept(p, rules) or p.inspect ~= nil or p.contacted ~= nil or p.contacts ~= nil
        or (p.groups ~= nil and #p.groups > 0)
end

parts.known = known   -- modules/StoreSides.lua asks the same

-- `p`'s summary after `gone` of their sightings went, the oldest of those at `oldest` (WHO STAYS).
local function follow(jb, p, list, gone, oldest)
    p.seen = math.max((p.seen or 0) - gone, #list, 1)
    if #list == 0 then return end
    if p.firstSeen == nil or p.firstSeen == oldest then
        p.firstSeen = tonumber((list[1]:match(HEAD)), 36)
    end
    if not NS.Capture.IsCapital(p.lastZone) then return end
    local t, zone = list[#list]:match(HEAD)
    p.lastSeen, p.lastZone = tonumber(t, 36), jb.root.intern.zones[tonumber(zone, 36) or 0]
end

local function visit(jb, key, p)
    local r = jb.root
    local list = r.sightings[key]
    if not list then return end
    local gone, oldest = tally(jb, list)
    if gone == 0 then return end
    -- whom a rule kept as the run began, or keeps now, stays: never one more than the question said
    local goes = gone == #list and not known(p, jb.rules) and not parts.kept(p, jb.now)
    jb.sightings = jb.sightings + gone
    if goes then jb.players = jb.players + 1 end
    if not jb.remove then return end
    if goes then return parts.dropPerson(r, key) end
    sweep(jb, list)
    follow(jb, p, list, gone, oldest)
    if #list == 0 then parts.dropList(r, key) end
end

local function finish(jb)
    job = nil
    NS.Debug("Store", "clean-up %s: %s sightings, %s players", jb.remove and "removed" or "counted", jb.sightings, jb.players)
    if jb.remove and jb.sightings > 0 then parts.changed(nil) end
end

local step
local function again(delay) NS.addon:ScheduleTimer(step, delay) end

step = function()
    local jb = job
    if not jb then return end
    if NS.Compat.InCombatLockdown() then return again(Clean.COMBAT_WAIT) end
    jb.now = parts.rules()
    if not jb.walker.Step(Store.CHUNK_MS, jb.visit) then return again(Clean.STEP) end
    finish(jb)
    if jb.done then jb.done({ sightings = jb.sightings, players = jb.players }) end
end

--- Why the clean-up cannot start now, as the line to print, or nil: the addon stood down, test mode or a
--- simulation (either shows another history), combat, or one already under way.
--- @return string|nil
function Clean.Refusal()
    local down = NS.StoodDownRefusal()
    if down then return down end
    if NS.IsTestMode() or (NS.Sim and NS.Sim:IsActive()) then
        return L["The clean-up is off while test mode or a simulation is on."]
    end
    if NS.Compat.InCombatLockdown() then return L["The clean-up cannot start in combat."] end
    if job then return L["The clean-up is still working."] end
    return nil
end

local function start(remove, done)
    local refusal = Clean.Refusal()
    if refusal then
        NS.Debug("Store", "clean-up refused: %s", refusal)
        NS.Print(refusal)
        return false
    end
    local jb = { root = parts.home(), walker = Store.PeopleWalker(), remove = remove, done = done,
        rules = parts.rules(), sightings = 0, players = 0 }
    jb.visit = function(key, p) visit(jb, key, p) end
    job = jb
    step()
    return true
end

--- Count what a run would remove, in steps; `done{ sightings, players }` gets both numbers. Refused (one
--- line printed, false, `done` never called) as Clean.Refusal says.
--- @param done function|nil
--- @return boolean started
function Clean.Count(done) return start(false, done) end

--- Remove every stored nameplate sighting in a capital, and the people that leaves with nothing (WHO
--- GOES), in steps; `done{ sightings, players }` gets what went. Safe to run again. Refused as Count is.
--- @param done function|nil
--- @return boolean started
function Clean.Run(done) return start(true, done) end

-- The stand-down cancels the timer (core/BetterWho.lua), so the job would never go on.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() if job then finish(job) end end
