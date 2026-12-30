-- tests/test_store.lua — modules/Store.lua: the person key, the sighting record and its cooldown,
-- retention (prune, caps), forget and purge, and the packed encoding (spec §6.2-§6.5, BW-STORE).
local T = _G.BW_TEST
local NS = T.NS
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store = NS.Store
local DAY, T0 = 86400, 1800000000

-- Each case runs against a fresh, empty store root; the shared one is put back after.
local function fresh(fn)
    return function()
        local before = Store.Attach({})
        local ok, err = pcall(fn)
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function sighting(over)
    local s = { name = "Dae'gun", realm = "Argent Dawn", level = 70, guild = "Night Watch", race = "Orc",
        class = "WARRIOR", sex = 2, zone = "Orgrimmar", subzone = "Valley of Honor", source = "who", t = T0 }
    for k, v in pairs(over or {}) do s[k] = v end
    return s
end

local function count(key)
    local n = 0
    for _ in Store.Sightings(key) do n = n + 1 end
    return n
end

local function pruneAll(now)
    for _ = 1, 1000 do
        if Store.Prune(now, 1000) then return end
    end
    error("Prune never finished")
end

test("store_record_new", fresh(function()
    local got
    local target = NS.NewBusTarget()
    target:RegisterMessage(NS.MSG.PERSON_UPDATED, function(_, key) got = key end)
    assertEqual(Store.Record(sighting()), "new")
    target:UnregisterAllMessages()
    local key = Store.Key("Dae'gun", "Argent Dawn")
    assertEqual(got, key, "PERSON_UPDATED carries the key")
    local p = Store.Person(key)
    assertTrue(p ~= nil, "the person exists")
    assertEqual(p.name, "Dae'gun")
    assertEqual(p.level, 70)
    assertEqual(p.firstSeen, T0)
    assertEqual(p.firstLevel, 70)
    assertEqual(p.lastSeen, T0)
    assertEqual(p.lastZone, "Orgrimmar")
    assertEqual(p.class, "WARRIOR")
    assertEqual(count(key), 1)
    local it = Store.Sightings(key)
    local s = it()
    assertEqual(s.zone, "Orgrimmar")
    assertEqual(s.subzone, "Valley of Honor")
    assertEqual(s.source, "who")
    assertEqual(s.guild, "Night Watch")
end))

test("store_cooldown_same_zone_1h", fresh(function()
    assertEqual(Store.Record(sighting{ t = T0 }), "new")
    assertEqual(Store.Record(sighting{ t = T0 + 3599, source = "nameplate" }), "deduped",
        "sources dedupe together inside the hour")
    assertEqual(Store.Record(sighting{ t = T0 + 3600 }), "new", "the hour has passed")
    assertEqual(count(Store.Key("Dae'gun", "Argent Dawn")), 2)
end))

test("store_level_change_breaks_cooldown", fresh(function()
    Store.Record(sighting{ t = T0 })
    assertEqual(Store.Record(sighting{ t = T0 + 60, level = 71 }), "new")
    local p = Store.Person(Store.Key("Dae'gun", "Argent Dawn"))
    assertEqual(p.level, 71)
    assertEqual(#p.levels, 2, "both levels are milestones")
    assertEqual(p.levels[2][2], 71)
    assertEqual(Store.Record(sighting{ t = T0 + 120, level = false }), "deduped", "an unknown level is no change")
end))

test("store_guild_change_breaks_cooldown", fresh(function()
    Store.Record(sighting{ t = T0 })
    assertEqual(Store.Record(sighting{ t = T0 + 60, guild = "Iron Wolves" }), "new")
    assertEqual(Store.Record(sighting{ t = T0 + 120, guild = "" }), "new", "leaving the guild is a change")
    assertEqual(Store.Record(sighting{ t = T0 + 180, guild = false }), "deduped", "an unknown guild is no change")
    local p = Store.Person(Store.Key("Dae'gun", "Argent Dawn"))
    assertEqual(p.guild, "")
    assertEqual(#p.guilds, 3)
end))

test("store_lastseen_updates_when_deduped", fresh(function()
    Store.Record(sighting{ t = T0 })
    local got
    local target = NS.NewBusTarget()
    target:RegisterMessage(NS.MSG.PERSON_UPDATED, function(_, key) got = key end)
    assertEqual(Store.Record(sighting{ t = T0 + 900, source = "mouseover" }), "deduped")
    target:UnregisterAllMessages()
    local key = Store.Key("Dae'gun", "Argent Dawn")
    assertEqual(Store.Person(key).lastSeen, T0 + 900)
    assertEqual(got, key, "a dedupe still reports the change")
    assertEqual(count(key), 1)
end))

test("store_zone_change_records", fresh(function()
    Store.Record(sighting{ t = T0 })
    assertEqual(Store.Record(sighting{ t = T0 + 60, zone = "Durotar", subzone = "Razor Hill" }), "new")
    local key = Store.Key("Dae'gun", "Argent Dawn")
    assertEqual(Store.Person(key).lastZone, "Durotar")
    assertEqual(Store.Record(sighting{ t = T0 + 120 }), "deduped",
        "back in a zone already seen inside the hour")
    assertEqual(Store.Person(key).lastZone, "Orgrimmar", "last seen follows even a dedupe")
    assertEqual(count(key), 2)
end))

test("key_normalization_sources", fresh(function()
    local key = Store.Key("Dae'gun", "Argent Dawn")
    if NS.Compat.RegionalNames() then
        assertEqual(Store.Key("dae'gun", nil), key)
        return
    end
    -- a unit (name, realm with a space), a /who row and a chat link ("Name-Realm"), a typed name
    assertEqual(Store.Key("Dae'gun-ArgentDawn"), key, "the /who and chat-link form")
    assertEqual(Store.Key(" dae'gun ", "argentdawn"), key, "whitespace and case")
    assertEqual(Store.Key("DAE'GUN", "Argent-Dawn"), key, "a hyphen in the realm")
    -- the player's own realm, filled in when a source gives none
    local own = Store.Key("Zul", nil)
    assertEqual(Store.Key("Zul", NS.Compat.RealmKey()), own)
    assertEqual(Store.Key("Zul-" .. NS.Compat.RealmKey()), own)
    assertTrue(own:find("-", 1, true) ~= nil, "a single-realm result still carries the realm")
    -- accented letters fold like ASCII ones
    assertEqual(Store.Key("élise", "Argent Dawn"), Store.Key("Élise", "Argent Dawn"))
    assertEqual(Store.Key("ÉLISE", "Argent Dawn"), Store.Key("Élise", "Argent Dawn"))
    -- nothing to key
    assertEqual(Store.Key(nil), nil)
    assertEqual(Store.Key("   "), nil)
    assertEqual(Store.Key(T.secret("Dae'gun")), nil, "a secret name is never keyed")
    -- the regional-names client keys the whole name and ignores any realm
    local saved = T.mocks.RegionalUniqueNamesEnabled
    T.mocks.RegionalUniqueNamesEnabled = function() return true end
    local ok, err = pcall(function()
        local whole = Store.Key("Traxex Silentshot")
        assertEqual(Store.Key("  traxex   silentshot ", "PvE"), whole)
        assertEqual(Store.Key("TRAXEX SILENTSHOT"), whole)
    end)
    T.mocks.RegionalUniqueNamesEnabled = saved
    if not ok then error(err, 0) end
end))

test("store_guid_name_merge", fresh(function()
    -- /who gives a name only; a nameplate later gives the GUID with the same name: one person
    Store.Record(sighting{ source = "who", t = T0 })
    Store.Record(sighting{ source = "nameplate", guid = "Player-1-0A", realm = "ArgentDawn", t = T0 + 4000,
        zone = "Durotar" })
    local key = Store.Key("Dae'gun", "Argent Dawn")
    local p = Store.Person(key)
    assertEqual(p.guid, "Player-1-0A")
    assertEqual(Store.KeyForGUID("Player-1-0A"), key)
    assertEqual(count(key), 2)
    -- a GUID-only report reaches the same person
    assertEqual(Store.Record{ guid = "Player-1-0A", source = "target", zone = "Durotar", t = T0 + 4100 }, "deduped")
    local people = Store.Stats().people
    assertEqual(people, 1)
end))

test("store_prune_90d", fresh(function()
    Store.Record(sighting{ t = T0 })
    Store.Record(sighting{ t = T0 + 20 * DAY })
    local key = Store.Key("Dae'gun", "Argent Dawn")
    pruneAll(T0 + 91 * DAY)
    assertEqual(count(key), 1, "the 91-day-old sighting went, the 71-day-old stayed")
    assertTrue(Store.Person(key) ~= nil, "the summary outlives its sightings")
    pruneAll(T0 + 120 * DAY)
    assertEqual(count(key), 0)
    assertEqual(Store.Person(key).firstLevel, 70, "first seen and level kept")
end))

test("store_prune_keeps_noted_people", fresh(function()
    Store.Record(sighting{ t = T0 })
    Store.Record(sighting{ name = "Tagged", t = T0 })
    Store.Record(sighting{ name = "Plain", t = T0 })
    local noted, tagged, plain = Store.Key("Dae'gun", "Argent Dawn"), Store.Key("Tagged", "Argent Dawn"),
        Store.Key("Plain", "Argent Dawn")
    Store.SetNote(noted, "Great healer")
    Store.AddTag(tagged, "Rude", "bad")
    pruneAll(T0 + 400 * DAY)
    assertTrue(Store.Person(noted) ~= nil, "a note keeps the person")
    assertEqual(Store.Person(noted).note, "Great healer")
    assertTrue(Store.Person(tagged) ~= nil, "a tag keeps the person")
    assertEqual(Store.Person(tagged).tags[1].text, "Rude")
    assertEqual(Store.Person(plain), nil)
    Store.RemoveTag(tagged, 1)
    assertEqual(#Store.Person(tagged).tags, 0)
    Store.MarkContacted(noted, T0 + 5)
    assertEqual(Store.Person(noted).contacted, T0 + 5)
end))

test("store_people_365d", fresh(function()
    Store.Record(sighting{ t = T0 })
    local key = Store.Key("Dae'gun", "Argent Dawn")
    pruneAll(T0 + 364 * DAY)
    assertTrue(Store.Person(key) ~= nil, "seen 364 days ago: kept")
    pruneAll(T0 + 366 * DAY)
    assertEqual(Store.Person(key), nil, "seen 366 days ago: pruned")
    assertEqual(Store.Stats().people, 0)
end))

test("store_per_person_cap_50", fresh(function()
    local key = Store.Key("Dae'gun", "Argent Dawn")
    for i = 1, 60 do
        Store.Record(sighting{ t = T0 + i * 3600 })
    end
    assertEqual(count(key), 50)
    local newest = Store.Sightings(key)()
    assertEqual(newest.t, T0 + 60 * 3600, "newest first")
    local oldest
    for s in Store.Sightings(key) do oldest = s end
    assertEqual(oldest.t, T0 + 11 * 3600, "the ten oldest were dropped")
end))

test("store_global_cap_drops_oldest", fresh(function()
    local saved = Store.GLOBAL_CAP
    Store.GLOBAL_CAP = 30
    local ok, err = pcall(function()
        for i = 1, 40 do
            Store.Record(sighting{ name = "P" .. string.char(96 + (i % 20) + 1), t = T0 + i * 7200 })
        end
        pruneAll(T0 + 41 * 7200)
        assertEqual(Store.Stats().sightings, 30)
        for _, n in ipairs({ "Pb", "Pc" }) do
            for s in Store.Sightings(Store.Key(n, "Argent Dawn")) do
                assertTrue(s.t > T0 + 10 * 7200, "an oldest sighting survived the cap")
            end
        end
    end)
    Store.GLOBAL_CAP = saved
    if not ok then error(err, 0) end
end))

test("store_people_cap_drops_least_recent: the person summaries have a cap of their own (BetterWho#3)", fresh(function()
    local saved = Store.PEOPLE_CAP
    Store.PEOPLE_CAP = 3
    local ok, err = pcall(function()
        -- six people, each last seen a day apart, inside Keep people for; the oldest has a note
        for i = 1, 6 do Store.Record(sighting{ name = "Q" .. i, t = T0 + i * DAY }) end
        local key = function(i) return Store.Key("Q" .. i, "Argent Dawn") end
        Store.SetNote(key(1), "keep me")
        pruneAll(T0 + 7 * DAY)
        -- red under: summaries bounded by time alone (all six kept)
        assertEqual(Store.Stats().people, 3, "down to the cap")
        assertTrue(Store.Person(key(1)) ~= nil, "a note keeps the person past the cap")
        assertTrue(Store.Person(key(6)) ~= nil and Store.Person(key(5)) ~= nil, "the most recently seen stay")
        for i = 2, 4 do assertEqual(Store.Person(key(i)), nil, "Q" .. i .. ", seen longest ago, went") end
    end)
    Store.PEOPLE_CAP = saved
    if not ok then error(err, 0) end
end))

test("store_people_cap_with_global_cap: both caps over trims sightings only as far as the global cap needs (BetterWho#3)",
    fresh(function()
        local saved = { Store.PEOPLE_CAP, Store.GLOBAL_CAP }
        Store.PEOPLE_CAP, Store.GLOBAL_CAP = 4, 12
        local ok, err = pcall(function()
            -- R1 and R2 were last met longest ago (day 5, two sightings each); R3 to R6 have five old sightings
            -- (day 1) and one new (day 6). 28 sightings, 6 people: both caps over. The people cap drops R1 and
            -- R2, whose sightings are newer than the old ones the global cap wants gone.
            for i = 1, 2 do
                for j = 1, 2 do Store.Record(sighting{ name = "R" .. i, t = T0 + 5 * DAY + (i * 2 + j) * 7200 }) end
            end
            for i = 3, 6 do
                for j = 1, 5 do
                    Store.Record(sighting{ name = "R" .. i, zone = "Zone" .. j, t = T0 + DAY + (i * 5 + j) * 3600 })
                end
                Store.Record(sighting{ name = "R" .. i, zone = "Late", t = T0 + 6 * DAY + i * 3600 })
            end
            pruneAll(T0 + 7 * DAY)
            local st = Store.Stats()
            assertEqual(st.people, 4, "the people cap")
            -- red under: the global cap's cutoff measured before the people cap dropped two people's sightings
            assertEqual(st.sightings, 12, "the global cap, and no further")
        end)
        Store.PEOPLE_CAP, Store.GLOBAL_CAP = saved[1], saved[2]
        if not ok then error(err, 0) end
    end))

test("store_people_cap_all_kept: people with notes over both caps still end the prune (review of BetterWho#3)",
    fresh(function()
        local saved = { Store.PEOPLE_CAP, Store.GLOBAL_CAP }
        Store.PEOPLE_CAP, Store.GLOBAL_CAP = 2, 3
        local ok, err = pcall(function()
            for i = 1, 3 do
                for j = 1, 2 do Store.Record(sighting{ name = "N" .. i, zone = "Z" .. j, t = T0 + i * DAY + j * 3600 }) end
                Store.SetNote(Store.Key("N" .. i, "Argent Dawn"), "noted")
            end
            -- red under: a restarted pass that takes the people cap again and again, never the global cap
            pruneAll(T0 + 5 * DAY)
            local st = Store.Stats()
            assertEqual(st.people, 3, "a note keeps everyone, over the people cap")
            assertEqual(st.sightings, 3, "the global cap still applies")
        end)
        Store.PEOPLE_CAP, Store.GLOBAL_CAP = saved[1], saved[2]
        if not ok then error(err, 0) end
    end))

test("store_forget", fresh(function()
    Store.Record(sighting{ guid = "Player-1-0A" })
    local key = Store.Key("Dae'gun", "Argent Dawn")
    Store.SetNote(key, "kept by prune, not by forget")
    local got = "none"
    local target = NS.NewBusTarget()
    target:RegisterMessage(NS.MSG.PERSON_UPDATED, function(_, k) got = k end)
    assertTrue(Store.Forget(key))
    target:UnregisterAllMessages()
    assertEqual(got, key)
    assertEqual(Store.Person(key), nil)
    assertEqual(count(key), 0)
    assertEqual(Store.KeyForGUID("Player-1-0A"), nil)
    assertFalse(Store.Forget(key), "forgetting twice answers false")
end))

test("store_purge", fresh(function()
    Store.Record(sighting())
    Store.Record(sighting{ name = "Other" })
    local key = Store.Key("Dae'gun", "Argent Dawn")
    Store.AddTag(key, "Friend", "good")
    table.insert(Store.RecentSearches(true), { text = "n-Other", t = T0 })
    Store.SavedSearches().list[1] = { id = 1, name = "Other", terms = { "n-Other" } }
    Store.Purge()
    local st = Store.Stats()
    assertEqual(st.sightings, 0)
    assertEqual(st.people, 1, "the tagged person keeps the tag")
    assertEqual(Store.Person(key).tags[1].text, "Friend")
    assertEqual(#Store.Person(key).levels, 0, "the history went")
    assertEqual(Store.Person(Store.Key("Other", "Argent Dawn")), nil)
    assertEqual(Store.Record(sighting{ t = T0 + 10 }), "new", "records again after a purge")
    -- red under: the name a recent search held outliving the history
    assertEqual(#Store.RecentSearches(), 0, "the recent searches went: they can hold names")
    assertEqual(Store.SavedSearches().list[1].name, "Other", "a saved search stays")
end))

test("store_encode_roundtrip", fresh(function()
    local full = { t = T0 + 12345, zone = "Orgrimmar", subzone = "Valley of Honor", level = 90,
        guild = "Night Watch", source = "inspect", by = "Testchar - Testrealm" }
    local packed = Store.Pack(full)
    assertEqual(type(packed), "string")
    assertTrue(#packed < 30, "packed short: " .. packed)
    local back = Store.Unpack(packed)
    for k, v in pairs(full) do assertEqual(back[k], v, k) end
    local sparse = { t = T0, zone = "Stormwind City", source = "who", guild = "" }
    back = Store.Unpack(Store.Pack(sparse))
    assertEqual(back.t, T0)
    assertEqual(back.zone, "Stormwind City")
    assertEqual(back.subzone, nil)
    assertEqual(back.level, nil)
    assertEqual(back.guild, "", "guildless survives as guildless")
    assertEqual(back.source, "who")
    for _, src in ipairs({ "who", "nameplate", "target", "mouseover", "group", "inspect" }) do
        assertEqual(Store.Unpack(Store.Pack{ t = T0, source = src }).source, src)
    end
    assertEqual(Store.Unpack("garbage"), nil)
end))

test("store: a secret name or an unknown source is skipped, a secret field is dropped", fresh(function()
    assertEqual(Store.Record(sighting{ name = T.secret("Dae'gun") }), "skipped")
    assertEqual(Store.Record(sighting{ source = "addon" }), "skipped")
    assertEqual(Store.Record(sighting{ t = false }), "skipped")
    assertEqual(Store.Record(sighting{ level = T.secret(70), guild = T.secret("x") }), "new")
    local p = Store.Person(Store.Key("Dae'gun", "Argent Dawn"))
    assertEqual(p.level, nil)
    assertEqual(p.guild, nil)
end))

test("store: a walk stepped by the library visits every person in chunks and reports done", fresh(function()
    for i = 1, 5 do Store.Record(sighting{ name = "P" .. string.char(96 + i), t = T0 + i }) end
    Store.Record(sighting{ name = "Pa", t = T0 + 9000, zone = "Durotar" })
    local seen, kept, total = 0, 0, nil
    local walker = Store.Walker(function(s) return s.zone == "Orgrimmar" end)
    NS.Reads.New({ name = "test", step = function(budgetMs)
        local chunk, done = walker.Process(budgetMs, function(c) seen = seen + #c end)
        kept = kept + #chunk
        return done
    end, done = function() total = kept end }).Start()
    assertEqual(total, nil, "never a step in the frame that asked")
    for _ = 1, 20 do if total then break end T.mocks.__fireTimers() end
    assertEqual(total, 5)
    assertEqual(seen, 5)
end))

-- ── the lifetime count and the player's own characters (the UX redesign's F2) ─────────────────

test("store_seen_lifetime: each stored sighting raises Times seen by one, a deduped one does not", fresh(function()
    local key = Store.Key("Dae'gun", "Argent Dawn")
    assertEqual(Store.SeenCount(key), 0, "nobody yet")
    assertEqual(Store.SeenCount(nil), 0)
    Store.Record(sighting())
    -- red under: a count raised on every report
    assertEqual(Store.Record(sighting{ t = T0 + 60 }), "deduped")
    assertEqual(Store.SeenCount(key), 1, "inside the cooldown it is the same sighting")
    Store.Record(sighting{ t = T0 + 2 * 3600 })
    assertEqual(Store.SeenCount(key), 2)
    Store.SetNote("Notedonly-argentdawn", "hello")
    assertEqual(Store.SeenCount("Notedonly-argentdawn"), 0, "a note is not a sighting")
end))

test("store_seen_kept: the count outlives the per-person cap and the prune, and goes with Forget and Purge", fresh(function()
    local key = Store.Key("Dae'gun", "Argent Dawn")
    for i = 1, 60 do Store.Record(sighting{ t = T0 + i * 3600 }) end
    assertEqual(count(key), 50, "the cap holds the rows")
    -- red under: a count read off the kept rows
    assertEqual(Store.SeenCount(key), 60, "the count does not follow the cap")
    pruneAll(T0 + 100 * DAY)
    assertEqual(count(key), 0, "every row is too old")
    assertEqual(Store.SeenCount(key), 60, "nor the prune")
    Store.Forget(key)
    assertEqual(Store.SeenCount(key), 0)
    Store.Record(sighting{ t = T0 + 101 * DAY })
    assertEqual(Store.SeenCount(key), 1, "met again after Forget: from one")
    Store.SetNote(key, "kept")
    Store.Purge()
    assertTrue(Store.Person(key) ~= nil, "the note keeps the person")
    assertEqual(Store.SeenCount(key), 0, "the purge takes the count")
end))

test("store_seen_overlay: test mode reads the sample root's count while the capture counts on the real one", fresh(function()
    local key = Store.Key("Dae'gun", "Argent Dawn")
    Store.Record(sighting())
    local was = Store.Overlay({ people = { [key] = { key = key, seen = 7, levels = {}, guilds = {} } } })
    local ok, err = pcall(function()
        Store.Record(sighting{ t = T0 + 2 * 3600 })
        assertEqual(Store.SeenCount(key), 7, "the window reads the sample")
    end)
    Store.Overlay(was)
    if not ok then error(err, 0) end
    assertEqual(Store.SeenCount(key), 2, "the real count went up")
end))

test("store_stats_inspect: the size estimate counts a stored inspect", fresh(function()
    Store.Record(sighting())
    local before = Store.Stats().bytes
    local link = "|cffa335ee|Hitem:19019::::::::60:::::|h[Crown]|h|r"
    Store.SetInspect({ name = "Dae'gun", realm = "Argent Dawn" }, { t = T0, items = { [1] = link } })
    assertTrue(Store.Stats().bytes >= before + #link, "the link's bytes are in it")
    before = Store.Stats().bytes
    Store.AddContact({ name = "Dae'gun", realm = "Argent Dawn" }, { t = T0, kind = "trade", out = true })
    assertTrue(Store.Stats().bytes > before, "and a contact's")
end))

test("store_charclass_person: a character that never logged in with the addon takes the class it was seen with", fresh(function()
    local me = NS.Compat.RegionalNames() and "Mina Redfern" or "Mina - Argent Dawn"
    assertEqual(Store.CharClass(me), nil)
    Store.Record(NS.Compat.RegionalNames() and sighting{ name = me, class = "DRUID" }
        or sighting{ name = "Mina", realm = "Argent Dawn", class = "DRUID" })
    -- red under: the login stamp alone
    assertEqual(Store.CharClass(me), "DRUID")
    Store.SetCharClass(me, "MAGE")
    assertEqual(Store.CharClass(me), "MAGE", "the stamp of its own login wins")
end))

test("store_charclass: the player's character is stamped at login with its class", function()
    local iNS = T.enableAddon()
    local me = iNS.Compat.CharacterKey()
    assertTrue(me ~= nil, "the character has a key")
    local _, token = T.mocks.UnitClass("player")
    -- red under: no stamp at login
    assertEqual(iNS.Store.CharClass(me), token)
    assertEqual(iNS.db.global.charClass[me], token, "account-wide")
    assertEqual(iNS.Store.CharClass("Nobody"), nil)
    assertEqual(iNS.Store.CharClass(nil), nil)
    iNS.Store.SetCharClass(me, T.secret("MAGE"))
    assertEqual(iNS.Store.CharClass(me), token, "a secret class changes nothing")
    iNS.Store.Purge()
    assertEqual(iNS.Store.CharClass(me), token, "the player's own characters are not history")
end)
