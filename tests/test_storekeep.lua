-- tests/test_storekeep.lua: modules/StoreKeep.lua, who the clean-up never deletes: the player's own words, the
-- *Always keep* mark and the rules of Data > History > Never delete; the guilds of the player's characters; the counts.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, Keep, Compat = NS.Store, NS.StoreKeep, NS.Compat
local DAY = 86400
local T0 = 1800000000
local OLD = T0 + 5000 * DAY   -- long past Keep people for
local RULES = { "grouped", "groupedMin", "contact", "guild", "inspected", "often", "oftenMin" }

local root, me

-- `n` groups with the player, over and done with at T0.
local function groups(n)
    local out = {}
    for i = 1, n do out[i] = { start = T0 - 60 * i, stop = T0 } end
    return out
end

local function set(name, value) NS.db.global.retention.keep[name] = value end

-- Each case: a fresh store, the character `me` (Orla), every rule off, and the settings put back after.
local function fresh(fn)
    return function()
        root, me = {}, "Orla"
        local before, realKey, realGuild, realIn = Store.Attach(root), Compat.CharacterKey, Compat.UnitGuild, Compat.InGuild
        local saved = {}
        for _, name in ipairs(RULES) do saved[name] = NS.db.global.retention.keep[name] end
        for _, name in ipairs({ "grouped", "contact", "guild", "inspected", "often" }) do set(name, false) end
        Compat.CharacterKey = function() return me end
        NS.addon:CancelAllTimers()
        local ok, err = pcall(fn)
        NS.addon:CancelAllTimers()
        Compat.CharacterKey, Compat.UnitGuild, Compat.InGuild = realKey, realGuild, realIn
        for _, name in ipairs(RULES) do set(name, saved[name]) end
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function key(name) return Store.Key(name, "Argent Dawn") end

local function see(name, guild, t)
    Store.Record{ name = name, realm = "Argent Dawn", guid = "Player-1-" .. name, level = 60, zone = "Durotar",
        guild = guild, source = "who", t = t or T0 }
    return Store.Person(key(name))
end

local function prune(now) repeat until Store.Prune(now or OLD, 1000) end
local function there(name) return Store.Person(key(name)) ~= nil end

test("keep_defaults: grouped once and contact keep, the other three rules start off", function()
    local d = NS.defaults.global.retention.keep
    assertEqual(table.concat({ tostring(d.grouped), d.groupedMin, tostring(d.contact), tostring(d.guild),
        tostring(d.inspected), tostring(d.often), d.oftenMin }, " "), "true 1 true false false false 10")
end)

test("keep_rules: each rule keeps its own people from the prune, and off it keeps nobody", fresh(function()
    local made = {
        grouped   = function(p) p.groups = groups(2) end,
        contact   = function(p) p.contacts = { { t = T0 } } end,
        guild     = function(p) p.guild = "Night Watch"; root.charGuild = { Orla = "Night Watch" } end,
        inspected = function(p) p.inspect = { t = T0, items = {} } end,
        often     = function(p) p.seen = 10 end,
    }
    for rule, make in pairs(made) do
        for _, on in ipairs({ true, false }) do
            make(see("Zul"))
            set(rule, on)
            prune()
            -- red under: a rule no pass asks (gone while on), or one that ignores its switch (kept while off)
            assertEqual(there("Zul"), on, rule .. (on and " on" or " off"))
            Store.Forget(key("Zul"))
            set(rule, false)
        end
    end
end))

test("keep_minimums: fewer groups or sightings than it takes keep nobody", fresh(function()
    see("Two").groups = groups(2)
    see("Three").groups = groups(3)
    see("Nine").seen = 9
    see("Ten").seen = 10
    set("grouped", true) set("groupedMin", 3)
    set("often", true) set("oftenMin", 10)
    prune()
    -- red under: any group at all, or a minimum taken for "more than"
    assertFalse(there("Two"))
    assertTrue(there("Three"))
    assertFalse(there("Nine"))
    assertTrue(there("Ten"))
end))

test("keep_contacted: someone reached from the recruiting view counts as contact, a passing inspect as none", fresh(function()
    see("Reached").contacted = T0
    see("Passed").inspect = { t = T0, items = {}, nearby = true }
    set("contact", true) set("inspected", true)
    prune()
    assertTrue(there("Reached"))
    -- red under: the nearby pass's inspects keeping a whole city
    assertFalse(there("Passed"))
end))

test("keep_sightings_expire: a kept person keeps the summary, their single sightings go", fresh(function()
    see("Zul").groups = groups(1)
    set("grouped", true)
    prune()
    assertTrue(there("Zul"))
    -- red under: a kept person skipped by the whole prune
    assertEqual(Store.Sightings(key("Zul"))(), nil)
end))

test("keep_caps: the people cap and the nearby cap pass a kept person over", fresh(function()
    local people, nearby = Store.PEOPLE_CAP, Store.NEARBY_CAP
    Store.PEOPLE_CAP, Store.NEARBY_CAP = 2, 1
    local ok, err = pcall(function()
        for i = 1, 5 do
            see("Pass" .. i, nil, T0 + i * DAY).inspect = { t = T0 + i * DAY, items = {}, nearby = true }
        end
        Store.Person(key("Pass1")).seen = 50
        set("often", true)
        prune(T0 + 6 * DAY)
        -- red under: a cap that asks for the player's own words alone
        assertTrue(there("Pass1"), "over the people cap")
        assertTrue(Store.Person(key("Pass1")).inspect ~= nil, "over the nearby cap")
        assertFalse(there("Pass2"))
    end)
    Store.PEOPLE_CAP, Store.NEARBY_CAP = people, nearby
    if not ok then error(err, 0) end
end))

test("keep_mark: Always keep holds off the prune and Purge, comes off, and goes with Forget player", fresh(function()
    see("Zul", "Night Watch")
    see("Pom")
    assertTrue(Store.SetKept(key("Zul"), true))
    assertTrue(Store.IsKept(key("Zul")))
    prune()
    assertTrue(there("Zul"))
    assertFalse(there("Pom"))
    Store.Purge()
    -- red under: a Purge that copies the note, the rating and the tags but not the mark
    assertTrue(Store.IsKept(key("Zul")))
    assertEqual(Store.Person(key("Zul")).guild, nil, "the history went")
    Store.SetKept(key("Zul"), false)
    assertEqual(Store.Person(key("Zul")).kept, nil)
    Store.SetKept(key("Zul"), true)
    Store.Forget(key("Zul"))
    assertFalse(there("Zul"))
    assertFalse(Store.SetKept(key("Zul"), false), "taking it off makes nobody")
    assertFalse(there("Zul"))
end))

test("keep_purge: Purge leaves nobody a rule alone keeps, and with everyone nobody at all", fresh(function()
    see("Grouped").groups = groups(1)
    see("Rated")
    Store.SetRating(key("Rated"), 4)
    set("grouped", true)
    Store.Purge()
    -- red under: Purge asking the rules, which are the clean-up's
    assertFalse(there("Grouped"))
    assertTrue(there("Rated"))
    Store.Purge(true)
    assertFalse(there("Rated"))
end))

test("keep_reasons: every reason in order, the player's own first; none for someone nothing keeps", fresh(function()
    local p = see("Zul", "Night Watch")
    assertEqual(#Keep.Reasons(p), 0)
    assertEqual(#Keep.Reasons(nil), 0)
    p.groups, p.contacts, p.inspect, p.seen = groups(3), { {} }, { t = T0, items = {} }, 12
    p.tags = { { text = "Tank", auto = "TANK" } }
    root.charGuild = { Orla = "Night Watch" }
    assertEqual(#Keep.Reasons(p), 0, "the rules are off, and an automatic tag is not the player's")
    for _, rule in ipairs({ "grouped", "contact", "guild", "inspected", "often" }) do set(rule, true) end
    p.tags[2] = { text = "Friendly" }
    p.rating, p.note, p.kept = 5, "Good tank", true
    assertEqual(table.concat(Keep.Reasons(p), ", "), "rated, has a note, tagged, marked Always keep, grouped 3×, "
        .. "in contact with you, in your guild, inspected, seen 12×")
end))

test("keep_guilds: the guild of every character counts, an unreadable one clears nothing, leaving does", fresh(function()
    set("guild", true)
    local guild, inGuild = "Night Watch", true
    Compat.UnitGuild = function(unit) return unit == "player" and guild or nil end
    Compat.InGuild = function() return inGuild end
    Keep.LookAtGuild(true)
    me, guild = "Zug", "Iron Oath"
    Keep.LookAtGuild(true)
    assertTrue(Keep.Keeps(see("A", "Night Watch")))
    assertTrue(Keep.Keeps(see("B", "Iron Oath")))
    assertFalse(Keep.Keeps(see("C", "Someone Else")))
    guild = nil
    Keep.LookAtGuild(true)
    -- red under: a name not loaded yet, or a secret, taken for no guild
    assertEqual(root.charGuild.Zug, "Iron Oath")
    inGuild = nil
    Keep.LookAtGuild(true)
    assertEqual(root.charGuild.Zug, "Iron Oath")
    inGuild = false
    Keep.LookAtGuild(false)
    assertEqual(root.charGuild.Zug, "Iron Oath", "a login may say so before it knows")
    Keep.LookAtGuild(true)
    assertEqual(root.charGuild.Zug, nil)
    assertEqual(root.charGuild.Orla, "Night Watch", "the other character's stays")
end))

test("keep_guild_event: a change of guild is written at once, leaving one after the wait", function()
    local iNS, m = T.enableAddon()
    local guild = "Night Watch"
    iNS.Compat.UnitGuild = function(unit) return unit == "player" and guild or nil end
    iNS.Compat.InGuild = function() return guild ~= nil end
    local char = iNS.Compat.CharacterKey()
    local function mine() return (iNS.db.global.charGuild or {})[char] end
    m.__fireEvent("PLAYER_GUILD_UPDATE", "player")
    -- red under: no handler for the event
    assertEqual(mine(), "Night Watch")
    guild = nil
    m.__fireEvent("PLAYER_GUILD_UPDATE", "player")
    assertEqual(mine(), "Night Watch")
    m.__fireTimers()
    -- red under: no second look
    assertEqual(mine(), nil)
end)

test("keep_compat_in_guild: plain answers alone", fresh(function()
    local real, restore = M.IsInGuild, T.kit.installSecretValue(M)
    M.IsInGuild = function() return true end
    assertEqual(Compat.InGuild(), true)
    M.IsInGuild = function() return false end
    assertEqual(Compat.InGuild(), false)
    M.IsInGuild = function() return T.secret(false) end
    -- red under: a secret taken for "in a guild" or "in none"
    assertEqual(Compat.InGuild(), nil)
    M.IsInGuild = real
    restore()
end))

test("keep_clean_up: the capital clean-up leaves whom a rule keeps", fresh(function()
    for _, name in ipairs({ "Often", "Passer" }) do
        Store.Record{ name = name, realm = "Argent Dawn", level = 60, zone = "Orgrimmar", source = "nameplate", t = T0 }
    end
    Store.Person(key("Often")).seen = 20
    set("often", true)
    local got
    NS.StoreClean.Run(function(n) got = n end)
    for _ = 1, 20 do if not got then M.__fireTimers() end end
    -- red under: StoreClean's `known` asking the player's own words alone
    assertTrue(there("Often"))
    assertFalse(there("Passer"))
end))

test("keep_other_name: a sighting under another guild shows none of the mark", fresh(function()
    local p = see("Zul")
    p.former, p.kept = { "Old" }, true
    -- red under: a reused name wearing the last bearer's mark
    assertEqual(Store.Bearer(p).kept, nil)
end))

test("keep_count: kept of everyone, in slices for a large store, a newer count replacing the older", fresh(function()
    for i = 1, Store.CHUNK_PEOPLE + 10 do see("P" .. i) end
    for i = 1, 3 do Store.SetKept(key("P" .. i), true) end
    local old, got
    Keep.Count(function() old = true end)
    -- red under: the whole store walked in one frame
    assertEqual(old, nil)
    Keep.Count(function(kept, people) got = kept .. "/" .. people end)
    for _ = 1, 50 do if not got then M.__fireTimers() end end
    assertEqual(got, "3/" .. (Store.CHUNK_PEOPLE + 10))
    M.__fireTimers()
    assertEqual(old, nil, "the older count's answer never comes")
end))

test("keep_count_lost: only those the setting alone keeps and who are past Keep people for", fresh(function()
    local realNow = NS.Capture.now
    NS.Capture.now = function() return OLD end
    local ok, err = pcall(function()
        see("Old").groups = groups(1)
        see("Recent", nil, OLD - DAY).groups = groups(1)
        see("Noted").groups = groups(1)
        Store.SetNote(key("Noted"), "Good tank")
        see("Talked").groups = groups(1)
        Store.Person(key("Talked")).contacts = { { t = T0 } }
        set("contact", true)
        Store.HoldLimit("grouped", true)
        local n
        Keep.CountLost("grouped", function(v) n = v end)
        assertEqual(n, 1)
        Store.HoldLimit("grouped", nil)
        Store.HoldLimit("groupedMin", 1)
        set("grouped", true) set("groupedMin", 1)
        Keep.CountLost("groupedMin", function(v) n = v end)
        assertEqual(n, 0, "nothing changed")
        set("groupedMin", 2)
        Keep.CountLost("groupedMin", function(v) n = v end)
        assertEqual(n, 1)
    end)
    Store.HoldLimit("grouped", nil)
    Store.HoldLimit("groupedMin", nil)
    NS.Capture.now = realNow
    if not ok then error(err, 0) end
end))

test("keep_count_cap: over the people cap the count is what the prune takes, and says how many are the cap's", fresh(function()
    local cap, realNow = Store.PEOPLE_CAP, NS.Capture.now
    Store.PEOPLE_CAP, NS.Capture.now = 9, function() return T0 + 20 * DAY end
    local ok, err = pcall(function()
        for i = 1, 10 do see("P" .. i, nil, T0 + i * DAY).groups = i > 1 and groups(1) or nil end
        see("P1", nil, T0 + 19 * DAY)
        Store.HoldLimit("grouped", true)
        local n, capped
        Keep.CountLost("grouped", function(a, b) n, capped = a, b end)
        -- red under: all nine the rule kept counted, one of them to go
        assertEqual(n .. "|" .. capped, "1|1")
        Store.HoldLimit("grouped", nil)
        prune(T0 + 20 * DAY)
        assertFalse(there("P2"))
        assertTrue(there("P3") and there("P1"))
    end)
    Store.HoldLimit("grouped", nil)
    Store.PEOPLE_CAP, NS.Capture.now = cap, realNow
    if not ok then error(err, 0) end
end))

test("keep_guest: someone the store does not have is not shown as kept", fresh(function()
    see("Zul", "Night Watch")
    root.charGuild = { Orla = "Night Watch" }
    set("guild", true)
    assertEqual(NS.CardData.Build(key("Zul")).verdict.kept, key("Zul"))
    local real = Store.Person
    local guest = { name = "Kim", guild = "Night Watch", seen = 1 }
    Store.Person = function(k) if k == "guest" then return guest end return real(k) end
    local ok, vm = pcall(NS.CardData.Build, "guest")
    Store.Person = real
    -- red under: the lock on a stranger's card, whom the next /reload forgets
    assertTrue(ok, tostring(vm))
    assertEqual(vm.verdict.kept, nil)
end))

test("keep_damaged: a rule's setting or a person's figures of the wrong type stop no prune", fresh(function()
    local zul = see("Zul")
    zul.seen, zul.groups, zul.inspect = "12", 3, true
    root.charGuild = "Night Watch"
    zul.guild = "Night Watch"
    for _, name in ipairs({ "grouped", "guild", "inspected", "often" }) do set(name, true) end
    set("groupedMin", "2")
    set("oftenMin", "10")
    -- red under: a number compared with text, at each login's prune
    assertFalse(Keep.ByRule(zul, Keep.Rules()))
    zul.seen, zul.groups, zul.inspect = 10, nil, nil
    assertTrue(Keep.ByRule(zul, Keep.Rules()), "the default minimum in the damaged one's place")
end))

test("keep_sides_rules: a rule turned on while the other faction's clean-up waits counts", fresh(function()
    local real, combat = Compat.UnitFaction, Compat.InCombatLockdown
    Compat.UnitFaction = function() return "Alliance" end
    local ok, err = pcall(function()
        for i = 1, Store.CHUNK_PEOPLE + 20 do
            local who = { name = "H" .. i, realm = "Argent Dawn", guid = "Player-2-" .. i, zone = "Durotar", source = "who",
                t = T0, by = "Orla" }
            Store.Record(who)
            local p = Store.Person(key("H" .. i))
            p.faction, p.seen = "Horde", 20
        end
        NS.StoreSides.Schedule(0)
        M.__fireTimers()
        local left = 0
        for _ in pairs(root.people) do left = left + 1 end
        assertTrue(left > 0 and left < Store.CHUNK_PEOPLE + 20, "precondition: half way, " .. left)
        Compat.InCombatLockdown = function() return true end
        set("often", true)
        M.__fireTimers()
        Compat.InCombatLockdown = combat
        for _ = 1, 20 do M.__fireTimers() end
        local now = 0
        for _ in pairs(root.people) do now = now + 1 end
        -- red under: the rules read once, as the clean-up began
        assertEqual(now, left)
    end)
    Compat.UnitFaction, Compat.InCombatLockdown = real, combat
    if not ok then error(err, 0) end
end))

test("keep_prune_restarts: a rule turned off mid-prune lets go those the pass had already kept", fresh(function()
    for i = 1, 3 * Store.CHUNK_PEOPLE do see("P" .. i).seen = 20 end
    set("often", true)
    for _ = 1, 5 do assertFalse((Store.Prune(OLD, 0)), "precondition: the prune is under way") end
    set("often", false)
    Keep.Changed()
    prune()
    -- red under: a pass that goes on where it was (the first of them stay)
    assertEqual(Store.Stats().people, 0)
end))
