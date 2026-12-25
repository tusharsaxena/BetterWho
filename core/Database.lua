local addonName, NS = ...
-- core/Database.lua — the AceDB store and the schemaVersion migration runner (savedvariables-§1).
-- The defaults tree is defaults/Profile.lua's NS.defaults, read at InitDB time.

-- The runner's target: the highest step's `to`.
NS.SCHEMA_VERSION = 3

-- Each step is idempotent against a fresh default profile. A profile-scoped step sets
-- `perProfile = true` and runs for every stored profile. A step is handed (sv, profile, from): `from`
-- is the stamp the run started at (0 on a fresh install). Better Who starts fresh: nothing is read
-- from any other addon's SavedVariables (library-stack-§6).
-- 2 -> 3: the retention moves from every profile to the account (the owner's ruling of 2026-12-25). Each
-- value becomes the longest any stored profile held (a profile with no stored value counts at the default),
-- so the move deletes nothing; the profile copies are then removed.
local function liftRetention(sv)
    local d, best = NS.defaults.global.retention, nil
    for _, profile in pairs(sv and sv.profiles or {}) do
        local r = type(profile.retention) == "table" and profile.retention or {}
        best = best or {}
        for k, dv in pairs(d) do
            local v = tonumber(r[k]) or dv
            if v > (best[k] or 0) then best[k] = v end
        end
        profile.retention = nil
    end
    if not best then return end
    local keep = NS.db.global.retention
    for k, v in pairs(best) do keep[k] = v end
end

local STEPS = {
    { to = 1, run = function() end },   -- 0 -> 1: pre-versioning, a no-op
    -- 1 -> 2: the history store's tables (people, sightings, guids, intern), modules/Store.lua.
    { to = 2, run = function(sv) NS.Store.EnsureTables(sv and sv.global or NS.db.global) end },
    { to = 3, run = liftRetention },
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
