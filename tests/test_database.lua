-- tests/test_database.lua — the AceDB store and the migration runner (savedvariables-§1).
local T = _G.BW_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("database: the defaults stamp 0 and the runner raises it to the code's target", function()
    assertEqual(NS.defaults.global.schemaVersion, 0, "the default is 0, never the current version")
    assertEqual(NS.db.global.schemaVersion, NS.SCHEMA_VERSION)
end)

test("database: the runner is idempotent", function()
    NS:RunMigrations()
    NS:RunMigrations()
    assertEqual(NS.db.global.schemaVersion, NS.SCHEMA_VERSION)
end)

test("database: the store is the addon's own; nothing names another addon's SavedVariables", function()
    -- library-stack-§6: Better Who starts fresh and never reads another addon's store.
    local Loader = dofile("tests/_kit/loader.lua")
    for _, path in ipairs(Loader.tocFiles("BetterWho.toc")) do
        local f = assert(io.open(path, "rb"))
        local src = f:read("*a")
        f:close()
        for _, other in ipairs({ "SearchMasterDB", "BankLedgerDB", "DropWatcherDB" }) do
            assertTrue(not src:find(other, 1, true), path .. " names " .. other)
        end
    end
end)

test("database: a fresh profile wears the library's per-client default skin (skinning-§2)", function()
    assertEqual(NS.defaults.profile.skin.skin, NS.DEFAULT_SKIN)
    if T.forever then
        assertTrue(NS.DEFAULT_SKIN ~= "ka0s", "on the Forever profile the library answers WoW Forever, got "
            .. tostring(NS.DEFAULT_SKIN))
    end
end)

test("database: v3 lifts the retention to the account, the longest of every profile, and drops the profile copies", function()
    -- The owner's ruling of 2026-12-25: retention is account-wide, like the history it prunes. The lift keeps
    -- the longest value any profile held, so the move itself deletes nothing.
    local iNS = T.enableAddon()
    local sv = iNS.db.sv
    sv.profiles.Alt = { retention = { sightingsDays = 10, peopleDays = 400 } }
    sv.profiles.Raid = { retention = { sightingsDays = 60, perPerson = 20 } }
    iNS.db.global.schemaVersion = 2
    iNS:RunMigrations()
    local r = iNS.db.global.retention
    -- red under: a lift that takes the active profile's values, or the shortest
    assertEqual(r.sightingsDays, 60, "the longest sightings value")
    assertEqual(r.peopleDays, 400, "the longest people value")
    assertEqual(r.perPerson, 50, "a profile without a stored value counts at the default")
    assertEqual(sv.profiles.Alt.retention, nil, "the profile copies are gone")
    assertEqual(sv.profiles.Raid.retention, nil)
    assertEqual(iNS.db.global.schemaVersion, iNS.SCHEMA_VERSION)
end)
