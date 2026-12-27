-- tests/test_storesides.lua: modules/StoreSides.lua, the one-time clean-up of players of the other faction.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local Store, Sides, Compat = NS.Store, NS.StoreSides, NS.Compat
local T0 = 1800000000
local root, me

-- Each case: a fresh store, the character `me` (Orla) on the Alliance side.
local function fresh(fn)
    return function()
        root, me = {}, "Orla"
        local before, real = Store.Attach(root), Compat.CharacterKey
        Compat.CharacterKey = function() return me end
        M.__context.faction = "Alliance"
        NS.addon:CancelAllTimers()
        local ok, err = pcall(fn)
        NS.addon:CancelAllTimers()
        Compat.CharacterKey, M.__context.faction = real, nil
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local n = 0
local function see(name, race, by, faction)
    n = n + 1
    assertEqual(Store.Record{ name = name, realm = "Argent Dawn", guid = "Player-1-" .. name, level = 60, race = race,
        faction = faction, zone = "Zone " .. n, source = "target", t = T0 + n * 3600, by = by }, "new")
end

local function key(name) return Store.Key(name, "Argent Dawn") end
local function left()
    local out = {}
    for _, name in ipairs({ "Ally", "Foe", "Undone", "Noted", "Grouped", "Both", "Theirs", "Nobody" }) do
        if Store.Person(key(name)) then out[#out + 1] = name end
    end
    return table.concat(out, ",")
end

local function run()
    Sides.Schedule(0)
    for _ = 1, 20 do M.__fireTimers() end
end

local function people()
    see("Ally", "Night Elf", "Orla")
    see("Foe", "Orc", "Orla")
    see("Undone", T.forever and "Windshaper Skyborne" or "Undead", "Orla")
    see("Noted", "Troll", "Orla")
    Store.SetNote(key("Noted"), "Good duel")
    see("Grouped", "Tauren", "Orla")
    Store.OpenGroup({ name = "Grouped", realm = "Argent Dawn" }, T0, {})
    see("Both", "Orc", "Orla")
    see("Both", "Orc", "Zug")
    see("Theirs", "Orc", "Zug")
    see("Nobody", nil, "Orla")
end

test("storesides_run: whom only the other side's characters met goes, once, with their sightings", fresh(function()
    people()
    run()
    -- red under: everyone of the other race deleted, a Horde character's own people with them
    assertEqual(left(), "Ally,Noted,Grouped,Both,Theirs,Nobody")
    assertEqual(root.sightings[key("Foe")], nil)
    assertEqual(root.guids["Player-1-Foe"], nil)
    assertEqual(root.sides.Orla, "Alliance")
    see("Foe", "Orc", "Orla")
    run()
    assertTrue(Store.Person(key("Foe")) ~= nil, "a character's clean-up runs once")
end))

test("storesides_kept: whom a rule of Never delete keeps stays", fresh(function()
    local keep = NS.db.global.retention.keep
    see("Foe", "Orc", "Orla")
    see("Theirs", "Orc", "Orla")
    Store.Person(key("Foe")).seen = 20
    keep.often = true
    run()
    keep.often = false
    -- red under: this clean-up asking the player's own words alone
    assertEqual(left(), "Foe")
end))

test("storesides_alts: a second character's side finishes what the first could not tell", fresh(function()
    people()
    run()
    me = "Zug"   -- another Alliance character after all
    run()
    assertEqual(left(), "Ally,Noted,Grouped,Nobody")
end))

test("storesides_both: the Horde character's people stay, and the Alliance ones it never met too", fresh(function()
    people()
    run()
    me, M.__context.faction = "Zug", "Horde"
    see("Ally", "Night Elf", "Zug")
    run()
    assertEqual(left(), "Ally,Noted,Grouped,Both,Theirs,Nobody")
end))

test("storesides_wait: combat holds it, a side the client does not say starts nothing, what a unit showed outranks the race", fresh(function()
    see("Foe", "Pandaren", "Orla", "Horde")
    M.__context.faction = "Neutral"
    run()
    assertEqual(left(), "Foe")
    assertEqual(root.sides, nil)
    M.__context.faction = "Alliance"
    local real = Compat.InCombatLockdown
    Compat.InCombatLockdown = function() return true end
    run()
    Compat.InCombatLockdown = real
    assertEqual(left(), "Foe", "held")
    run()
    assertEqual(left(), "")
end))
