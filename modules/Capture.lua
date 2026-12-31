local _, NS = ...
-- modules/Capture.lua — NS.Capture, the sighting sources (spec §6.1, §6.4): every game event that
-- shows Better Who another player, turned into one NS.Store.Record call. Nothing here keeps data;
-- the store owns it.
--
-- THE SOURCES. NAME_PLATE_UNIT_ADDED (players only), PLAYER_TARGET_CHANGED, UPDATE_MOUSEOVER_UNIT,
-- GROUP_ROSTER_UPDATE (each member, one pass a second after a burst settles) and INSPECT_READY (the
-- unit holding the inspected GUID) arrive through NS.FEATURE_EVENTS; WHO_LIST_UPDATE belongs to the
-- /who runner, which hands each row to Capture.FromWho, and each member online of a guild list searched the same way. Everywhere, instances included (owner).
-- A unit source records the player's zone and sub-zone, so a unit out of sight (a group member in
-- another zone) is skipped rather than placed where the player stands.
--
-- WHAT A UNIT SHOWS goes with its sighting: the title, the guild rank and the faction from every unit
-- source, the Mythic+ rating from the target, the group and an inspect alone (RATED: the client builds a
-- table of every run for each question). A /who row has none of them, so it changes none.
--
-- SECRETS. core/Compat.lua answers each field plain or nil (UnitPlayer, ZoneText, WhoInfo): a secret
-- field is skipped and the rest stored; a secret name or GUID skips the whole sighting (spec §6.1).
--
-- WHERE CAPTURE IS OFF (spec §6.4): `capture.who` gates /who rows, `capture.world` every unit
-- source, `capture.cities` the capital cities (defaults/Capitals.lua, per client) and
-- `capture.zones` the never-record list, which rules every source and the contacts (modules/Contacts.lua); an inspect
-- by hand of a stranger there is shown and not kept (modules/Inspect.lua), and groups with you are kept. In a capital "lookups", the default,
-- drops every unit source: walking through a capital, the mouse passing over its crowd, is not meeting everyone in it
-- (the owner's ruling of 2026-12-27). "skipPlates" drops the nameplates alone, "all" none. Whatever `capture.cities` says, a /who row and what the player asks for by hand (`byHand`: the Better Who menu entry,
-- its key, an inspect) are recorded there. An excluded sighting stores nothing, not even last seen.
-- The zone tested is the sighting's: the player's for a unit, the row's for /who.
--
-- YOUR OWN SIDE ONLY (the owner's ruling of 2026-12-27). A player of the other faction is recorded from no source,
-- by hand neither, unless they are in the player's group (Retail groups both). A side the client does not say, a
-- neutral one or the player's own not chosen yet leaves nobody out. /who lists the own faction only.
--
-- A NAMEPLATE THAT STAYS UP is reported once, as it appears. When it came and went goes to the store too
-- (Store.PlateUp, Store.PlateDown), so someone standing by all along is one encounter (modules/StoreEncounter.lua),
-- also where a nameplate is no sighting.
--
-- O(1) PER EVENT (spec §1 anti-goal "Costing frames"): a handler reads one unit, the zone, two hash
-- lookups for the exclusions and makes one Store.Record call; nothing walks the store. The counters
-- (Capture.Counters) are for the diagnostics report and tests/test_capture.lua's capture_handler_o1.
--
-- THE PRUNE. Every stand-up arms the retention prune (NS.Store.Prune) a few seconds later and runs it
-- one slice a frame until it is done (spec §6.5); the stand-down's CancelAllTimers stops it, and the
-- next stand-up resumes it. In combat no slice runs, the first or a later one: it looks again every
-- PRUNE_COMBAT_WAIT seconds and goes on where it was (performance-§14). A stood-down addon records nothing and arms nothing.

NS.Capture = NS.Capture or {}
local Capture = NS.Capture

Capture.GROUP_DELAY = 1    -- seconds: a burst of GROUP_ROSTER_UPDATE becomes one pass
Capture.PRUNE_DELAY = 10   -- seconds after a stand-up before the first prune slice
Capture.PRUNE_MS    = 4    -- one prune slice's budget, inside the 16 ms frame
Capture.PRUNE_STEP  = 0    -- seconds between slices (AceTimer floors it at a frame)
Capture.PRUNE_COMBAT_WAIT = 5   -- seconds between two looks while combat holds it

--- The clock a sighting is stamped with (seconds). A field so the suites can hold it still.
--- @return number
function Capture.now() return time() end

local counters = { seen = 0, new = 0, deduped = 0, skipped = 0, excluded = 0, otherside = 0, off = 0 }

--- A copy of the capture counters since load (or the last reset): `seen` handler calls, and one
--- count per outcome (new, deduped, skipped, excluded, otherside, off).
--- @return table
function Capture.Counters()
    local out = {}
    for k, v in pairs(counters) do out[k] = v end
    return out
end

--- Zero the counters.
function Capture.ResetCounters()
    for k in pairs(counters) do counters[k] = 0 end
end

-- What the debug trace says of a player left out, by outcome.
local LEFT_OUT = {
    off = "recording is off", otherside = "the other faction",
    skipped = "no other player there, or their name cannot be read", excluded = "nobody is recorded in this zone",
}
-- The change gate's keys. A target and an inspect are named, so each has one line that follows them; the crowds
-- (nameplates, the mouse, a group, /who) say a reason when it is another than last time, and never name anyone.
local NAMED = { target = "Capture.target", inspect = "Capture.inspect" }
local KEYS = {}
for _, source in ipairs({ "nameplate", "mouseover", "group", "who" }) do
    KEYS[source] = {}
    for result in pairs(LEFT_OUT) do KEYS[source][result] = "Capture." .. source .. "." .. result end
end

local function traceNamed(result, source, name, zone)
    local why = LEFT_OUT[result]
    if not why then
        NS.DebugChanged(NAMED[source], "Capture", "%s %s %s", source, name, result == "new" and "recorded" or "seen here lately")
    elseif name then
        NS.DebugChanged(NAMED[source], "Capture", zone and "%s %s not recorded: %s (%s)" or "%s %s not recorded: %s", source, name, why, zone)
    else
        NS.DebugChanged(NAMED[source], "Capture", "%s not recorded: %s", source, why)
    end
end

-- Count `result` and answer it; the trace says it of `name` where one is given, in `zone` for a zone left out.
local function outcome(result, source, name, zone)
    counters[result] = (counters[result] or 0) + 1
    if NAMED[source] then
        traceNamed(result, source, name, zone)
    elseif LEFT_OUT[result] then
        NS.DebugChanged(KEYS[source][result], "Capture", zone and "%s not recorded: %s (%s)" or "%s not recorded: %s", source,
            LEFT_OUT[result], zone)
    end
    return result
end

-- ── settings ─────────────────────────────────────────────────────────────────────────────────

local function setting(key)
    local p = NS.db and NS.db.profile
    local cap = p and p.capture
    local v = cap and cap[key]
    if v == nil then v = NS.defaults.profile.capture[key] end
    return v
end

-- ── exclusions ───────────────────────────────────────────────────────────────────────────────

-- A zone name as the exclusion sets key it: trimmed, spaces squeezed, lower case.
local function norm(zone)
    if type(zone) ~= "string" or NS.Compat.IsSecret(zone) then return nil end
    zone = zone:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""):lower()
    if zone == "" then return nil end
    return zone
end

local function toSet(list)
    local set = {}
    for _, name in ipairs(type(list) == "table" and list or {}) do
        local k = norm(name)
        if k then set[k] = true end
    end
    return set
end

local capitalSet   -- this client's capitals, built once at first use (clients-§5)
local function capitals()
    if not capitalSet then
        local lists = NS.CAPITALS or {}
        capitalSet = toSet(lists[NS.Compat.ClientKey() == "forever" and "forever" or "retail"])
    end
    return capitalSet
end

-- The never-record list as a set, rebuilt only when the stored list is another table or another
-- length (a settings write through NS.SetByPath stores a fresh copy), so a handler does one compare.
local zoneSet, zoneList, zoneCount = {}, nil, -1
local function neverZones()
    local list = setting("zones")
    local n = type(list) == "table" and #list or 0
    if list ~= zoneList or n ~= zoneCount then
        zoneSet, zoneList, zoneCount = toSet(list), list, n
    end
    return zoneSet
end

--- Whether `zone` is one of this client's capital cities (defaults/Capitals.lua), whatever its case and
--- spacing.
--- @param zone string|nil
--- @return boolean
function Capture.IsCapital(zone)
    local k = norm(zone)
    return k ~= nil and capitals()[k] == true
end

--- Whether a sighting in `zone` from `source` is not recorded (spec §6.4): a zone on the *Never record in
--- these zones* list, or a capital city by *In capital cities* (WHERE CAPTURE IS OFF). Case and spacing do not
--- matter; nil or a secret zone is never excluded.
--- @param zone string|nil
--- @param source string
--- @param byHand boolean|nil the player asked for this one
--- @return boolean
function Capture.IsExcludedFor(zone, source, byHand)
    local k = norm(zone)
    if not k then return false end
    if neverZones()[k] then return true end
    if byHand or source == "who" or not capitals()[k] then return false end
    local choice = setting("cities")
    return choice == "lookups" or (source == "nameplate" and choice ~= "all")
end

local SIDE = { Alliance = "Horde", Horde = "Alliance" }

local function isOther(faction)
    local other = faction and SIDE[faction]
    return other ~= nil and NS.Compat.UnitFaction("player") == other
end

--- Whether `unit`, of `faction`, is left out as a player of the other side (YOUR OWN SIDE ONLY).
--- @param unit string
--- @param faction string|nil
--- @return boolean
function Capture.IsOtherSide(unit, faction)
    return isOther(faction) and not NS.Compat.UnitInGroup(unit)
end

--- The same of a player with no unit at hand, `who` = { name, guid?, faction? }: one whose side is not given is
--- looked for among the units in sight.
--- @param who table
--- @return boolean
function Capture.IsOtherSidePlayer(who)
    if who.faction then return isOther(who.faction) and not NS.Compat.GUIDInGroup(who.guid) end
    local unit = NS.Inspect.UnitNamed(who.name)
    return unit ~= nil and Capture.IsOtherSide(unit, NS.Compat.UnitFaction(unit))
end

-- ── the sources ──────────────────────────────────────────────────────────────────────────────

--- Record one /who row (Compat.WhoInfo's shape: name, realm, guild, level, race, classToken, zone,
--- sex). Called by the /who runner for each row. Answers the outcome: Store.Record's "new" or
--- "deduped", else "skipped" (no row or name, or the player's own), "excluded" or "off" (the who switch, a stood-down addon).
--- @param info table
--- @return string
function Capture.FromWho(info)
    counters.seen = counters.seen + 1
    if NS.IsStoodDown() or setting("who") == false then return outcome("off", "who") end
    if type(info) ~= "table" or info.name == nil then return outcome("skipped", "who") end
    -- the player's own row: modules/Self.lua alone writes that character
    if NS.Self.Is(NS.Store.Key(info.name, info.realm)) then
        counters.skipped = counters.skipped + 1
        NS.DebugChanged("Capture.who.self", "Capture", "who not recorded: your own character")
        return "skipped"
    end
    if Capture.IsExcludedFor(info.zone, "who") then return outcome("excluded", "who") end
    return outcome(NS.Store.Record{
        name = info.name, realm = info.realm, level = info.level, guild = info.guild, race = info.race,
        class = info.classToken, sex = info.sex, zone = info.zone, source = "who", t = Capture.now(),
        by = NS.Compat.CharacterKey(),
    }, "who")
end

local lastZone   -- the player's zone as the last unit in sight was read

--- The player's zone as the last unit in sight was read. The nearby inspect hears the same event right after and
--- asks this, so a crowd's events read the zone once.
--- @return string|nil
function Capture.LastZone() return lastZone end

local lastOther   -- the GUID of the last unit in sight, if it was left out as the other side's

--- Whether `guid` is the last unit in sight's and was left out as the other side's: for the nearby inspect too, so a
--- crowd's events ask for each side once.
--- @param guid string
--- @return boolean
function Capture.WasOtherSide(guid) return guid == lastOther end

-- The sources whose units are asked for a Mythic+ rating.
local RATED = { target = true, group = true, inspect = true }

--- Record the player `unit` shows, from `source` (nameplate, target, mouseover, group, inspect), in
--- the player's zone and sub-zone. `byHand` says the player asked for it (IsExcludedFor). Answers the outcome as FromWho does; "skipped" for no unit, a
--- non-player, the player themself, a secret name or GUID, or a unit out of sight; "otherside" for the other faction.
--- @param unit string
--- @param source string
--- @param byHand boolean|nil
--- @return string
function Capture.FromUnit(unit, source, byHand)
    counters.seen = counters.seen + 1
    if NS.IsStoodDown() or setting("world") == false then return outcome("off", source) end
    local u = NS.Compat.UnitPlayer(unit)
    if not (u and u.visible) then return outcome("skipped", source) end
    lastOther = Capture.IsOtherSide(unit, u.faction) and u.guid or nil
    if lastOther then return outcome("otherside", source, u.name) end
    local t = Capture.now()
    if source == "nameplate" then NS.Store.PlateUp(unit, u.guid, t) end
    local zone, subzone = NS.Compat.ZoneText()
    lastZone = zone
    if Capture.IsExcludedFor(zone, source, byHand) then return outcome("excluded", source, u.name, zone) end
    return outcome(NS.Store.Record{
        name = u.name, realm = u.realm, guid = u.guid, level = u.level, guild = u.guild, race = u.race,
        class = u.class, sex = u.sex, title = u.title, guildRank = u.guildRank, faction = u.faction,
        mplus = RATED[source] and NS.Compat.MythicPlusRating(unit) or nil,
        zone = zone, subzone = subzone, source = source, t = t, by = NS.Compat.CharacterKey(),
    }, source, u.name)
end

--- One pass over the group's members (source "group").
function Capture.ScanGroup()
    local units, new, deduped = NS.Compat.GroupUnits(), counters.new, counters.deduped
    for _, unit in ipairs(units) do Capture.FromUnit(unit, "group") end
    if #units == 0 then return end
    NS.DebugChanged("Capture.group", "Capture", "group of %s others: %s recorded, %s seen here lately", #units,
        counters.new - new, counters.deduped - deduped)
end

-- The unit holding `guid` among the ones an inspect starts from: target, focus, mouseover, the group.
local function unitForGUID(guid)
    for _, unit in ipairs({ "target", "focus", "mouseover" }) do
        if NS.Compat.UnitGUID(unit) == guid then return unit end
    end
    for _, unit in ipairs(NS.Compat.GroupUnits()) do
        if NS.Compat.UnitGUID(unit) == guid then return unit end
    end
    return nil
end

-- ── the events (NS.FEATURE_EVENTS rows; methods of NS.addon, called as addon[method](addon, event, ...)) ──

local addon = NS.addon
local groupTimer, pruneTimer

addon.OnCaptureNameplate = function(_, _, unit) Capture.FromUnit(unit, "nameplate") end
addon.OnCapturePlateGone = function(_, _, unit)
    if NS.IsStoodDown() or type(unit) ~= "string" or NS.Compat.IsSecret(unit) then return end
    NS.Store.PlateDown(unit, Capture.now())
end
addon.OnCaptureLogout = function() NS.Store.PlatesNear(Capture.now()) end
addon.OnCaptureTarget = function() Capture.FromUnit("target", "target") end
addon.OnCaptureMouseover = function() Capture.FromUnit("mouseover", "mouseover") end

addon.OnCaptureRoster = function()
    if groupTimer or NS.IsStoodDown() then return end
    groupTimer = addon:ScheduleTimer(function()
        groupTimer = nil
        Capture.ScanGroup()
    end, Capture.GROUP_DELAY)
end

addon.OnCaptureInspect = function(_, _, guid)
    if NS.IsStoodDown() or type(guid) ~= "string" or NS.Compat.IsSecret(guid) then return end
    local unit = unitForGUID(guid)
    if unit then Capture.FromUnit(unit, "inspect", NS.Inspect.ByHand(guid)) end
end

local function pruneStep()
    pruneTimer = nil
    if NS.IsStoodDown() then return end
    if NS.Compat.InCombatLockdown() then
        pruneTimer = addon:ScheduleTimer(pruneStep, Capture.PRUNE_COMBAT_WAIT)
        return
    end
    if not NS.Store.Prune(Capture.now(), Capture.PRUNE_MS) then
        pruneTimer = addon:ScheduleTimer(pruneStep, Capture.PRUNE_STEP)
    end
end

--- Arm the retention prune `delay` seconds from now (default Capture.PRUNE_DELAY), unless one is
--- already armed. It runs a slice a frame until NS.Store.Prune answers done, waiting out combat.
--- @param delay number|nil
function Capture.SchedulePrune(delay)
    if pruneTimer or NS.IsStoodDown() then return end
    pruneTimer = addon:ScheduleTimer(pruneStep, delay or Capture.PRUNE_DELAY)
end

local EV = NS.FEATURE_EVENTS
EV[#EV + 1] = { "NAME_PLATE_UNIT_ADDED", "OnCaptureNameplate" }
EV[#EV + 1] = { "NAME_PLATE_UNIT_REMOVED", "OnCapturePlateGone" }
EV[#EV + 1] = { "PLAYER_LOGOUT", "OnCaptureLogout" }
EV[#EV + 1] = { "PLAYER_TARGET_CHANGED", "OnCaptureTarget" }
EV[#EV + 1] = { "UPDATE_MOUSEOVER_UNIT", "OnCaptureMouseover" }
EV[#EV + 1] = { "GROUP_ROSTER_UPDATE", "OnCaptureRoster" }
EV[#EV + 1] = { "INSPECT_READY", "OnCaptureInspect" }

-- The stand-down cancels every timer after its steps run (core/BetterWho.lua), so the handles only
-- need forgetting; the stand-up arms the prune again (and at login, through OnEnable).
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() groupTimer, pruneTimer = nil, nil end
NS.STAND_UP[#NS.STAND_UP + 1] = function() Capture.SchedulePrune() end
