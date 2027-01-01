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

-- The step 3 store a test starts step 4 from: `global`'s tables and the profiles, run to the end.
local function runStep4(people, sightings, profiles)
    local iNS = T.enableAddon()
    local g, sv = iNS.db.global, iNS.db.sv
    g.people, g.sightings = people or {}, sightings or {}
    for name, profile in pairs(profiles or {}) do sv.profiles[name] = profile end
    g.schemaVersion = 3
    iNS:RunMigrations()
    return iNS, sv
end

test("database: v4 starts Times seen from the sightings still kept, at least 1 for a person seen", function()
    local function build()
        return {
            Kept = { key = "Kept", firstSeen = 10, lastSeen = 40 },
            Pruned = { key = "Pruned", firstSeen = 10 },
            Last = { key = "Last", lastSeen = 10 },
            Noted = { key = "Noted", note = "never seen" },
            Counted = { key = "Counted", firstSeen = 10, seen = 9 },
        }
    end
    local rows = { Kept = { "a", "b", "c" }, Counted = { "a" } }
    local iNS = runStep4(build(), rows)
    local S = iNS.Store
    assertEqual(S.SeenCount("Kept"), 3, "the sightings still stored")
    -- red under: a backfill that only counts rows
    assertEqual(S.SeenCount("Pruned"), 1, "seen, every row pruned")
    assertEqual(S.SeenCount("Last"), 1)
    assertEqual(S.SeenCount("Noted"), 0, "a note alone is not a sighting")
    assertEqual(S.SeenCount("Counted"), 9, "a count already there is never lowered")
    iNS.db.global.schemaVersion = 3
    iNS:RunMigrations()
    assertEqual(S.SeenCount("Kept"), 3, "running it again changes nothing")
    assertEqual(iNS.db.global.schemaVersion, iNS.SCHEMA_VERSION)
end)

test("database: v4 raises a small stored window to 1280 x 740 in every profile, once, a larger dimension kept", function()
    local iNS, sv = runStep4(nil, nil, {
        Small = { window = { size = { 900, 560 }, tab = "saved", point = { "CENTER", "CENTER", 1, 2 } } },
        Wide  = { window = { size = { 1600, 500 }, tab = "history" } },
        Big   = { window = { size = { 1500, 900 } } },
        None  = { window = { minimized = true } },
        Bare  = {},
        Odd   = { window = { size = "big" } },
    })
    local P = sv.profiles
    assertEqual(P.Small.window.size[1], 1280)
    assertEqual(P.Small.window.size[2], 740)
    assertEqual(P.Small.window.point[3], 1, "the place is left alone")
    assertEqual(P.Wide.window.size[1], 1600, "a larger dimension stays")
    assertEqual(P.Wide.window.size[2], 740)
    assertEqual(P.Big.window.size[1], 1500)
    assertEqual(P.Big.window.size[2], 900)
    assertEqual(P.None.window.size, nil, "no stored size: the default opens")
    assertEqual(P.Bare.window, nil)
    assertEqual(P.Odd.window.size, "big", "what is not a size is left to the window")
    -- the Saved tab is gone
    assertEqual(P.Small.window.tab, "search", "a stored Saved tab opens Search")
    assertEqual(P.Wide.window.tab, "history", "any other tab stays")
    -- once: a window the player makes smaller afterwards stays smaller
    P.Small.window.size = { 700, 420 }
    iNS:RunMigrations()
    assertEqual(P.Small.window.size[1], 700)
end)

test("database: v5 deletes the saved loot of every group and leaves the rest of the entry", function()
    local iNS = T.enableAddon()
    local g = iNS.db.global
    g.people = {
        Two = { key = "Two", groups = { { start = 1, stop = 2, zone = "Westfall", loot = { { 1, "an item" } } },
            { start = 3, zone = "Durotar", sub = "Razor Hill", loot = {} } } },
        Bare = { key = "Bare", groups = { { start = 5, stop = 6 } } },
        None = { key = "None" },
    }
    g.schemaVersion = 4
    iNS:RunMigrations()
    local two = g.people.Two.groups
    assertEqual(two[1].loot, nil)
    assertEqual(two[2].loot, nil)
    assertEqual(two[1].stop .. two[1].zone .. two[2].sub, "2WestfallRazor Hill")
    assertEqual(g.people.Bare.groups[1].start, 5)
    assertEqual(g.schemaVersion, iNS.SCHEMA_VERSION)
    iNS.Store.OpenGroup({ name = "Newcomer", realm = "Argent Dawn" }, 9, { zone = "Westfall" })
    assertEqual(g.people[iNS.Store.Key("Newcomer", "Argent Dawn")].groups[1].loot, nil, "and none is made again")
end)

test("database: v6 turns the two city checkboxes into In capital cities, in every profile", function()
    local iNS = T.enableAddon()
    local g, sv = iNS.db.global, iNS.db.sv
    local P = sv.profiles
    P.Off     = { capture = { capitals = false } }
    P.OffAll  = { capture = { capitals = false, skipCapitalPlates = false } }
    P.All     = { capture = { skipCapitalPlates = false, cooldown = 600 } }
    P.Plain   = { capture = { cooldown = 600 } }
    P.Said    = { capture = { capitals = true, skipCapitalPlates = true } }
    P.Bare    = {}
    P.Odd     = { capture = "?" }
    -- the active profile holds the new default already, as AceDB fills it in at load
    iNS.db.profile.capture.capitals = false
    g.schemaVersion = 4
    iNS:RunMigrations()
    -- red under: a step that reads the active profile alone, or leaves the filled-in default standing
    assertEqual(iNS.db.profile.capture.cities, "lookups", "the active profile")
    assertEqual(iNS.db.profile.capture.capitals, nil)
    assertEqual(P.Off.capture.cities, "lookups")
    assertEqual(P.OffAll.capture.cities, "lookups", "capitals off ruled over the nameplates")
    assertEqual(P.All.capture.cities, "all")
    assertEqual(P.All.capture.skipCapitalPlates, nil, "the old keys are gone")
    assertEqual(P.All.capture.cooldown, 600, "nothing else moves")
    assertEqual(P.Plain.capture.cities, nil, "nothing stored: the default")
    assertEqual(P.Said.capture.cities, nil, "both at the old default: the default of now")
    assertEqual(P.Said.capture.capitals, nil)
    assertEqual(P.Bare.capture, nil)
    assertEqual(P.Odd.capture, "?")
    assertEqual(g.schemaVersion, iNS.SCHEMA_VERSION)
    assertTrue(iNS.SCHEMA_VERSION >= 6)
    -- again, once a choice was made since: it stands
    P.All.capture.cities = "lookups"
    g.schemaVersion = 4
    iNS:RunMigrations()
    assertEqual(P.All.capture.cities, "lookups")
end)

test("database: v8 turns the tooltip's switches into its lines' choices, in every profile", function()
    local iNS = T.enableAddon()
    local g, P = iNS.db.global, iNS.db.sv.profiles
    P.Off = { tooltip = { gear = false, note = false, raiderio = false, rating = false, modifier = "ctrl" } }
    P.Some = { tooltip = { seen = false, tags = true, when = { seen = "shift" } } }
    P.Plain = { tooltip = { combat = false } }
    P.Bare, P.Odd = {}, { tooltip = "?" }
    iNS.db.profile.tooltip.groups = false
    g.schemaVersion = 7
    iNS:RunMigrations()
    local off = P.Off.tooltip
    -- red under: a line the player had switched off back on their tooltip
    assertEqual(off.when.class .. off.when.note .. off.when.raiderio, "nevernevernever")
    assertEqual(off.when.tags, nil, "one left on keeps the default")
    assertEqual(off.gear, nil, "the old keys are gone")
    assertEqual(off.note, nil)
    assertEqual(tostring(off.rating) .. off.modifier, "falsectrl", "the stars and the key keep theirs")
    assertEqual(P.Some.tooltip.when.seen, "shift", "a choice made since stands")
    assertEqual(P.Some.tooltip.tags, nil)
    assertEqual(P.Plain.tooltip.when, nil)
    assertEqual(P.Bare.tooltip, nil)
    assertEqual(P.Odd.tooltip, "?")
    assertEqual(iNS.TipLines.When("groups"), "never", "the active profile")
    assertEqual(iNS.TipLines.When("class", off), "never")
    assertEqual(iNS.TipLines.When("seen", off), "always")
    assertEqual(g.schemaVersion, iNS.SCHEMA_VERSION)
    iNS.TipLines.SetWhen("groups", "always")
    off.when.note = nil
    g.schemaVersion = 7
    iNS:RunMigrations()
    assertEqual(iNS.TipLines.When("groups"), "always", "a second run changes nothing")
    assertEqual(off.when.note, nil)
end)

test("database: v9 forgets where the full card was last dropped, in every profile, and nothing beside it", function()
    local iNS = T.enableAddon()
    local g, P = iNS.db.global, iNS.db.sv.profiles
    P.Off = { popup = { point = { "TOPLEFT", "BOTTOMLEFT", 300, 700 } }, party = { point = { "TOPLEFT", "BOTTOMLEFT", 1, 2 } } }
    g.schemaVersion = 8
    iNS:RunMigrations()
    -- red under: a place nothing reads any more, kept for good
    assertEqual(P.Off.popup, nil)
    assertEqual(P.Off.party.point[3], 1, "the party summary keeps its own")
    assertEqual(g.schemaVersion, iNS.SCHEMA_VERSION)
end)

test("database: v10 gives the tooltip's three boss lines the choice and the place of the one before", function()
    local iNS = T.enableAddon()
    local g, P = iNS.db.global, iNS.db.sv.profiles
    P.Off = { tooltip = { when = { bosses = "never", raids = "shift" }, order = { "class", "here", "bosses", "pvp" } } }
    P.Plain, P.Odd = { tooltip = {} }, { tooltip = { when = "?", order = "?" } }
    g.schemaVersion = 9
    for _ = 1, 2 do
        iNS:RunMigrations()
        local tip = P.Off.tooltip
        -- red under: boss kills back on the tooltip of someone who switched them off
        assertEqual(tip.when.dungeons .. "/" .. tip.when.raids .. "/" .. tip.when.otherbosses, "never/shift/never")
        assertEqual(tip.when.bosses, nil)
        assertEqual(table.concat(tip.order, ","), "class,here,dungeons,raids,otherbosses,pvp")
        g.schemaVersion = 9
    end
    assertEqual(P.Plain.tooltip.when, nil)
    iNS:RunMigrations()
    assertEqual(g.schemaVersion, iNS.SCHEMA_VERSION)
end)

-- An addon started on a saved history at version `at` that holds `days` for Keep sightings for (nil: none).
local function startedWith(days, at)
    local iNS, m = T.newAddon()
    _G.BetterWhoDB = { global = { schemaVersion = at, retention = { sightingsDays = days } },
        profiles = { Default = { skin = { pickerSeen = true } } } }
    iNS.addon:OnInitialize()
    iNS.addon:OnEnable()
    assertEqual(iNS.db.global.schemaVersion, iNS.SCHEMA_VERSION, "stamped current")
    return iNS, m
end

local function sightingsDays(iNS) return iNS.GetSetting("global.retention.sightingsDays") end

test("database: v11 keeps sightings for 90 days where nothing was stored, a fresh install included", function()
    -- red under: the 30 the lift of v3 writes on a fresh install left standing
    assertEqual(sightingsDays(startedWith(nil, 10)), 90)
    -- red under: a default of 30 (the step turns that into a stored 90, so only a store already past it shows the default)
    assertEqual(sightingsDays(startedWith(nil, NS.SCHEMA_VERSION)), 90, "nothing stored and no step to run")
    assertEqual(sightingsDays((T.enableAddon())), 90, "a fresh install walks every step")
end)

test("database: v11 writes 90 over a stored 30, and leaves every other value, people and the cap alone", function()
    local iNS = startedWith(30, 10)
    -- red under: no v11, or one that clears the key (AceDB has copied the defaults in by then, so nothing would read)
    assertEqual(rawget(iNS.db.global.retention, "sightingsDays"), 90, "the value is written")
    assertEqual(iNS.db.global.retention.peopleDays .. "/" .. iNS.db.global.retention.perPerson, "365/50")
    for _, days in ipairs({ 1, 14, 29, 31, 60, 365 }) do
        assertEqual(sightingsDays(startedWith(days, 10)), days, days .. " was moved")
    end
end)

test("database: v11 runs once, so a 30 chosen after it stays", function()
    local iNS = startedWith(30, 10)
    iNS:RunMigrations()
    assertEqual(sightingsDays(iNS), 90)
    -- red under: a runner that ignores the stamp
    assertEqual(sightingsDays(startedWith(30, iNS.SCHEMA_VERSION)), 30)
end)

test("database: a shorter Keep sightings for is measured against the 90 that v11 wrote", function()
    local iNS, m = startedWith(30, 10)
    m.__popups = {}
    iNS.SetByPath("global.retention.sightingsDays", 60)
    -- red under: the confirmed value read before the migrations ran (60 over 30 would ask nothing and delete)
    assertEqual(m.__popups[1], "BETTERWHO_SHORTEN")
    m.__answerPopup("BETTERWHO_SHORTEN", false)
    assertEqual(sightingsDays(iNS), 90, "No puts the 90 back")
end)

test("database: v12 takes the Alchemy out of every stored First Aid, once", function()
    local iNS = T.enableAddon()
    local g, S = iNS.db.global, iNS.Store
    -- packed as the store packs them: 281 = 7t, 1527 = 16f, 98 = 2q; 600 = go, 300 = 8c, 130 = 3m, 225 = 69
    g.people = {
        Both = { key = "Both", stats = { t = 5, rev = 3, guid = "Player-1-0A", p = "2q:5,7t:go,16f:8c" } },
        Only = { key = "Only", stats = { t = 5, p = "7t:3m,16f:3m" } },
        Aid  = { key = "Aid", stats = { t = 5, p = "7t:69" } },
        None = { key = "None", stats = { t = 5, p = "" } },
        Bare = { key = "Bare" },
    }
    g.schemaVersion = 11
    iNS:RunMigrations()
    -- red under: no v12
    assertEqual(g.people.Both.stats.p, "2q:5,7t:8c,16f:8c")
    assertEqual(g.people.Both.stats.t .. "/" .. g.people.Both.stats.rev .. "/" .. g.people.Both.stats.guid, "5/3/Player-1-0A")
    assertEqual(S.Statistics("Only").values[281], nil, "Alchemy alone")
    assertEqual(S.Statistics("Only").values[1527], 130)
    assertEqual(g.people.Aid.stats.p, "7t:69", "no alchemist")
    assertEqual(g.people.None.stats.p, "")
    assertEqual(g.schemaVersion, iNS.SCHEMA_VERSION)
    iNS:RunMigrations()
    -- red under: a second run that takes it out again (300 with Alchemy 300 would be none)
    assertEqual(g.people.Both.stats.p, "2q:5,7t:8c,16f:8c")
end)

test("database: v3 counts a profile with no stored value at the 30 days of its build, not at today's 90", function()
    -- red under: the lift reading today's default, which would put 90 over the 60 a player chose
    local iNS = T.enableAddon()
    iNS.db.sv.profiles.Alt = { retention = { sightingsDays = 60 } }
    iNS.db.sv.profiles.Plain = {}
    iNS.db.global.schemaVersion = 2
    iNS:RunMigrations()
    assertEqual(sightingsDays(iNS), 60)
end)
