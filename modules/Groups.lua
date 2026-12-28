local _, NS = ...
-- modules/Groups.lua — NS.Groups, Better Who's own record of the groups the player shared with
-- other players (spec §6.6). It feeds the card's *Grouped N×* tag and its Interactions; no other addon is
-- read (spec §13.1).
--
-- THE ENTRIES. A roster pass (Groups.Sync) opens an entry for each member not already open and
-- closes the entry of each member who left; leaving the group closes them all. One entry is one
-- continuous membership: { start, stop, zone, sub, instance, difficulty }. `zone` and `sub`
-- (the sub-zone) are where the pass that opened it found the player; entering an instance while grouped names the entry after the
-- instance (and its difficulty) unless it already names one, so a dungeon group formed in a city
-- reads as the dungeon (`sub` is then the dungeon's too). The data lives on the person, written through NS.Store's group API; this
-- module decides when, and keeps only the session's open set.
--
-- ACROSS A RELOAD. The logout and the stand-down stamp every open entry (Store.StampGroups). The
-- first pass of the next session continues the entries of members still in the group and closes the
-- others at their stamp, so a /reload is not a second group and a member who left while the player
-- was away is closed where Better Who last saw them, never at the next login.
--
-- WHO COUNTS. Every member Compat.UnitPlayer answers, in sight or not: a member in another zone is
-- still grouped with the player. A member whose name the client has not loaded ("Unknown", or a
-- secret name) is still there (Compat.UnitLoading): found by their GUID, their open entry is kept,
-- neither closed nor reopened, so one membership stays one entry and one *Grouped* count. One with no
-- readable GUID cannot be told apart from anyone, so that pass closes nobody (and a session's first
-- pass leaves the saved entries for the next); the next full pass closes whoever left. A pass that
-- finds the player in a group but no member at all closes nothing. The sighting exclusions (capitals, the never-record list, *Record
-- in the open world*) gate sightings, not groups (builder's call). A secret name or GUID skips the
-- member, as it skips a sighting.
--
-- THE EDGE. GROUP_ROSTER_UPDATE (a second after a burst settles), PLAYER_ENTERING_WORLD (a pass, then
-- the instance) and PLAYER_LOGOUT are NS.FEATURE_EVENTS rows, shared with
-- modules/Capture.lua's roster row through core/BetterWho.lua's dispatcher. A stood-down addon
-- records nothing.

NS.Groups = NS.Groups or {}
local Groups = NS.Groups

Groups.SYNC_DELAY = 1   -- seconds: a burst of GROUP_ROSTER_UPDATE becomes one pass

--- The clock an entry is stamped with (seconds). A field so the suites can hold it still.
--- @return number
function Groups.now() return time() end

local open = {}        -- key -> true: the members this session holds open
local reconciled = false   -- whether this session's first pass has met the saved open entries

--- The session's count for the diagnostics report: { open (members held open now) }.
--- @return table
function Groups.Counters()
    local n = 0
    for _ in pairs(open) do n = n + 1 end
    return { open = n }
end

--- Forget the session's open set, as a new session starts with none (the stand-down, the suites).
--- The saved entries are untouched; the next pass reconciles them.
function Groups.Reset()
    open, reconciled = {}, false
end

-- Where the player is now: the zone, and the instance and its difficulty when inside one.
local function place()
    local zone, sub = NS.Compat.ZoneText()
    local instance, difficulty = NS.Compat.InstanceInfo()
    return { zone = zone, sub = sub, instance = instance, difficulty = difficulty }
end

-- Open or keep each member's entry: answers the keys here now, and whether a loading member with no
-- GUID holds every close.
local function rosterPass(Store, t)
    local here, current, held = nil, {}, false
    for _, unit in ipairs(NS.Compat.GroupUnits()) do
        local u = NS.Compat.UnitPlayer(unit)
        if u then
            here = here or place()
            local key = Store.OpenGroup(u, t, here)
            if key then current[key] = true end
        else
            -- still loading: keep the entry their GUID names; with no GUID, hold every close
            local loading, guid = NS.Compat.UnitLoading(unit)
            local key = guid and Store.KeyForGUID(guid)
            if key then current[key] = true elseif loading and not guid then held = true end
        end
    end
    return current, held
end

-- A session's first pass: close the saved open entries of members not here.
local function reconcile(Store, current)
    if reconciled then return end
    reconciled = true
    for _, key in ipairs(Store.OpenGroups()) do
        if not current[key] and not open[key] then Store.CloseGroup(key) end
    end
end

-- One debug line for a pass over the group that saw someone come or go, or that could not tell (`why`).
local function trace(before, now, why)
    if not NS.State.debug then return end
    if why then return NS.DebugChanged("Groups.pass", "Groups", "%s", why) end
    local n, joined, left = 0, 0, 0
    for key in pairs(now) do
        n = n + 1
        if not before[key] then joined = joined + 1 end
    end
    for key in pairs(before) do
        if not now[key] then left = left + 1 end
    end
    if joined + left > 0 then NS.Debug("Groups", "%s with you: %s joined, %s left", n, joined, left) end
end

--- One roster pass: open an entry for each member not already open, close each one who left (all of
--- them when the player is alone), and on a session's first pass close the saved open entries of
--- members no longer here at their stamp. Answers false for a stood-down addon, else true.
--- @return boolean
function Groups.Sync()
    if NS.IsStoodDown() then return false end
    local Store, t = NS.Store, Groups.now()
    local current, held = rosterPass(Store, t)
    -- in a group whose roster the client has not loaded yet (login, a zone change): no member
    -- answered, so nobody is closed; the roster event that follows makes the real pass
    if next(current) == nil and NS.Compat.IsInGroup() then
        trace(nil, nil, "the client has not loaded the group yet, nobody is closed")
        return true
    end
    if held then
        for key in pairs(open) do current[key] = true end
        open = current
        trace(nil, nil, "a member still loads, nobody is closed")
        return true
    end
    reconcile(Store, current)
    for key in pairs(open) do
        if not current[key] then Store.CloseGroup(key, t) end
    end
    trace(open, current)
    open = current
    NS.bus:SendMessage(NS.MSG.GROUP_SYNCED)
    return true
end

--- The keys of the members in the group at the last full pass, as a set of the caller's own.
--- @return table<string, boolean>
function Groups.Open()
    local out = {}
    for key in pairs(open) do out[key] = true end
    return out
end

--- The group entries with `key`, newest first, each a copy: { start, stop (nil while open), where
--- (the instance, else the zone), zone, sub (the sub-zone of `where`), instance, difficulty }. Entries
--- from before places were kept lack `sub`. Empty for a person never grouped with.
--- @param key string
--- @return table[]
function Groups.For(key)
    local out = {}
    local p = NS.Store.Person(key)
    local list = p and p.groups
    if not list then return out end
    for i = #list, 1, -1 do
        local g = list[i]
        out[#out + 1] = { start = g.start, stop = g.stop, where = g.instance or g.zone, zone = g.zone,
            sub = g.sub, instance = g.instance, difficulty = g.difficulty }
    end
    return out
end

--- How many times the player grouped with `key`, and when last: the newest entry's end, or now while
--- it is open. 0 and nil for a person never grouped with.
--- @param key string
--- @return number n, number|nil lastT
function Groups.Count(key)
    local p = NS.Store.Person(key)
    local list = p and p.groups
    if not list or #list == 0 then return 0, nil end
    local g = list[#list]
    if g.stop == nil then return #list, Groups.now() end
    return #list, g.stop
end

-- ── the events (NS.FEATURE_EVENTS rows; methods of NS.addon) ─────────────────────────────────

local addon = NS.addon
local syncTimer

addon.OnGroupsRoster = function()
    if syncTimer or NS.IsStoodDown() then return end
    syncTimer = addon:ScheduleTimer(function()
        syncTimer = nil
        Groups.Sync()
    end, Groups.SYNC_DELAY)
end

addon.OnGroupsWorld = function()
    if not Groups.Sync() then return end
    local instance, difficulty = NS.Compat.InstanceInfo()
    local zone, sub = NS.Compat.ZoneText()
    NS.Debug("Groups", "now in %s", instance or zone)
    if not instance then return end
    for key in pairs(open) do NS.Store.GroupPlace(key, instance, difficulty, sub) end
end

addon.OnGroupsLogout = function()
    NS.Store.StampGroups(Groups.now())
end

local EV = NS.FEATURE_EVENTS
EV[#EV + 1] = { "GROUP_ROSTER_UPDATE", "OnGroupsRoster" }
EV[#EV + 1] = { "PLAYER_ENTERING_WORLD", "OnGroupsWorld" }
EV[#EV + 1] = { "PLAYER_LOGOUT", "OnGroupsLogout" }

-- The stand-down stamps the open entries and forgets the session's set (the addon stops watching);
-- the stand-up's pass, a second later (and at login, through OnEnable), reconciles them.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    NS.Store.StampGroups(Groups.now())
    Groups.Reset()
    syncTimer = nil
end
NS.STAND_UP[#NS.STAND_UP + 1] = function() addon.OnGroupsRoster() end
