-- tests/test_capture.lua — modules/Capture.lua: the sighting sources, the exclusions, the secret
-- skips, "seen by", the O(1) handler and the after-login prune (spec §6.1, §6.4, §6.5, BW-CAPTURE).
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, Capture = NS.Store, NS.Capture
local DAY, T0 = 86400, 1800000000

local function unitRow(over)
    local u = { name = "Dae'gun", realm = "Argent Dawn", guid = "Player-1-0A", level = 70, class = "Warrior",
        classToken = "WARRIOR", race = "Orc", sex = 2, guild = "Night Watch" }
    for k, v in pairs(over or {}) do u[k] = v end
    return u
end

local KEY = function() return Store.Key("Dae'gun", "Argent Dawn") end

local function newest(key)
    return Store.Sightings(key)()
end

-- Each case: a fresh store, a fixed clock, the player in Elwynn Forest, the capture settings and the
-- units put back after.
local function fresh(fn)
    return function()
        local before = Store.Attach({})
        local realNow, clock = Capture.now, T0
        Capture.now = function() return clock end
        local cap = NS.db.profile.capture
        local saved = { who = cap.who, world = cap.world, cities = cap.cities, zones = cap.zones }
        local ctx = M.__context
        local savedCtx = { zone = ctx.zone, subZone = ctx.subZone, name = ctx.name, inGroup = ctx.inGroup,
            inRaid = ctx.inRaid, groupSize = ctx.groupSize }
        ctx.zone, ctx.subZone = "Elwynn Forest", "Goldshire"
        local ok, err = pcall(fn, function(s) clock = clock + s end)
        for k in pairs(M.__units) do M.__units[k] = nil end
        for k, v in pairs(savedCtx) do ctx[k] = v end
        for k, v in pairs(saved) do cap[k] = v end
        Capture.now = realNow
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

-- ── the plan's cases ────────────────────────────────────────────────────────────────────────

-- One sighting in Orgrimmar from each unit source: the sources that were recorded, joined.
local function recordedInCity()
    M.__context.zone = "Orgrimmar"
    local out = {}
    for _, source in ipairs({ "nameplate", "target", "mouseover", "group", "inspect" }) do
        M.__units.target = unitRow{ name = "Zul" .. source, guid = "Player-1-" .. source }
        if Capture.FromUnit("target", source) == "new" then out[#out + 1] = source end
    end
    return table.concat(out, ",")
end

test("capture_cities_plates: with Everyone but nameplates a nameplate in a capital is dropped and every other source counts", fresh(function(tick)
    NS.db.profile.capture.cities = "skipPlates"
    -- red under: an exclusion that never asks the source
    assertEqual(recordedInCity(), "target,mouseover,group,inspect")
    assertEqual(Store.Person(Store.Key("Zulnameplate", "Argent Dawn")), nil, "nothing stored, not even last seen")
    assertTrue(Capture.IsExcludedFor("  orgrimmar ", "nameplate"), "case and spaces do not matter")
    assertTrue(Capture.IsExcludedFor("Stormwind City", "nameplate"))
    assertFalse(Capture.IsExcludedFor("Durotar", "nameplate"), "the zone outside the gates is no capital")
    -- the list is the client's (clients-§5): Silvermoon is a capital on Retail, not on WoW Forever
    assertEqual(Capture.IsExcludedFor("Silvermoon City", "nameplate"), not T.forever)
    assertEqual(Capture.FromWho({ name = "Kim", level = 10, zone = "Orgrimmar" }), "new", "/who")
    -- someone met there: their nameplate moves nothing either
    M.__units.nameplate1 = unitRow{ name = "Zultarget", guid = "Player-1-target" }
    tick(7200)
    assertEqual(Capture.FromUnit("nameplate1", "nameplate"), "excluded")
    assertEqual(Store.Person(Store.Key("Zultarget", "Argent Dawn")).lastSeen, T0)
    M.__context.zone = "Durotar"
    assertEqual(Capture.FromUnit("nameplate1", "nameplate"), "new")
end))

test("capture_cities_all: Everyone records the nameplates too", fresh(function()
    NS.db.profile.capture.cities = "all"
    assertEqual(recordedInCity(), "nameplate,target,mouseover,group,inspect")
end))

test("capture_cities_lookups: by default only a /who and what the player asked for by hand are recorded in a capital", fresh(function()
    -- red under: a default that counts whoever the mouse passes over
    assertEqual(recordedInCity(), "")
    assertEqual(Store.Person(KEY()), nil)
    assertEqual(Capture.FromWho({ name = "Kim", level = 10, zone = "Orgrimmar" }), "new", "/who")
    M.__units.target = unitRow()
    -- red under: a lookup by hand held to the crowd's rule
    assertEqual(Capture.FromUnit("target", "target", true), "new")
    M.__units.target = unitRow{ name = "Mox", guid = "Player-1-0C" }
    assertEqual(Capture.FromUnit("target", "inspect", true), "new")
    M.__context.zone = "Durotar"
    M.__units.target = unitRow{ name = "Pell", guid = "Player-1-0D" }
    assertEqual(Capture.FromUnit("target", "target"), "new", "only the capitals")
    -- the zone list rules them all
    NS.db.profile.capture.zones = { "Orgrimmar" }
    M.__context.zone = "Orgrimmar"
    for _, choice in ipairs({ "all", "skipPlates", "lookups" }) do
        NS.db.profile.capture.cities = choice
        assertEqual(Capture.FromUnit("target", "target", true), "excluded", choice)
        assertEqual(Capture.FromWho({ name = "Lin", level = 10, zone = "Orgrimmar" }), "excluded", choice)
    end
end))

test("capture_cities_inspect: with lookups only, an inspect made by hand is recorded and an automatic one is not", function()
    local iNS, m = T.enableAddon()
    iNS.SetByPath("capture.cities", "lookups")
    m.__context.zone = "Orgrimmar"
    m.__units.target = unitRow{ ilvl = 600 }
    local key = iNS.Store.Key("Dae'gun", "Argent Dawn")
    m.__fireEvent("PLAYER_TARGET_CHANGED")
    m.__fireTimers()
    -- red under: an automatic inspect that makes a passer-by known
    assertEqual(#m.__notified, 0, "a stranger targeted there is not inspected by itself")
    m.__fireEvent("INSPECT_READY", "Player-1-0A")   -- another addon's
    for _ = 1, 3 do m.__fireTimers() end
    assertEqual(iNS.Store.Person(key), nil, "nor made known by another addon's inspect")
    iNS.Inspect.Request("target", true)
    iNS.Inspect.Pump()
    m.__fireEvent("INSPECT_READY", "Player-1-0A")
    m.__fireTimers()
    local p = iNS.Store.Person(key)
    assertTrue(p ~= nil and p.lastSeen ~= nil and p.inspect ~= nil, "by hand: the sighting and the gear")
    -- the game's own inspect window is by hand as well
    m.__units.target = unitRow{ name = "Zul", guid = "Player-1-0B", ilvl = 600 }
    m.InspectFrame = { unit = "target", IsShown = function() return true end }
    m.__fireEvent("INSPECT_READY", "Player-1-0B")
    m.__fireTimers()
    m.InspectFrame = nil
    p = iNS.Store.Person(iNS.Store.Key("Zul", "Argent Dawn"))
    assertTrue(p ~= nil and p.lastSeen ~= nil and p.inspect ~= nil)
end)

test("capture_cities_nearby: a nameplate in a capital brings no nearby inspect, also of a known player, unless Everyone", function()
    local iNS, m = T.enableAddon()
    m.__context.zone = "Orgrimmar"
    m.__units.nameplate1 = unitRow{ ilvl = 600 }
    m.__notified = {}
    local seen = iNS.Capture.now() - 7200
    iNS.Store.Record{ name = "Dae'gun", realm = "Argent Dawn", guid = "Player-1-0A", zone = "Durotar",
        source = "target", t = seen }
    for _, choice in ipairs({ "skipPlates", "lookups" }) do
        iNS.SetByPath("capture.cities", choice)
        m.__fireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
        for _ = 1, 3 do m.__fireTimers() end
        -- red under: a nearby pass that asks only for the zone
        assertEqual(#m.__notified, 0, choice)
        assertEqual(iNS.Inspect.QueueState().nearby, 0, choice)
    end
    assertEqual(iNS.Store.Person(iNS.Store.Key("Dae'gun", "Argent Dawn")).lastSeen, seen, "with no sighting either")
    -- the mouse counts there by default, but not with lookups only
    m.__units.mouseover = m.__units.nameplate1
    m.__fireEvent("UPDATE_MOUSEOVER_UNIT")
    assertEqual(iNS.Inspect.QueueState().nearby, 0, "lookups")
    iNS.SetByPath("capture.cities", "skipPlates")
    m.__fireEvent("UPDATE_MOUSEOVER_UNIT")
    assertEqual(iNS.Inspect.QueueState().nearby, 1, "skipPlates")
    iNS.Inspect.Reset()
    m.__units.mouseover = nil
    -- noted outside, the gates passed before their turn
    m.__context.zone = "Durotar"
    m.__fireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    assertEqual(iNS.Inspect.QueueState().nearby, 1)
    m.__context.zone = "Orgrimmar"
    m.__fireTimers()
    assertEqual(#m.__notified, 0)
    iNS.SetByPath("capture.cities", "all")
    m.__fireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    m.__fireTimers()
    assertEqual(#m.__notified, 1, "Everyone")
end)

test("capture_never_stranger: in a zone never recorded an inspect by hand shows a stranger's gear and makes nobody", function()
    local iNS, m = T.enableAddon()
    local St, CD = iNS.Store, iNS.CardData
    local zul, kim, dae = St.Key("Zul", "Argent Dawn"), St.Key("Kim", "Argent Dawn"), St.Key("Dae'gun", "Argent Dawn")
    local HELM = { [1] = "|cffa335ee|Hitem:19019::::::::60:::::|h[Crown]|h|r" }
    local seen = iNS.Capture.now() - 7200
    local people, guids = iNS.db.global.people, iNS.db.global.guids
    St.Record{ name = "Kim", realm = "Argent Dawn", guid = "Player-1-0K", zone = "Durotar", source = "target", t = seen }
    iNS.SetByPath("capture.zones", { "Elwynn Forest" })
    m.__context.zone = "Elwynn Forest"
    local function answer(guid)
        iNS.Inspect.Pump()
        m.__fireEvent("INSPECT_HONOR_UPDATE")
        m.__fireEvent("INSPECT_READY", guid)
        for _ = 1, 2 do m.__fireTimers() end
    end
    m.__units.target = unitRow{ name = "Zul", guid = "Player-1-0B", ilvl = 600, items = HELM, statistics = { [588] = "7" } }
    m.__fireEvent("PLAYER_TARGET_CHANGED")
    iNS.Hooks.LookUpTarget()
    answer("Player-1-0B")
    m.__fireEvent("INSPECT_ACHIEVEMENT_READY", "Player-1-0B")
    for _ = 1, 8 do m.__fireTimers() end   -- read some a frame
    -- red under: a stranger kept with their gear and no last seen time
    assertEqual(people[zul], nil, "by the key")
    assertEqual(guids["Player-1-0B"], nil)
    assertEqual(St.Stats().people, 1)
    local model = CD.Build(zul)
    assertEqual(model.stats.ilvl.text, "600", "on the card all the same")
    assertTrue(CD.Section(model, "gear") ~= nil)
    assertEqual(St.Statistics(zul).values[588], 7)
    assertEqual(model.verdict.name, "Zul")
    assertTrue(model.verdict.line:find("70", 1, true) ~= nil, "with their level: " .. model.verdict.line)
    -- the game's own window, and the next one takes the last one's place
    m.__units.target = unitRow{ ilvl = 610 }
    m.InspectFrame = { unit = "target", IsShown = function() return true end }
    answer("Player-1-0A")
    m.InspectFrame = nil
    assertEqual(people[dae], nil, "in Blizzard's window")
    assertEqual(CD.Build(dae).stats.ilvl.text, "610")
    assertEqual(St.Person(zul), nil)
    assertTrue(St.Forget(dae))
    assertEqual(St.Person(dae), nil, "forgotten off the screen")
    -- someone known is brought up to date
    m.__units.target = unitRow{ name = "Kim", guid = "Player-1-0K", ilvl = 620 }
    iNS.Inspect.Request("target", true)
    iNS.Inspect.now = function() return m.GetTime() + 60 end   -- past the spacing
    answer("Player-1-0K")
    assertEqual(people[kim].inspect.ilvl, 620)
    assertEqual(people[kim].lastSeen, seen, "with no sighting")
    iNS.Popup.Hide()
end)

test("capture_zone_list", fresh(function()
    NS.db.profile.capture.zones = { "Elwynn Forest", "  Deadwind Pass " }
    assertTrue(Capture.IsExcludedFor("elwynn forest", "target"))
    assertTrue(Capture.IsExcludedFor("Deadwind Pass", "target"))
    assertFalse(Capture.IsExcludedFor("Westfall", "target"))
    assertFalse(Capture.IsExcludedFor(nil, "target"), "no zone is never excluded")
    M.__units.target = unitRow()
    assertEqual(Capture.FromUnit("target", "target"), "excluded")
    M.__context.zone = "Westfall"
    assertEqual(Capture.FromUnit("target", "target"), "new")
    assertEqual(Capture.FromWho({ name = "Zul", level = 10, zone = "Deadwind Pass" }), "excluded")
    -- the list holds whatever the cities setting says, and a changed list is read at once
    NS.db.profile.capture.zones = { "Orgrimmar" }
    assertTrue(Capture.IsExcludedFor("Orgrimmar", "target"))
    assertFalse(Capture.IsExcludedFor("Deadwind Pass", "target"))
end))

test("capture_nonplayer_nameplate_ignored", fresh(function()
    M.__units.nameplate2 = { name = "Hogger", guid = "Creature-0-1-11", level = 11, player = false }
    NS.addon.OnCaptureNameplate(NS.addon, "NAME_PLATE_UNIT_ADDED", "nameplate2")
    assertEqual(Store.Person(Store.Key("Hogger")), nil, "a creature's plate records nothing")
    assertEqual(Capture.FromUnit("nameplate2", "nameplate"), "skipped")
    assertEqual(Capture.FromUnit(nil, "nameplate"), "skipped", "no unit")
    -- a player's plate through the same handler is recorded
    M.__units.nameplate3 = unitRow()
    NS.addon.OnCaptureNameplate(NS.addon, "NAME_PLATE_UNIT_ADDED", "nameplate3")
    local s = newest(KEY())
    assertTrue(s ~= nil, "the player's plate was recorded")
    assertEqual(s.source, "nameplate")
    assertEqual(s.zone, "Elwynn Forest")
    assertEqual(s.subzone, "Goldshire")
    local p = Store.Person(KEY())
    assertEqual(p.guid, "Player-1-0A")
    assertEqual(p.class, "WARRIOR", "the class token, as /who stores it")
    assertEqual(p.race, "Orc")
    assertEqual(p.guild, "Night Watch")
end))

test("capture_secret_name_skipped", fresh(function()
    local restore = T.kit.installSecretValue(M)
    local ok, err = pcall(function()
        M.__units.target = unitRow{ name = T.secret("Dae'gun") }
        assertEqual(Capture.FromUnit("target", "target"), "skipped", "a secret name skips the sighting")
        M.__units.target = unitRow{ guid = T.secret("Player-1-0A") }
        assertEqual(Capture.FromUnit("target", "target"), "skipped", "a secret GUID skips the sighting")
        M.__units.target = unitRow{ player = T.secret(true) }
        assertEqual(Capture.FromUnit("target", "target"), "skipped", "a secret player flag skips")
        assertEqual(Store.Person(KEY()), nil)
        -- every other field is skipped one by one, and the sighting stays
        M.__units.target = unitRow{ guild = T.secret("Night Watch"), level = T.secret(70),
            classToken = T.secret("WARRIOR"), sex = T.secret(2) }
        M.__context.subZone = T.secret("Goldshire")
        assertEqual(Capture.FromUnit("target", "target"), "new")
        local p = Store.Person(KEY())
        assertEqual(p.guild, nil)
        assertEqual(p.level, nil)
        assertEqual(p.class, nil)
        assertEqual(p.sex, nil)
        assertEqual(p.race, "Orc")
        assertEqual(newest(KEY()).subzone, nil, "a secret sub-zone is blank")
    end)
    restore()
    if not ok then error(err, 0) end
end))

test("capture_seen_by_character", fresh(function(tick)
    M.__units.target = unitRow()
    assertEqual(Capture.FromUnit("target", "target"), "new")
    local first = newest(KEY()).by
    assertTrue(first ~= nil, "the sighting names the character that saw it")
    assertEqual(first, NS.Compat.CharacterKey())
    -- another of the player's characters, another zone
    M.__context.name = "Othertoon"
    M.__context.zone = "Westfall"
    tick(60)
    assertEqual(Capture.FromUnit("target", "target"), "new")
    local second = newest(KEY()).by
    assertEqual(second, NS.Compat.CharacterKey())
    assertTrue(second ~= first, "each character is its own Seen by")
    M.__context.zone = "Duskwood"
    assertEqual(Capture.FromWho({ name = "Zul", level = 30, zone = "Duskwood" }), "new")
    assertEqual(newest(Store.Key("Zul")).by, second, "a /who row is seen by the character that ran it")
end))

-- The VM instructions one call runs (debug.sethook's count hook): the same for a store of ten
-- people and one of twenty thousand, or the handler walks the store.
local function instructions(fn)
    local n = 0
    debug.sethook(function() n = n + 1 end, "", 1)
    local ok, err = pcall(fn)
    debug.sethook()
    if not ok then error(err, 0) end
    return n
end

local function rootOf(n)
    -- packed against a scratch root, where "Zone 1" is id 1, as it is in the root built below
    local prev = Store.Attach({})
    local packed = Store.Pack{ t = T0 - 100, zone = "Zone 1", source = "nameplate", level = 50 }
    Store.Attach(prev)
    local root = { people = {}, sightings = {}, guids = {},
        intern = { zones = {}, guilds = {}, chars = {} } }
    -- the interned lists stay the same size, so only the people and their sightings grow (an id's
    -- base-36 digits grow with its list, one more per 36x, which is not what this case measures)
    for i = 1, 10 do root.intern.zones[i] = "Zone " .. i end
    for i = 1, n do
        local key = "Person" .. i .. "-argentdawn"
        root.people[key] = { key = key, name = "Person" .. i, firstSeen = T0 - 100, lastSeen = T0 - 100,
            levels = {}, guilds = {}, tags = {} }
        root.sightings[key] = { packed }
        root.guids["Player-9-" .. i] = key
    end
    return root
end

local function costs(root, tick)
    Store.Attach(root)
    M.__context.zone = "Elwynn Forest"
    M.__units.nameplate1 = unitRow()
    Capture.FromUnit("nameplate1", "nameplate")   -- warm: the person, the interned names
    tick(10)
    local dedupe = instructions(function() assertEqual(Capture.FromUnit("nameplate1", "nameplate"), "deduped") end)
    M.__context.zone = "Westfall"
    tick(10)
    local new = instructions(function() assertEqual(Capture.FromUnit("nameplate1", "nameplate"), "new") end)
    return dedupe, new
end

test("capture_handler_o1", fresh(function(tick)
    Capture.ResetCounters()
    local smallDedupe, smallNew = costs(rootOf(10), tick)
    local c = Capture.Counters()
    assertEqual(c.seen, 3, "every handler call is counted")
    assertEqual(c.new, 2)
    assertEqual(c.deduped, 1)
    local bigDedupe, bigNew = costs(rootOf(20000), tick)
    -- red under: a handler that scans people, sightings or the interned lists per event
    assertEqual(bigDedupe, smallDedupe, "a dedupe costs the same at 20,000 people as at 10")
    assertEqual(bigNew, smallNew, "a new sighting costs the same at 20,000 people as at 10")
    assertTrue(smallDedupe > 0 and smallNew > 0, "the hook counted")
end))

-- ── the sources and the switches ────────────────────────────────────────────────────────────

test("capture_from_who: the row's fields, a known guildless, the who switch", fresh(function()
    local info = { name = "Dae'gun", realm = "Argent Dawn", fullName = "Dae'gun-Argent Dawn", guild = "",
        level = 12, race = "Orc", class = "Warrior", classToken = "WARRIOR", zone = "Durotar", sex = 2 }
    assertEqual(Capture.FromWho(info), "new")
    local p, s = Store.Person(KEY()), newest(KEY())
    assertEqual(p.guild, "", "a /who row's empty guild is a known no-guild")
    assertEqual(p.class, "WARRIOR")
    assertEqual(p.level, 12)
    assertEqual(s.source, "who")
    assertEqual(s.zone, "Durotar")
    assertEqual(s.subzone, nil, "/who gives no sub-zone")
    assertEqual(Capture.FromWho(nil), "skipped")
    assertEqual(Capture.FromWho({ level = 3 }), "skipped", "no name")
    NS.db.profile.capture.who = false
    assertEqual(Capture.FromWho({ name = "Zul", level = 10, zone = "Durotar" }), "off")
    assertEqual(Store.Person(Store.Key("Zul")), nil)
end))

test("capture_from_who: Compat.WhoInfo keeps a plain empty guild as known guildless", fresh(function()
    local realFL = M.C_FriendList
    M.C_FriendList = { GetWhoInfo = function()
        return { fullName = "Zul-Argent Dawn", fullGuildName = "", level = 10, area = "Durotar" }
    end }
    local info = NS.Compat.WhoInfo(1)
    M.C_FriendList = realFL
    assertEqual(info.guild, "")
end))

test("capture_world_off: the world switch stops every unit source, /who still records", fresh(function()
    NS.db.profile.capture.world = false
    M.__units.target = unitRow()
    assertEqual(Capture.FromUnit("target", "target"), "off")
    assertEqual(Store.Person(KEY()), nil)
    assertEqual(Capture.FromWho({ name = "Zul", level = 10, zone = "Durotar" }), "new")
end))

test("capture_skips_self_and_far_units", fresh(function()
    M.__units.target = unitRow{ name = M.__context.name, guid = M.__playerGUID }
    assertEqual(Capture.FromUnit("target", "target"), "skipped", "the player is not a sighting")
    M.__units.party1 = unitRow{ visible = false }
    assertEqual(Capture.FromUnit("party1", "group"), "skipped", "a member out of sight is not in this zone")
    assertEqual(Store.Person(KEY()), nil)
    M.__units.target = unitRow{ level = -1 }
    assertEqual(Capture.FromUnit("target", "target"), "new")
    assertEqual(Store.Person(KEY()).level, nil, "a hidden level (??) is unknown")
end))

test("capture_group_scan: one debounced pass over the members", fresh(function()
    local ctx = M.__context
    ctx.inGroup, ctx.inRaid, ctx.groupSize = true, false, 3
    M.__units.party1 = unitRow()
    M.__units.party2 = unitRow{ name = "Zul", guid = "Player-1-0B" }
    NS.addon.OnCaptureRoster(NS.addon, "GROUP_ROSTER_UPDATE")
    NS.addon.OnCaptureRoster(NS.addon, "GROUP_ROSTER_UPDATE")
    assertEqual(Store.Person(KEY()), nil, "the scan waits for the burst to settle")
    for _ = 1, 3 do M.__fireTimers() end
    assertEqual(newest(KEY()).source, "group")
    assertEqual(newest(Store.Key("Zul", "Argent Dawn")).source, "group")
    -- a raid: raid1..N, the player among them and skipped
    ctx.inRaid, ctx.groupSize = true, 2
    M.__units.raid1 = unitRow{ name = ctx.name, guid = M.__playerGUID }
    M.__units.raid2 = unitRow{ name = "Raidmate", guid = "Player-1-0C" }
    NS.addon.OnCaptureRoster(NS.addon, "GROUP_ROSTER_UPDATE")
    for _ = 1, 3 do M.__fireTimers() end
    assertEqual(newest(Store.Key("Raidmate", "Argent Dawn")).source, "group")
    assertEqual(Store.Person(Store.Key(ctx.name, "Argent Dawn")), nil, "the player is never recorded")
end))

test("capture_inspect_ready: the inspected unit is found by its GUID", fresh(function()
    M.__units.target = unitRow()
    NS.addon.OnCaptureInspect(NS.addon, "INSPECT_READY", "Player-9-NOBODY")
    assertEqual(Store.Person(KEY()), nil, "a GUID no unit holds records nothing")
    NS.addon.OnCaptureInspect(NS.addon, "INSPECT_READY", "Player-1-0A")
    assertEqual(newest(KEY()).source, "inspect")
end))

test("capture_events_wired: the five events reach the handlers, and a stood-down addon records nothing", function()
    local iNS, m = T.enableAddon()
    local registered = {}
    for _, r in ipairs(m.__registrations()) do
        if r.kind ~= "message" then registered[r.event] = true end
    end
    for _, event in ipairs({ "NAME_PLATE_UNIT_ADDED", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT",
                             "GROUP_ROSTER_UPDATE", "INSPECT_READY" }) do
        assertTrue(registered[event], event .. " is registered")
    end
    m.__context.zone = "Westfall"
    m.__units.nameplate1 = unitRow()
    m.__fireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    local key = iNS.Store.Key("Dae'gun", "Argent Dawn")
    assertTrue(iNS.Store.Person(key) ~= nil, "a fired plate event recorded the player")
    m.__units.target = unitRow{ name = "Zul", guid = "Player-1-0B" }
    iNS.SetByPath("enabled", false)
    assertEqual(iNS.Capture.FromUnit("target", "target"), "off")
    assertEqual(iNS.Capture.FromWho({ name = "Zul", level = 10, zone = "Westfall" }), "off")
    iNS.addon.OnCaptureRoster(iNS.addon, "GROUP_ROSTER_UPDATE")
    assertEqual(#m.__timers(), 0, "a stood-down roster event arms nothing")
    assertEqual(iNS.Store.Person(iNS.Store.Key("Zul", "Argent Dawn")), nil)
end)

test("capture_prune_after_login: the stand-up runs the prune in slices", function()
    local iNS, m = T.enableAddon()
    local now = os.time()
    iNS.Store.Record{ name = "Oldtimer", level = 10, zone = "Westfall", source = "who", t = now - 100 * DAY }
    iNS.Store.Record{ name = "Newcomer", level = 10, zone = "Westfall", source = "who", t = now - DAY }
    local old, recent = iNS.Store.Key("Oldtimer"), iNS.Store.Key("Newcomer")
    assertTrue(#m.__timers() >= 1, "the stand-up armed the prune")
    for _ = 1, 50 do
        if m.__fireTimers() == 0 then break end
    end
    local n = 0
    for _ in iNS.Store.Sightings(old) do n = n + 1 end
    assertEqual(n, 0, "the 100-day-old sighting was pruned")
    assertTrue(iNS.Store.Person(old) ~= nil, "the person outlives the sighting (365 days)")
    n = 0
    for _ in iNS.Store.Sightings(recent) do n = n + 1 end
    assertEqual(n, 1, "yesterday's sighting stays")
    assertEqual(m.__fireTimers(), 0, "a finished prune arms nothing more")
end)

test("capture_prune_combat: the prune waits out combat, before it starts and between two slices, then goes on", function()
    local iNS, m = T.enableAddon()
    local St, now = iNS.Store, os.time()
    for i = 1, 100 do
        St.Record{ name = "Old" .. i, level = 10, zone = "Westfall", source = "who", t = now - 100 * DAY }
    end
    iNS.Capture.PRUNE_MS = 0   -- so the hundred take several slices
    local fight, calls, finished, prune = true, 0, false, St.Prune
    m.InCombatLockdown = function() return fight end
    St.Prune = function(...)
        calls = calls + 1
        finished = prune(...)
        return finished
    end
    local function frames(n) for _ = 1, n do m.__fireTimers() end end
    frames(5)
    -- red under: a pruneStep that never asks NS.Compat.InCombatLockdown (modules/Capture.lua)
    assertEqual(calls, 0, "no slice in a fight that was on at login")
    iNS.Capture.SchedulePrune(0)
    fight = false
    frames(1)
    assertEqual(calls, 1, "one slice once the fight is over, whatever asked meanwhile")
    assertFalse(finished, "precondition: more slices are left")
    fight = true
    frames(5)
    assertEqual(calls, 1, "a fight that starts between two slices holds the next one")
    fight = false
    for _ = 1, 50 do if finished then break end frames(1) end
    assertTrue(finished, "the same pass ends after the fight")
    for i = 1, 100 do assertEqual(St.Sightings(St.Key("Old" .. i))(), nil, "an old sighting is left") end
end)

-- ── the other faction ───────────────────────────────────────────────────────────────────────

test("capture_faction: a player of the other faction is recorded from no source, unless they are in your group", fresh(function()
    local own = NS.Compat.UnitFaction("player")
    local other = own == "Horde" and "Alliance" or "Horde"
    -- red under: every player in sight recorded, whatever their side
    for _, source in ipairs({ "nameplate", "target", "mouseover", "inspect" }) do
        M.__units.target = unitRow{ faction = other }
        assertEqual(Capture.FromUnit("target", source, true), "otherside", source)
    end
    assertEqual(Store.Person(KEY()), nil, "not made known, by hand neither")
    assertEqual(NS.Capture.Counters().otherside >= 4, true)
    -- the own side, a neutral, and a side the client does not say
    for i, side in ipairs({ own, "Neutral", false }) do
        M.__units.target = unitRow{ name = "Zul" .. i, guid = "Player-1-F" .. i, faction = side or nil }
        assertEqual(Capture.FromUnit("target", "target"), "new", tostring(side))
    end
    -- a group of both factions
    M.__units.target = unitRow{ faction = other, inGroup = true }
    assertEqual(Capture.FromUnit("target", "target"), "new", "the target is a member")
end))

test("capture_faction_neutral: a player with no side of their own yet leaves nobody out", fresh(function()
    local real = M.UnitFactionGroup
    M.UnitFactionGroup = function(unit) if unit == "player" then return "Neutral", "Neutral" end return real(unit) end
    M.__units.target = unitRow{ faction = "Horde" }
    local ok, got = pcall(Capture.FromUnit, "target", "target")
    M.UnitFactionGroup = real
    assertTrue(ok, tostring(got))
    assertEqual(got, "new")
end))

test("capture_faction_secret: a group's answer the client hides drops no member", fresh(function()
    local own = NS.Compat.UnitFaction("player")
    local other = own == "Horde" and "Alliance" or "Horde"
    local party, raid, ctx = M.UnitInParty, M.UnitInRaid, M.__context
    local restore = T.kit.installSecretValue(M)
    M.UnitInParty = function() return T.secret(true) end
    M.UnitInRaid = M.UnitInParty
    ctx.inGroup, ctx.groupSize = true, 2
    M.__units.party1 = unitRow{ faction = other }
    M.__units.target = M.__units.party1
    M.__units.mouseover = unitRow{ name = "Kim", guid = "Player-1-0C", faction = other }
    local got = { Capture.FromUnit("party1", "group"), Capture.FromUnit("target", "target"), Capture.FromUnit("mouseover", "mouseover") }
    M.UnitInParty, M.UnitInRaid = party, raid
    restore()
    -- red under: a hidden answer read as "not in the group"
    assertEqual(table.concat(got, ","), "new,deduped,otherside")
end))
