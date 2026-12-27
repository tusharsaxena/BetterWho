-- tests/test_contacts.lua: modules/Contacts.lua, modules/StoreContacts.lua and core/CompatContact.lua: the
-- whispers, invites, trades and duels with a player, each with its time, direction and place, and never a word.
local T = _G.BW_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local T0, DAY = 1800000000, 86400
local A, B = "Player-1-0A", "Player-1-0B"
-- Dae'gun as chat names him on each client, and as a unit gives his two names.
local NAME = T.forever and "Dae'gun Sunforge" or "Dae'gun-ArgentDawn"
local SECOND = T.forever and "Sunforge" or "Argent Dawn"

-- Each case: an addon of its own, logged in, its clock held, the player in Westfall.
local function world(fn)
    return function()
        local NS, m = T.enableAddon({ mock = function(m)
            if T.forever then m.RegionalUniqueNamesEnabled = function() return true end end
        end })
        local clock = T0
        NS.Groups.now = function() return clock end
        NS.CardData.now = NS.Groups.now
        m.__context.zone, m.__context.subZone = "Westfall", "Moonbrook"
        m.__context.faction = "Horde"   -- Dae'gun's side
        m.__players[A] = { class = "Warrior", token = "WARRIOR", race = "Orc", sex = 2, name = "Dae'gun",
            realm = T.forever and "" or "ArgentDawn" }
        local w = { NS = NS, m = m, key = NS.Store.Key(NAME) }
        function w.tick(s) clock = clock + s end
        function w.whisper(event, name, guid, flags, text)
            m.__fireEvent(event, text or "a word", name, "", "", name, flags or "", 0, 0, "", 0, 1, guid, 0)
        end
        function w.duel(...) m.StartDuel(...) m.__fireHooks("StartDuel", ...) end   -- the client's, then its post-hooks
        function w.list() return NS.Store.Contacts(w.key) end
        fn(w)
        NS.Window.Hide()
    end
end

local IN, OUT = "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM"

test("contacts_whisper: both directions of a talk are one entry with a count, and no word of it is kept", world(function(w)
    w.whisper(IN, NAME, A)
    w.tick(60)
    w.whisper(OUT, NAME, A)
    w.tick(240)
    w.whisper(IN, NAME, A)
    local list = w.list()
    assertEqual(#list, 1)
    local c = list[1]
    assertEqual(c.kind .. c.sent .. c.received, "whisper12")
    assertEqual(c.t, T0, "when it began")
    assertEqual(c.last, T0 + 300)
    assertEqual(c.zone .. "/" .. c.sub, "Westfall/Moonbrook")
    -- five minutes of silence end the talk
    w.tick(w.NS.Store.CONTACT_BURST)
    w.whisper(OUT, NAME, A)
    list = w.list()
    assertEqual(#list, 2)
    assertEqual(list[1].sent, 1, "newest first")
    local function words(v)
        if type(v) == "table" then
            for k, x in pairs(v) do
                if words(k) or words(x) then return true end
            end
        end
        return type(v) == "string" and v:find("a word", 1, true) ~= nil
    end
    assertFalse(words(w.NS.db.global), "no word saved")
end))

test("contacts_person: someone unknown is made with who they are, and it is no sighting", world(function(w)
    w.whisper(IN, NAME, A)
    local Store = w.NS.Store
    local p = Store.Person(w.key)
    assertEqual(p.class .. p.race .. p.sex, "WARRIOROrc2")
    assertEqual(p.guid, A)
    assertEqual(Store.KeyForGUID(A), w.key)
    assertEqual(p.realm, not T.forever and "ArgentDawn" or nil)
    assertEqual(Store.SeenCount(w.key), 0)
    assertEqual(Store.Sightings(w.key)(), nil)
    assertEqual(p.lastSeen, nil)
    assertEqual(p.firstSeen, T0)
    assertEqual(p.contacted, nil, "the recruit whisper's own mark")
    -- someone known already keeps what is known
    Store.Record({ name = "Zul", realm = "Argent Dawn", level = 60, zone = "Durotar", source = "who", t = T0 - DAY })
    local zul = Store.Key("Zul", "Argent Dawn")
    w.whisper(OUT, T.forever and "Zul" or "Zul-ArgentDawn", nil)
    assertEqual(Store.Person(zul).firstSeen, T0 - DAY)
    assertEqual(Store.Person(zul).lastSeen, T0 - DAY)
    assertEqual(#Store.Contacts(zul), 1)
end))

test("contacts_prune: with In contact with you off, a contact lengthens nobody's stay", world(function(w)
    w.NS.db.global.retention.keep.contact = false
    local Store = w.NS.Store
    local days = w.NS.db.global.retention.peopleDays
    local function prune(t) repeat until Store.Prune(t, 1000) end
    w.whisper(IN, NAME, A)
    Store.Record({ name = "Zul", realm = "Argent Dawn", zone = "Durotar", source = "who", t = T0 })
    local zul = Store.Key("Zul", "Argent Dawn")
    prune(T0 + DAY)
    -- red under: a person nobody saw taken for one last met in 1970
    assertTrue(Store.Person(w.key) ~= nil)
    w.tick((days - 1) * DAY)
    w.whisper(IN, NAME, A)
    w.whisper(IN, T.forever and "Zul" or "Zul-ArgentDawn", nil)
    prune(T0 + (days + 1) * DAY)
    assertEqual(Store.Person(w.key), nil)
    assertEqual(Store.Person(zul), nil)
end))

test("contacts_skipped: secrets, a game master, Battle.net, yourself and a stood-down addon", world(function(w)
    local S = T.secret
    w.whisper(IN, S(NAME), A)
    w.whisper(IN, NAME, A, "GM")
    w.whisper(IN, NAME, w.m.__playerGUID)
    w.m.__fireEvent("CHAT_MSG_BN_WHISPER", "a word", NAME, "", "", "", "", 0, 0, "", 0, 1, A, 5)
    w.m.__fireEvent("PARTY_INVITE_REQUEST", S(NAME), false, false, false, false, false, false, S(A), false)
    w.m.__fireEvent("CHAT_MSG_SYSTEM", S("You have invited " .. NAME .. " to join your group."))
    w.m.__fireEvent("DUEL_REQUESTED", S(NAME))
    w.duel(S("target"), true)
    assertEqual(w.NS.Store.Stats().people, 0)
    -- a secret GUID or text leaves the name, which is enough
    w.whisper(IN, NAME, S(A), "", S("a word"))
    assertEqual(#w.list(), 1)
    assertEqual(w.NS.Store.Person(w.key).guid, nil)
    w.NS.SetByPath("enabled", false)
    w.tick(3600)
    w.whisper(IN, NAME, A)
    w.m.__units.target = { name = "Dae'gun", realm = SECOND, guid = A }
    w.duel("target", true)
    assertEqual(#w.list(), 1)
end))

test("contacts_never_zone: nothing is kept in a zone never recorded, and a capital's choice leaves contacts alone", world(function(w)
    local Store = w.NS.Store
    local function all()
        w.whisper(IN, NAME, A)
        w.whisper(OUT, NAME, A)
        w.m.__fireEvent("PARTY_INVITE_REQUEST", NAME, false, false, false, false, false, false, A, false)
        w.m.__fireEvent("CHAT_MSG_SYSTEM", "You have invited " .. NAME .. " to join your group.")
        w.m.__units.NPC = { name = "Dae'gun", realm = SECOND, guid = A, class = "Warrior", classToken = "WARRIOR" }
        w.m.__fireEvent("TRADE_SHOW")
        w.m.__fireEvent("DUEL_REQUESTED", NAME)
        w.duel(NAME)
    end
    w.NS.SetByPath("capture.zones", { "Westfall" })
    all()
    -- red under: a stranger who whispers made a person of the history there
    assertEqual(Store.Stats().people, 0)
    w.m.__context.zone = "Durotar"
    w.whisper(IN, NAME, A)
    assertEqual(#w.list(), 1)
    w.m.__context.zone = "Westfall"
    w.tick(3600)
    all()
    assertEqual(#w.list(), 1, "nor of someone known")
    w.NS.SetByPath("capture.zones", {})
    w.NS.SetByPath("capture.cities", "lookups")
    w.m.__context.zone = "Orgrimmar"
    w.whisper(IN, NAME, A)
    assertEqual(#w.list(), 2)
end))

test("contacts_invites: one sent once the client says so, one received with who sent it", world(function(w)
    w.m.__fireEvent("CHAT_MSG_SYSTEM", "You have invited " .. NAME .. " to join your group.")
    w.m.__fireEvent("CHAT_MSG_SYSTEM", "Nobody is named " .. NAME .. ".")
    assertEqual(#w.list(), 1)
    assertEqual(w.list()[1].kind .. w.list()[1].sent .. w.list()[1].received, "invite10")
    w.tick(3600)
    -- on Retail a name alone, with the inviter's GUID to tell the realm
    w.m.__fireEvent("PARTY_INVITE_REQUEST", T.forever and NAME or "Dae'gun", false, true, false, false, false, false, A, false)
    assertEqual(#w.list(), 2)
    assertEqual(w.list()[1].kind .. w.list()[1].sent .. w.list()[1].received, "invite01")
end))

test("contacts_trade: a trade that opens, whoever asked", world(function(w)
    w.m.__fireEvent("TRADE_SHOW")
    assertEqual(w.NS.Store.Stats().people, 0, "nobody there to read")
    w.m.__units.NPC = { name = "Dae'gun", realm = SECOND, guid = A, class = "Warrior", classToken = "WARRIOR" }
    w.m.__fireEvent("TRADE_SHOW")
    assertEqual(#w.list(), 1)
    assertEqual(w.list()[1].kind, "trade")
end))

test("contacts_duels: asked by the menu or a typed name, and received", world(function(w)
    w.duel("target", true)
    assertEqual(w.NS.Store.Stats().people, 0, "no target")
    w.duel(NAME)
    assertEqual(w.NS.Store.Stats().people, 0, "a typed name of someone unknown may be a slip")
    w.m.__units.target = { name = "Dae'gun", realm = SECOND, guid = A }
    w.duel("target", true)
    w.tick(400)
    w.duel(NAME)
    w.tick(400)
    w.duel("")
    assertEqual(#w.list(), 3)
    for _, c in ipairs(w.list()) do assertEqual(c.kind .. c.sent .. c.received, "duel10") end
    w.tick(400)
    if not T.forever then
        w.m.C_DuelInfo = { GetDuelerInfo = function() return A, 60 end }
        w.m.__fireEvent("DUEL_REQUESTED", "Dae'gun")
    else
        w.m.__fireEvent("DUEL_TO_THE_DEATH_REQUESTED", NAME)
    end
    assertEqual(w.list()[1].kind .. w.list()[1].sent .. w.list()[1].received, "duel01")
end))

test("contacts_cap: the oldest entries go past the cap, and Purge keeps none", world(function(w)
    local Store = w.NS.Store
    for _ = 1, Store.CONTACTS_CAP + 3 do
        w.tick(1000)
        w.whisper(IN, NAME, A)
    end
    assertEqual(#w.list(), Store.CONTACTS_CAP)
    assertEqual(w.list()[Store.CONTACTS_CAP].t, T0 + 4000)
    Store.SetNote(w.key, "kept")
    Store.Purge()
    assertEqual(#w.list(), 0)
end))

test("contacts_typed_duel: a name typed after /duel finds the person and changes nothing of who they are", world(function(w)
    local Store = w.NS.Store
    local function stored()
        local p = Store.Person(w.key)
        return p.name .. "/" .. tostring(p.realm)
    end
    w.m.__units.target = { name = "Dae'gun", realm = SECOND, guid = A, class = "Warrior", classToken = "WARRIOR" }
    w.NS.Capture.FromUnit("target", "target")
    local was = stored()
    w.duel(NAME:lower())
    -- red under: the name as typed, laid over the client's own
    assertEqual(stored(), was)
    w.tick(400)
    w.duel(NAME:upper())
    assertEqual(stored(), was)
    assertEqual(#w.list(), 2, "both kept")
end))

test("contacts_noted_first: a contact dates someone who was only noted, so the prune does not take them for old", world(function(w)
    local Store = w.NS.Store
    local function prune(t) repeat until Store.Prune(t, 1000) end
    local function noteGone()
        Store.SetNote(w.key, "")
        prune(T0 + 60)
        return Store.Person(w.key)
    end
    Store.SetNote(w.key, "x")
    w.whisper(IN, NAME, A)
    assertEqual(Store.Person(w.key).firstSeen, T0)
    -- red under: a minute-old whisper gone with the note
    assertTrue(noteGone() ~= nil, "noted before the whisper")
    Store.SetNote(w.key, "x")
    Store.Purge()
    w.whisper(IN, NAME, A)
    assertTrue(noteGone() ~= nil, "what Purge kept")
    -- a group from before says when they were met
    Store.Forget(w.key)
    Store.OpenGroup({ name = T.forever and NAME or "Dae'gun", realm = SECOND, guid = A }, T0 - DAY, {})
    w.whisper(IN, NAME, A)
    assertEqual(Store.Person(w.key).firstSeen, T0 - DAY)
end))

test("contacts_overlay: test mode's sample takes none of what happens meanwhile", world(function(w)
    w.NS.ToggleTestMode()
    w.whisper(IN, NAME, A)
    assertEqual(w.NS.Store.Person(w.key), nil)
    w.NS.ToggleTestMode()
    assertEqual(#w.list(), 1)
end))

test("contacts_other_character: what was said with an earlier one is not the new one's", world(function(w)
    w.whisper(IN, NAME, A)
    local Store = w.NS.Store
    Store.SetRating(w.key, 3)
    w.tick(DAY)
    w.whisper(IN, NAME, B)
    local mine = Store.Bearer(Store.Person(w.key))
    assertEqual(mine.contacts, nil)
    assertEqual(#w.list(), 2, "the record itself stands")
end))

test("contacts_faction: nobody of the other faction is made known by a contact, but a member of the group is", world(function(w)
    local m, ctx = w.m, w.m.__context
    ctx.faction = "Alliance"
    local function unit() return { name = "Dae'gun", realm = SECOND, guid = A, class = "Warrior", classToken = "WARRIOR", faction = "Horde" } end
    local function all()
        w.whisper(IN, NAME, A)
        m.__fireEvent("PARTY_INVITE_REQUEST", NAME, false, false, false, false, false, false, A)
        m.__units.NPC = unit()
        m.__fireEvent("TRADE_SHOW")
        m.__units.NPC, m.__units.target = nil, unit()
        m.__fireEvent("DUEL_REQUESTED", NAME)
        w.duel("target")
        m.__units.target = nil
    end
    all()
    -- red under: a side asked of sightings alone
    assertEqual(w.NS.Store.Person(w.key), nil)
    m.__units.party1 = unit()
    ctx.inGroup, ctx.inRaid, ctx.groupSize = true, false, 2
    all()
    ctx.inGroup, ctx.groupSize = false, 0
    local kinds = {}
    for _, c in ipairs(w.list()) do kinds[c.kind] = true end
    assertTrue(kinds.whisper and kinds.invite and kinds.trade and kinds.duel, "a member's are kept")
end))

test("contacts_faction_name: a race whose token both sides share goes by its name", world(function(w)
    if not T.forever then return end
    w.m.__context.faction = "Alliance"
    local real = w.m.GetPlayerInfoByGUID
    local name = "Windshaper Skyborne"
    w.m.GetPlayerInfoByGUID = function() return "Shaman", "SHAMAN", name, "Skyborne", 2, "Dae'gun", "" end
    w.whisper(IN, NAME, A)
    local horde = w.NS.Store.Person(w.key)
    name = "High Order Skyborne"
    w.whisper(IN, NAME, A)
    w.m.GetPlayerInfoByGUID = real
    -- red under: a side asked of the token alone
    assertEqual(horde, nil)
    assertTrue(w.NS.Store.Person(w.key) ~= nil)
end))
