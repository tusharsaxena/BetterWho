local addonName, NS = ...
-- core/Database.lua — the AceDB store and the schemaVersion migration runner (savedvariables-§1).
-- The defaults tree is defaults/Profile.lua's NS.defaults, read at InitDB time.

-- The runner's target: the highest step's `to`.
NS.SCHEMA_VERSION = 12

-- Each step is idempotent against a fresh default profile. A profile-scoped step sets
-- `perProfile = true` and runs for every stored profile. A step is handed (sv, profile, from): `from`
-- is the stamp the run started at (0 on a fresh install). Better Who starts fresh: nothing is read
-- from any other addon's SavedVariables (library-stack-§6).
-- 2 -> 3: the retention moves from every profile to the account (the owner's ruling of 2026-12-25). Each
-- value becomes the longest any stored profile held (a profile with no stored value counts at the default),
-- so the move deletes nothing; the profile copies are then removed. The defaults are the ones of that build, not
-- today's: a later default must not change what a profile without a value meant.
local V2_RETENTION = { sightingsDays = 30, peopleDays = 365, perPerson = 50 }

local function liftRetention(sv)
    local best
    for _, profile in pairs(sv and sv.profiles or {}) do
        local r = type(profile.retention) == "table" and profile.retention or {}
        best = best or {}
        for k, dv in pairs(V2_RETENTION) do best[k] = math.max(best[k] or 0, tonumber(r[k]) or dv) end
        profile.retention = nil
    end
    if not best then return end
    local keep = NS.db.global.retention
    for k, v in pairs(best) do keep[k] = v end
end

-- 3 -> 4 (the UX redesign of 2026-12-26). TIMES SEEN starts from the sightings still kept
-- (modules/Store.lua's BackfillSeen). The window opens larger now, so a stored size under the new
-- default is raised to it, each dimension on its own, in every profile; the stamp makes that once, so a
-- window made smaller afterwards stays smaller (down to the least size, which modules/Window.lua holds). The Saved tab is gone (its searches are on Search), so
-- a window left on it opens on Search. The two numbers are this step's own, not C.WINDOW's: a later
-- default must not change what this step does.
local OPEN_W, OPEN_H = 1280, 740

local function redesign(sv)
    NS.Store.BackfillSeen(sv and sv.global or NS.db.global)
    for _, profile in pairs(sv and sv.profiles or {}) do
        local w = type(profile.window) == "table" and profile.window or {}
        if type(w.size) == "table" then
            w.size = { math.max(tonumber(w.size[1]) or 0, OPEN_W), math.max(tonumber(w.size[2]) or 0, OPEN_H) }
        end
        if w.tab == "saved" then w.tab = "search" end
    end
end

-- 4 -> 5 (the owner's ruling of 2026-12-26): the loot kept on each group entry is deleted, on every person of
-- the account. One walk, a field cleared an entry.
local function dropLoot(sv)
    local g = sv and sv.global or NS.db.global
    for _, p in pairs(g.people or {}) do
        for _, entry in ipairs(p.groups or {}) do entry.loot = nil end
    end
end

-- 5 -> 6: In capital cities takes the place of two checkboxes. Record in capital cities off is "lookups"; on, with
-- Ignore nameplates in capital cities off, "all"; else nothing is stored and
-- the default rules. A profile with neither stored keeps what it has, so a second run changes nothing.
local function oneCitySetting(_, profile)
    local capture = type(profile) == "table" and profile.capture
    if type(capture) ~= "table" then return end
    local capitals, skipPlates = capture.capitals, capture.skipCapitalPlates
    if capitals == nil and skipPlates == nil then return end
    capture.cities = capitals == false and "lookups" or skipPlates == false and "all" or nil
    capture.capitals, capture.skipCapitalPlates = nil, nil
end

-- 6 -> 7 (feedback round 5): the five default searches go after the saved ones, once per history. NS.Saved marks the
-- history, so a second run adds nothing, even when they were deleted since.
local function defaultSearches(sv)
    local g = sv and sv.global or NS.db.global
    NS.Store.EnsureTables(g)
    NS.Saved.AddDefaults(g.saved)
end

-- 7 -> 8 (feedback round 5): the unit tooltip's lines have an order and *Always*, *With Shift* or *Never* each
-- (modules/TipLines.lua) in place of a switch. A line switched off is *Never*, the gear's switch ruling the line of the
-- class, talents and item level; the stars keep theirs. A choice made since stands, so a second run changes nothing.
local TIP_SWITCHES = { tags = "tags", note = "note", groups = "groups", seen = "seen", gear = "class", raiderio = "raiderio" }

local function tipLines(_, profile)
    local tip = type(profile) == "table" and profile.tooltip
    if type(tip) ~= "table" then return end
    for switch, id in pairs(TIP_SWITCHES) do
        if tip[switch] == false then
            tip.when = type(tip.when) == "table" and tip.when or {}
            tip.when[id] = tip.when[id] or "never"
        end
        tip[switch] = nil
    end
end

-- 8 -> 9 (feedback round 6): every full card opens at the screen's center, so where it was last dropped is not kept.
local function dropCardPlace(_, profile) if type(profile) == "table" then profile.popup = nil end end

-- 9 -> 10 (feedback round 7): the unit tooltip's one line of boss kills is three, which keep its choice and its place.
local BOSS_LINES = { "dungeons", "raids", "otherbosses" }

local function splitWhen(when)
    if type(when) ~= "table" or not when.bosses then return end
    for _, id in ipairs(BOSS_LINES) do when[id] = when[id] or when.bosses end
    when.bosses = nil
end

local function splitOrder(order)
    for i, id in ipairs(type(order) == "table" and order or {}) do
        if id == "bosses" then
            order[i] = BOSS_LINES[1]
            table.insert(order, i + 1, BOSS_LINES[2])
            table.insert(order, i + 2, BOSS_LINES[3])
            return
        end
    end
end

local function splitBosses(_, profile)
    local tip = type(profile) == "table" and profile.tooltip
    if type(tip) ~= "table" then return end
    splitWhen(tip.when)
    splitOrder(tip.order)
end

-- 10 -> 11 (the owner's ruling of 2026-12-30): sightings are kept for 90 days by default, no longer 30. A 30 that is
-- stored (step 3 writes one, on a fresh install too) becomes 90; any other value is the player's. The 90 is written:
-- AceDB has copied the defaults in by now, so a cleared value would read as none until the next load.
local function longerSightings()
    local r = NS.db.global.retention
    if r.sightingsDays == 30 then r.sightingsDays = 90 end
end

-- 11 -> 12 (BetterWho#13): WoW Forever's First Aid statistic has the Alchemy added to it, and was stored like that.
local function untangleStatistics()
    NS.Store.UntangleStatistics(NS.db.global.people or {})
end

local STEPS = {
    { to = 1, run = function() end },   -- 0 -> 1: pre-versioning, a no-op
    -- 1 -> 2: the history store's tables (people, sightings, guids, intern), modules/Store.lua.
    { to = 2, run = function(sv) NS.Store.EnsureTables(sv and sv.global or NS.db.global) end },
    { to = 3, run = liftRetention },
    { to = 4, run = redesign },
    { to = 5, run = dropLoot },
    { to = 6, perProfile = true, run = oneCitySetting },
    { to = 7, run = defaultSearches },
    { to = 8, perProfile = true, run = tipLines },
    { to = 9, perProfile = true, run = dropCardPlace },
    { to = 10, perProfile = true, run = splitBosses },
    { to = 11, run = longerSightings },
    { to = 12, run = untangleStatistics },
}

function NS:InitDB()
    NS.db = LibStub("AceDB-3.0"):New(addonName .. "DB", NS.defaults, true)
end

function NS:RunMigrations()
    local g, sv = NS.db.global, NS.db.sv or _G[addonName .. "DB"]   -- AceDB's raw store (db.sv)
    local from = g.schemaVersion or 0
    for _, step in ipairs(STEPS) do
        if (g.schemaVersion or 0) < step.to then
            if step.perProfile then
                for _, profile in pairs(sv and sv.profiles or {}) do step.run(sv, profile, from) end
            else
                step.run(sv, nil, from)
            end
            g.schemaVersion = step.to   -- the runner owns the stamp; reached only if the step returned
        end
    end
    if from ~= g.schemaVersion then NS.DebugAtEnable("Migrate", "v%s -> v%s", from, g.schemaVersion) end
end
