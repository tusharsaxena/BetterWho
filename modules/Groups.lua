local _, NS = ...
-- modules/Groups.lua — NS.Groups, Better Who's own record of the groups the player shared with
-- other players and the loot those players received while grouped (spec §6.6). It feeds the card's
-- *Grouped N×* tag and its Interactions; no other addon is read (Loot History records only the
-- player's own loot, and neither it nor Drop Watcher has a read API for this, spec §13.1).
--
-- THE ENTRIES. A roster pass (Groups.Sync) opens an entry for each member not already open and
-- closes the entry of each member who left; leaving the group closes them all. One entry is one
-- continuous membership: { start, stop, zone, sub, instance, difficulty, loot }. `zone` and `sub`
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
-- THE LOOT. While a member is open, CHAT_MSG_LOOT lines naming them add the item to their entry
-- (Store.GroupLoot, first LOOT_CAP items) with the player's zone and sub-zone. The lines are read with patterns built from the client's
-- own LOOT_ITEM* GlobalStrings, so any client language reads its own: the self forms first (the
-- player's own loot is never recorded), each *_MULTIPLE form before its single twin (the single
-- form's capture would swallow the "x2"). The looter is the captured name (a player hyperlink and
-- color codes stripped) keyed through Store.Key, else the event's GUID through Store.KeyForGUID,
-- and only an open member is recorded. A secret line or GUID is skipped. Alone, a line costs one
-- table test.
--
-- THE EDGE. GROUP_ROSTER_UPDATE (a second after a burst settles), PLAYER_ENTERING_WORLD (a pass, then
-- the instance), CHAT_MSG_LOOT and PLAYER_LOGOUT are NS.FEATURE_EVENTS rows, shared with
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
local counters = { lines = 0, loot = 0 }   -- loot lines read while grouped, items recorded

--- The session's counts for the diagnostics report: { open (members held open now), lines (loot
--- lines read while grouped), loot (items recorded) }.
--- @return table
function Groups.Counters()
    local n = 0
    for _ in pairs(open) do n = n + 1 end
    return { open = n, lines = counters.lines, loot = counters.loot }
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
    if next(current) == nil and NS.Compat.IsInGroup() then return true end
    if held then
        for key in pairs(open) do current[key] = true end
        open = current
        return true
    end
    reconcile(Store, current)
    for key in pairs(open) do
        if not current[key] then Store.CloseGroup(key, t) end
    end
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
--- (the instance, else the zone), zone, sub (the sub-zone of `where`), instance, difficulty, loot =
--- {{t, itemLink, zone, sub}} }. Entries from before places were kept lack `sub` and the loot's places. Empty
--- for a person never grouped with.
--- @param key string
--- @return table[]
function Groups.For(key)
    local out = {}
    local p = NS.Store.Person(key)
    local list = p and p.groups
    if not list then return out end
    for i = #list, 1, -1 do
        local g = list[i]
        local loot = {}
        for j, l in ipairs(g.loot or {}) do loot[j] = { l[1], l[2], l[3], l[4] } end
        out[#out + 1] = { start = g.start, stop = g.stop, where = g.instance or g.zone, zone = g.zone,
            sub = g.sub, instance = g.instance, difficulty = g.difficulty, loot = loot }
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

-- ── the loot lines ───────────────────────────────────────────────────────────────────────────

-- In match order: the player's own forms (read, then ignored), then other members', each
-- *_MULTIPLE before its single twin.
local SHAPES = {
    { "LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE", true }, { "LOOT_ITEM_PUSHED_SELF_MULTIPLE", true },
    { "LOOT_ITEM_SELF_MULTIPLE", true }, { "LOOT_ITEM_BONUS_ROLL_SELF", true },
    { "LOOT_ITEM_PUSHED_SELF", true }, { "LOOT_ITEM_SELF", true },
    { "LOOT_ITEM_BONUS_ROLL_MULTIPLE" }, { "LOOT_ITEM_PUSHED_MULTIPLE" }, { "LOOT_ITEM_MULTIPLE" },
    { "LOOT_ITEM_BONUS_ROLL" }, { "LOOT_ITEM_PUSHED" }, { "LOOT_ITEM" },
}

-- A printf GlobalString as an anchored Lua pattern, and the capture slot of the name and the link.
-- A positional marker (%2$s, a reordering locale) says which argument each capture holds.
local function compile(fmt, isSelf)
    local plain = fmt:gsub("%%%d+%$", "%%")
    plain = plain:gsub("%%s", "\1"):gsub("%%d", "\2")
    plain = plain:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
    plain = plain:gsub("\1", "(.+)"):gsub("\2", "%%d+")
    -- the arguments a line carries: self lines (link[, qty]), others' (name, link[, qty]); only the
    -- strings are captured, in the order the line writes them
    local nameArg, linkArg = isSelf and 0 or 1, isSelf and 1 or 2
    local slots = { name = (not isSelf) and 1 or nil, link = isSelf and 1 or 2 }
    if fmt:find("%%%d+%$") then
        local n = 0
        slots = {}
        for pos, conv in fmt:gmatch("%%(%d+)%$([sd])") do
            if conv == "s" then
                n = n + 1
                pos = tonumber(pos)
                if pos == nameArg then slots.name = n elseif pos == linkArg then slots.link = n end
            end
        end
    end
    return { pattern = "^" .. plain .. "$", isSelf = isSelf, slots = slots }
end

local compiled, sources

local function usable(v)
    if NS.Compat.IsSecret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end

local function rebuild()
    compiled, sources = {}, {}
    for i, shape in ipairs(SHAPES) do
        local raw = NS.Compat.GlobalString(shape[1])
        sources[i] = raw
        local fmt = usable(raw)
        if fmt then compiled[#compiled + 1] = compile(fmt, shape[2] == true) end
    end
end

-- Whether every GlobalString is still the exact one the patterns were built from (another addon
-- may rewrite them at run time).
local function fresh()
    if not sources then return false end
    for i, shape in ipairs(SHAPES) do
        if not rawequal(sources[i], NS.Compat.GlobalString(shape[1])) then return false end
    end
    return true
end

-- A captured name without a player hyperlink, color codes or surrounding space; nil when empty.
local function cleanName(s)
    if not s then return nil end
    s = s:gsub("|Hplayer:[^|]*|h%[?([^%]|]*)%]?|h", "%1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    s = s:match("^%s*(.-)%s*$")
    if s == "" then return nil end
    return s
end

--- Read one loot line: the looter's name as the line gives it and the item link, or nil when the line
--- is secret, is no loot line, is the player's own ("You receive loot: ..."), or carries no item.
--- @param text any
--- @return string|nil name, string|nil link
function Groups.ParseLoot(text)
    if NS.Compat.IsSecret(text) or type(text) ~= "string" or text == "" then return nil end
    if not fresh() then rebuild() end
    for _, e in ipairs(compiled) do
        local c1, c2 = text:match(e.pattern)
        if c1 then
            if e.isSelf then return nil end
            local s = e.slots
            local link = s.link == 1 and c1 or c2
            if not (link and link:find("|Hitem:", 1, true)) then return nil end
            return cleanName(s.name == 1 and c1 or c2), link
        end
    end
    return nil
end

-- The open member a loot line names: its name keyed, else its GUID.
local function looterKey(name, guid)
    local key = name and NS.Store.Key(name)
    if key and open[key] then return key end
    if type(guid) == "string" and not NS.Compat.IsSecret(guid) then
        key = NS.Store.KeyForGUID(guid)
        if key and open[key] then return key end
    end
    return nil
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
    if not instance then return end
    local _, sub = NS.Compat.ZoneText()
    for key in pairs(open) do NS.Store.GroupPlace(key, instance, difficulty, sub) end
end

-- CHAT_MSG_LOOT: text, playerName, languageName, channelName, playerName2, specialFlags,
-- zoneChannelID, channelIndex, channelBaseName, languageID, lineID, guid.
addon.OnGroupsLoot = function(_, _, text, ...)
    if next(open) == nil or NS.IsStoodDown() then return end
    counters.lines = counters.lines + 1
    local name, link = Groups.ParseLoot(text)
    if not link then return end
    local key = looterKey(name, (select(11, ...)))
    if not key then return end
    local zone, sub = NS.Compat.ZoneText()
    if NS.Store.GroupLoot(key, Groups.now(), link, zone, sub) then counters.loot = counters.loot + 1 end
end

addon.OnGroupsLogout = function()
    NS.Store.StampGroups(Groups.now())
end

local EV = NS.FEATURE_EVENTS
EV[#EV + 1] = { "GROUP_ROSTER_UPDATE", "OnGroupsRoster" }
EV[#EV + 1] = { "PLAYER_ENTERING_WORLD", "OnGroupsWorld" }
EV[#EV + 1] = { "CHAT_MSG_LOOT", "OnGroupsLoot" }
EV[#EV + 1] = { "PLAYER_LOGOUT", "OnGroupsLogout" }

-- The stand-down stamps the open entries and forgets the session's set (the addon stops watching);
-- the stand-up's pass, a second later (and at login, through OnEnable), reconciles them.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    NS.Store.StampGroups(Groups.now())
    Groups.Reset()
    syncTimer = nil
end
NS.STAND_UP[#NS.STAND_UP + 1] = function() addon.OnGroupsRoster() end
