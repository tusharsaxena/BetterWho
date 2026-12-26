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
        local saved = { who = cap.who, world = cap.world, capitals = cap.capitals, zones = cap.zones,
            skipCapitalPlates = cap.skipCapitalPlates }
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

test("capture_capital_excluded_when_off", fresh(function()
    M.__context.zone = "Orgrimmar"
    M.__units.nameplate1 = unitRow()
    assertFalse(Capture.IsExcluded("Orgrimmar"), "capitals are recorded by default")
    NS.db.profile.capture.capitals = false
    assertTrue(Capture.IsExcluded("Orgrimmar"))
    assertTrue(Capture.IsExcluded("  orgrimmar "), "case and spaces do not matter")
    assertTrue(Capture.IsExcluded("Stormwind City"))
    assertFalse(Capture.IsExcluded("Durotar"), "the zone outside the gates is no capital")
    -- the list is the client's (clients-§5): Silvermoon is a capital on Retail, not on WoW Forever
    assertEqual(Capture.IsExcluded("Silvermoon City"), not T.forever)
    -- red under: a capture path that never asks IsExcluded
    assertEqual(Capture.FromUnit("nameplate1", "nameplate"), "excluded")
    assertEqual(Store.Person(KEY()), nil, "nothing stored, not even last seen")
    assertEqual(Capture.FromWho({ name = "Zul", level = 10, zone = "Orgrimmar" }), "excluded",
        "a /who row in a capital")
    NS.db.profile.capture.capitals = true
    NS.db.profile.capture.skipCapitalPlates = false
    assertEqual(Capture.FromUnit("nameplate1", "nameplate"), "new")
end))

test("capture_capital_nameplates_ignored: a nameplate in a capital is dropped, every other source counts", fresh(function(tick)
    M.__context.zone = "Orgrimmar"
    M.__units.nameplate1 = unitRow()
    -- red under: IsExcluded asked without the source
    assertEqual(Capture.FromUnit("nameplate1", "nameplate"), "excluded", "on by default")
    assertEqual(Store.Person(KEY()), nil, "nothing stored")
    assertFalse(Capture.IsExcluded("Orgrimmar"), "the zone itself is still recorded")
    assertTrue(Capture.IsExcludedFor(" orgrimmar", "nameplate"))
    for _, source in ipairs({ "target", "mouseover", "group", "inspect" }) do
        M.__units.target = unitRow{ name = "Zul" .. source, guid = "Player-1-" .. source }
        assertEqual(Capture.FromUnit("target", source), "new", source)
        assertFalse(Capture.IsExcludedFor("Orgrimmar", source))
    end
    assertEqual(Capture.FromWho({ name = "Zul", level = 10, zone = "Orgrimmar" }), "new", "/who")
    -- someone met there: their nameplate moves nothing either
    M.__units.nameplate1 = unitRow{ name = "Zultarget", guid = "Player-1-target" }
    tick(7200)
    assertEqual(Capture.FromUnit("nameplate1", "nameplate"), "excluded")
    assertEqual(Store.Person(Store.Key("Zultarget", "Argent Dawn")).lastSeen, T0)
    -- outside the gates, and with the switch off, a nameplate counts
    M.__context.zone = "Durotar"
    assertEqual(Capture.FromUnit("nameplate1", "nameplate"), "new")
    M.__context.zone = "Orgrimmar"
    NS.db.profile.capture.skipCapitalPlates = false
    assertEqual(Capture.FromUnit("nameplate1", "nameplate"), "new")
    -- Record in capital cities off wins over both
    NS.db.profile.capture.capitals = false
    assertEqual(Capture.FromUnit("target", "target"), "excluded")
    -- the zone list too
    NS.db.profile.capture.capitals, NS.db.profile.capture.zones = true, { "Orgrimmar" }
    assertEqual(Capture.FromUnit("target", "target"), "excluded")
end))

test("capture_capital_nearby_inspect: a stranger's nameplate in a capital is not inspected, a known player's is", function()
    local iNS, m = T.enableAddon()
    m.__context.zone = "Orgrimmar"
    m.__units.nameplate1 = unitRow{ ilvl = 600 }
    m.__notified = {}
    m.__fireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    for _ = 1, 3 do m.__fireTimers() end
    local key = iNS.Store.Key("Dae'gun", "Argent Dawn")
    assertEqual(#m.__notified, 0, "nobody the store does not know is inspected")
    assertEqual(iNS.Store.Person(key), nil, "and nobody is made")
    iNS.Store.Record{ name = "Dae'gun", realm = "Argent Dawn", guid = "Player-1-0A", zone = "Durotar",
        source = "target", t = 1000 }
    m.__fireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    for _ = 1, 3 do m.__fireTimers() end
    -- red under: IsExcluded answering for the nameplate rule (the nearby turn drops everyone noted)
    assertEqual(#m.__notified, 1, "a known one is")
    assertEqual(iNS.Store.Person(key).lastSeen, 1000, "with no sighting from the nameplate")
end)

test("capture_zone_list", fresh(function()
    NS.db.profile.capture.zones = { "Elwynn Forest", "  Deadwind Pass " }
    assertTrue(Capture.IsExcluded("elwynn forest"))
    assertTrue(Capture.IsExcluded("Deadwind Pass"))
    assertFalse(Capture.IsExcluded("Westfall"))
    assertFalse(Capture.IsExcluded(nil), "no zone is never excluded")
    M.__units.target = unitRow()
    assertEqual(Capture.FromUnit("target", "target"), "excluded")
    M.__context.zone = "Westfall"
    assertEqual(Capture.FromUnit("target", "target"), "new")
    assertEqual(Capture.FromWho({ name = "Zul", level = 10, zone = "Deadwind Pass" }), "excluded")
    -- the list holds even with capitals on, and a changed list is read at once
    NS.db.profile.capture.zones = { "Orgrimmar" }
    assertTrue(Capture.IsExcluded("Orgrimmar"))
    assertFalse(Capture.IsExcluded("Deadwind Pass"))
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
    iNS.Store.Record{ name = "Oldtimer", level = 10, zone = "Westfall", source = "who", t = now - 40 * DAY }
    iNS.Store.Record{ name = "Newcomer", level = 10, zone = "Westfall", source = "who", t = now - DAY }
    local old, recent = iNS.Store.Key("Oldtimer"), iNS.Store.Key("Newcomer")
    assertTrue(#m.__timers() >= 1, "the stand-up armed the prune")
    for _ = 1, 50 do
        if m.__fireTimers() == 0 then break end
    end
    local n = 0
    for _ in iNS.Store.Sightings(old) do n = n + 1 end
    assertEqual(n, 0, "the 40-day-old sighting was pruned")
    assertTrue(iNS.Store.Person(old) ~= nil, "the person outlives the sighting (365 days)")
    n = 0
    for _ in iNS.Store.Sightings(recent) do n = n + 1 end
    assertEqual(n, 1, "yesterday's sighting stays")
    assertEqual(m.__fireTimers(), 0, "a finished prune arms nothing more")
end)
