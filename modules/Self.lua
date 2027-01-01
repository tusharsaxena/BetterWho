local _, NS = ...
-- modules/Self.lua: NS.Self, the player's own character in the history. It is stored as an inspected player is, through
-- the same writers (Store.SetInspect, Store.SetStatistics, Store.Record), so the cards, the lists and the unit tooltip
-- show it like anyone's. The reads are the client's own of the character: no inspect is sent and no switch of the
-- automatic inspects rules them.
--
-- WHEN. After login and each loading screen, and as gear (an enchant too), talents, level, guild, title, professions or the PvP rank
-- change, or a boss dies, and each time the character's own card opens (modules/Card.lua, modules/Popup.lua). DELAY seconds after the first event, and SPACING seconds after the last read at least, so a
-- burst is one read. Not in a fight, which it waits out, nor in test mode or a simulation, whose answers are not real.
--
-- THE READ is a job: the gear and the figures at once, again for items the client has not loaded, then a frame's share of
-- the talents and of the statistics at a time. Something that changes meanwhile starts another one after it. No item in any
-- slot and no item level is a character that wears nothing, and no point in any tree one that spent none.
--
-- NO GUILD is believed only once the client still says so NS.StoreKeep.LOOK seconds after a login, a loading screen or a
-- change of guild: it can say so before it knows (modules/StoreKeep.lua). Until then the read waits.
--
-- A SIGHTING puts the character on the History tab, which lists sightings. One a day, and one when the level or the guild
-- is another: more would make you the player you meet most. None in a zone never recorded, where the level and the
-- guild are kept all the same. A /who row of yours is not recorded (modules/Capture.lua).
--
-- FORGOTTEN by the player, the character stays out until the next login, a Rescan, or its own card is opened again.
--
-- NOT IN A PARTY SUMMARY: modules/PartyRun.lua leaves it out, as the recruiting list (modules/Guilds.lua) does
-- all the player's characters.
--
-- THE TRACE has a line when a read ends, waits or is refused (`say`), and one when a zone keeps no sighting: each only
-- when it is another than last time, so events that find the same add nothing.
--
-- LOAD ORDER. LOAD-BEARING: after core/BetterWho.lua (NS.addon, NS.FEATURE_EVENTS, NS.STAND_UP, NS.STAND_DOWN), read at
-- FILE SCOPE; everything else is reached at CALL time.

NS.Self = NS.Self or {}
local Self = NS.Self

local TAG = "Inspect"
local DAY = 86400

Self.DELAY = 2      -- seconds from an event to the read
Self.SPACING = 10   -- seconds between two reads
Self.HOLD = 5       -- seconds between two looks while test mode or a simulation holds it
Self.STEP = 40      -- statistics read a frame

local addon = NS.addon
local timer, job, lastAt         -- what comes next; the read in progress; when the last one began
local waiting, forgotten = false, false   -- for a fight to end; until the next login
local unsure = false                      -- NO GUILD

--- The key of the character being played, or nil while its name cannot be read.
--- @return string|nil
function Self.Key() return NS.Store.Key(NS.Compat.UnitCharacterName("player")) end

--- Whether `key` is the character being played.
--- @param key string|nil
--- @return boolean
function Self.Is(key) return key ~= nil and key == Self.Key() end

local function cancel()
    if timer then addon:CancelTimer(timer) end
    timer = nil
end

local function after(delay, fn)
    cancel()
    timer = addon:ScheduleTimer(function()
        timer = nil
        fn()
    end, delay)
end

-- THE TRACE's line of a read.
local function say(words, ...) NS.DebugChanged("Self.read", TAG, words, ...) end

local NO_NAME = "your own character not read: its name cannot be read yet"

local begin

--- Ask for a read (WHEN).
function Self.Ask()
    if NS.IsStoodDown() then return end
    if forgotten then return say("your own character not read: forgotten until the next login") end
    if job then job.again = true return end
    if timer or waiting then return end
    local wait = lastAt and lastAt + Self.SPACING - NS.Inspect.now() or 0
    after(math.max(Self.DELAY, wait), begin)
end

-- The read is over, or cannot go on.
local function finish()
    local again = job and job.again
    job = nil
    if again then Self.Ask() end
end

-- Whether something holds the reads now; it is asked for again by itself.
local function held()
    if NS.Compat.InCombatLockdown() then
        job, waiting = nil, true
        say("your own character waits: in combat")
        return true
    end
    if NS.IsTestMode() or (NS.Sim and NS.Sim:IsActive()) then
        job = nil
        after(Self.HOLD, begin)
        say("your own character waits: test mode or a simulation")
        return true
    end
    return false
end

-- Whether the character `who` needs a sighting now (A SIGHTING).
local function wantsSighting(who, t)
    local key = NS.Store.Key(who.name, who.realm)
    local p, last = NS.Store.Person(key), NS.Store.Sightings(key)()
    if not (p and last) or t - last.t >= DAY then return true end
    return (who.level ~= nil and who.level ~= p.level) or (who.guild ~= nil and who.guild ~= p.guild)
end

local function sight(who, t)
    local zone, subzone = NS.Compat.ZoneText()
    if NS.Capture.IsExcludedFor(zone, "inspect", true) then
        NS.DebugChanged("Self.sighting", TAG, "your own character: no sighting, nobody is recorded in this zone (%s)", zone)
        return NS.Store.Learn(who, t)
    end
    if not wantsSighting(who, t) then return end
    local s = { zone = zone, subzone = subzone, source = "inspect", t = t, by = NS.Compat.CharacterKey() }
    for k, v in pairs(who) do s[k] = v end
    NS.Store.Record(s)
end

-- The loadout string to store: the read's, else, with points placed and not applied yet, the one known before, which is
-- still the build.
local function loadout(jb)
    if jb.talents or jb.trees then return jb.talents end
    local _, last = NS.Store.LastInspect(jb.guid)
    return last and last.spec == jb.spec and last.talents or nil
end

local function store(jb, who)
    local rd = jb.rd
    NS.Store.SetInspect(who, { t = jb.t, ilvl = NS.Compat.PlayerItemLevel(), items = rd.items, slots = rd.slots, ids = rd.ids,
        spec = jb.spec, talents = loadout(jb), trees = jb.trees, ranks = jb.ranks, pvp = jb.pvp,
        bare = jb.bare, unspent = jb.unspent })
end

-- Read the gear, and at the first step the figures; answers whether an item is still loading.
local function readGear(jb, who)
    local C, rd = NS.Compat, jb.rd
    local changed = NS.Inspect.ReadGear(rd, "player")
    jb.bare = rd.bare and not C.PlayerItemLevel()
    if jb.bare then
        for slot in pairs(rd.slots) do rd.slots[slot] = "empty" end
    end
    if not jb.stored then
        jb.spec, jb.talents, jb.pvp = C.OwnSpecID(), C.OwnTalents(), C.OwnPvP()
        jb.trees, jb.unspent = C.InspectTrees(jb.spec, who.class, true)
        jb.nodes = jb.trees and NS.Talents.Begin(jb.spec, who.class, true) or nil
        store(jb, who)
        sight(who, jb.t)
        jb.stored = true
    elseif changed then
        store(jb, who)
    end
    jb.tries = jb.tries + 1
    return not jb.bare and NS.Inspect.Pending(rd.slots) > 0 and jb.tries <= NS.Inspect.RETRIES
end

-- Read a frame's share of the talents; answers whether some are left.
local function readTalents(jb, who)
    if not jb.nodes then return false end
    if not NS.Talents.Step(jb.nodes) then return true end
    jb.ranks, jb.nodes = jb.nodes.ranks, nil
    if jb.ranks then store(jb, who) end
    return false
end

-- The ids of the statistics to read: the rows', and the boss kills where this client has a fixed list.
local function statisticIDs()
    local out = {}
    for _, list in ipairs({ NS.Statistics.IDs(), NS.Statistics.FixedBosses() or {} }) do
        for _, id in ipairs(list) do out[#out + 1] = id end
    end
    return out
end

-- What THE TRACE says of the skill list `ranks`: how many lines it gave, and how many professions' statistics it raised.
local function skillWords(ranks, raised)
    local n = 0
    for _ in pairs(ranks) do n = n + 1 end
    return ("%d (%d over the statistics)"):format(n, raised)
end

-- Put the professions' skills as they are now over their statistics, which stay at the login's (defaults/Statistics.lua,
-- `line`). The higher one: a statistic is the highest ever reached. Answers whether the client has a skill list, and with
-- logging on what the trace says of it.
local function overlaySkills(values)
    local ranks, raised = NS.Compat.OwnSkillRanks(), 0
    if not ranks then return false, "no list" end
    for _, row in ipairs(NS.Statistics.Config().rows) do
        local rank = row.line and ranks[row.line]
        -- under a folded header; only one learned for sure, as the client may answer for any
        if row.line and not rank and values[row.id] then rank = NS.Compat.OwnSkillRank(row.line) end
        if rank and rank > (values[row.id] or 0) then values[row.id], raised = rank, raised + 1 end
    end
    return next(ranks) ~= nil, NS.State.debug and skillWords(ranks, raised) or nil
end

-- Read a frame's share of the statistics; answers whether some are left.
local function readStatistics(jb, who)
    jb.ids, jb.at, jb.values = jb.ids or statisticIDs(), jb.at or 1, jb.values or {}
    local last = math.min(#jb.ids, jb.at + Self.STEP - 1)
    for i = jb.at, last do
        local text = NS.Compat.OwnStatistic(jb.ids[i])
        jb.values[jb.ids[i]], jb.heard = NS.InspectStats.Parse(text), jb.heard or text ~= nil
    end
    jb.at = last + 1
    if jb.at <= #jb.ids then return true end
    NS.Statistics.Untangle(jb.values)   -- before the live ranks, which have nothing added
    local skilled
    skilled, jb.skills = overlaySkills(jb.values)
    NS.Store.SetStatistics(who, { t = jb.t, values = jb.values, rev = NS.STATISTICS_REV, read = jb.heard or skilled })
    return false
end

local function step()
    if not job or held() then return end
    local jb, who = job, NS.Compat.OwnPlayer()
    if not who or who.guid ~= jb.guid then
        say(NO_NAME)
        return finish()
    end
    if not jb.geared then
        if readGear(jb, who) then return after(NS.Inspect.RETRY_EVERY, step) end
        jb.geared = true
    end
    if readTalents(jb, who) or readStatistics(jb, who) then return after(0, step) end
    if NS.State.debug then
        say("read your own character: %s tries, %s slots pending, skills=%s", jb.tries, NS.Inspect.Pending(jb.rd.slots), jb.skills)
    end
    finish()
end

begin = function()
    if NS.IsStoodDown() or held() then return end
    local who = NS.Compat.OwnPlayer()
    if not who then return say(NO_NAME) end   -- not loaded yet: the loading screen's end asks again
    if unsure and who.guild == "" then
        say("your own character waits: the guild is not known yet")
        return after(NS.StoreKeep.LOOK, function()
            unsure = false
            begin()
        end)
    end
    lastAt = NS.Inspect.now()
    job = { guid = who.guid, t = NS.Inspect.stamp(), tries = 0, rd = { items = {}, slots = {}, ids = {} } }
    step()
end

--- Whether a read of the character is under way or due: what its card's bar calls scanning (modules/ScanBar.lua). Not
--- while test mode or a simulation holds it.
--- @return boolean
function Self.IsReading()
    if job or waiting then return true end
    return timer ~= nil and not (NS.IsTestMode() or NS.Sim:IsActive())
end

--- Where the reads stand, for the diagnostics report: `reading`, one under way; `waiting`, one due or held; and
--- `forgotten` (FORGOTTEN).
--- @return table
function Self.State()
    return { reading = job ~= nil, waiting = waiting or timer ~= nil, forgotten = forgotten }
end

--- Read the character again because the player asked: soon, whatever was forgotten and however new the last read is.
--- @return boolean
function Self.Rescan()
    if NS.IsStoodDown() then return false end
    forgotten = false
    if job then job.again = true return true end
    if not waiting then after(0, begin) end
    return true
end

--- The history lets go of the player `guid` (nil: of everyone): the read in progress stores nothing more (FORGOTTEN).
--- After a purge the character is read anew.
--- @param guid string|nil a GUID, or the key of someone stored without one
function Self.Drop(guid)
    if guid and guid ~= NS.Compat.UnitGUID("player") and not Self.Is(guid) then return end
    cancel()
    job, waiting, forgotten = nil, false, guid ~= nil
    Self.Ask()
end

--- Forget what is in progress (the stand-down, the suites). What is stored stays.
function Self.Reset()
    cancel()
    job, lastAt, waiting, forgotten, unsure = nil, nil, false, false, false
end

-- ── the events (NS.FEATURE_EVENTS rows; methods of NS.addon) ─────────────────────────────────

addon.OnSelfChanged = function() Self.Ask() end
-- The guild may change, or not be known yet (NO GUILD).
addon.OnSelfGuild = function()
    unsure = true
    if not job then cancel() end
    Self.Ask()
end
addon.OnSelfUnit = function(_, _, unit)
    if not NS.Compat.IsSecret(unit) and unit == "player" then Self.Ask() end
end
addon.OnSelfRegen = function()
    if not waiting then return end
    waiting = false
    Self.Ask()
end

local EV = NS.FEATURE_EVENTS
for _, event in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_TALENT_UPDATE",
    "TRAIT_CONFIG_UPDATED", "SKILL_LINES_CHANGED", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "BOSS_KILL" }) do
    EV[#EV + 1] = { event, "OnSelfChanged" }
end
EV[#EV + 1] = { "PLAYER_ENTERING_WORLD", "OnSelfGuild" }
EV[#EV + 1] = { "PLAYER_GUILD_UPDATE", "OnSelfGuild" }
EV[#EV + 1] = { "UNIT_NAME_UPDATE", "OnSelfUnit" }         -- a title put on or taken off
EV[#EV + 1] = { "UNIT_INVENTORY_CHANGED", "OnSelfUnit" }   -- an enchant, which changes no slot
EV[#EV + 1] = { "PLAYER_REGEN_ENABLED", "OnSelfRegen" }

NS.STAND_UP[#NS.STAND_UP + 1] = function() addon.OnSelfGuild() end
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() Self.Reset() end
