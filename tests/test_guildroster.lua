-- tests/test_guildroster.lua — modules/GuildRoster.lua and the runner's own-guild search (feedback round 4,
-- owner's decision 1): one's own guild by its exact name is read from the guild list, never with /who.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, Runner, Query, GR = NS.Store, NS.WhoRunner, NS.WhoQuery, NS.GuildRoster

local GUILD = "Copper Lanterns"
local client   -- { sent = the /who queries, asked = the roster requests, members, online }

-- A guild list row as GetGuildRosterInfo hands it.
local function member(name, over)
    local m = { name = (T.forever or NS.Compat.IsSecret(name)) and name or name .. "-ArgentDawn", level = 60, class = "Warrior", token = "WARRIOR",
        zone = "Winterspring", online = true, mobile = false }
    for k, v in pairs(over or {}) do m[k] = v end
    return m
end

local FOUR = {
    member("Bram Tolliver"),
    member("Isolde Marsh", { class = "Priest", token = "PRIEST", zone = "Stratholme" }),
    member("Orla Reed", { class = "Druid", token = "DRUID", level = 41 }),
    member("Tam Birch", { online = false }),
}
if not T.forever then for _, m in ipairs(FOUR) do m.name = m.name:gsub(" ", "", 1) end end

local function load(members)
    client.members, client.online = members, 0
    for _, m in ipairs(members) do if m.online == true then client.online = client.online + 1 end end
end

local function update(more) NS.addon.OnGuildRosterUpdate(NS.addon, "GUILD_ROSTER_UPDATE", more) end

local function names()
    local out = {}
    for i, r in ipairs(Runner.Results()) do out[i] = r.name end
    return table.concat(out, ",")
end

-- Each case: in the guild, a clock of its own, a fresh store and a client that lists four members and answers
-- nobody's /who; all put back after.
local function guilded(fn)
    return function()
        local before = Store.Attach({})
        Runner.Stop()
        Runner.Clear()
        local real = { M.C_FriendList, M.C_GuildInfo, M.GetGuildInfo, M.GetNumGuildMembers, M.GetGuildRosterInfo,
            M.SetGuildRosterShowOffline }
        client = { sent = {}, asked = 0, offline = 0 }
        load(FOUR)
        local now = 1000
        client.pass = function(secs) now = now + secs end
        local clock = Runner.UseClock({ now = function() return now end })
        M.C_FriendList = {
            SendWho = function(text) client.sent[#client.sent + 1] = text end,
            SetWhoToUi = function() end,
            GetNumWhoResults = function() return 0, 0 end,
            GetWhoInfo = function() end,
        }
        M.C_GuildInfo = { GuildRoster = function() client.asked = client.asked + 1 end }
        M.GetGuildInfo = function(unit) if unit == "player" then return GUILD, "Member", 3 end end
        M.GetNumGuildMembers = function() return #client.members, client.online, client.online end
        M.SetGuildRosterShowOffline = function() client.offline = client.offline + 1 end
        M.GetGuildRosterInfo = function(i)
            local m = client.members[i]
            if m then
                return m.name, "Member", 3, m.level, m.class, m.zone, "", "", m.online, 0, m.token, 0, 0, m.mobile, false, 0
            end
        end
        local restore = T.kit.installSecretValue(M)
        local ok, err = pcall(fn)
        restore()
        NS.Window.Hide()
        Runner.Stop()
        Runner.Clear()
        assertEqual(client.offline, 0, "the player's show-offline choice is never touched")
        M.C_FriendList, M.C_GuildInfo, M.GetGuildInfo, M.GetNumGuildMembers, M.GetGuildRosterInfo,
            M.SetGuildRosterShowOffline = unpack(real, 1, 6)
        Runner.UseClock(clock)
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

test("guildroster_compat: a member online is a /who row with no race, and a secret one is said to be unread", guilded(function()
    local C = NS.Compat
    assertTrue(C.RequestGuildRoster())
    assertEqual(client.asked, 1)
    local total, online = C.GuildRosterCount()
    assertEqual(total .. "/" .. online, "4/3")
    local r = C.GuildMember(2)
    assertEqual(r.name, T.forever and "Isolde Marsh" or "IsoldeMarsh")
    -- red under: a Forever name cut at a hyphen, or a Retail one that keeps its realm
    assertEqual(r.realm, not T.forever and "ArgentDawn" or nil)
    assertEqual(r.classToken .. r.level .. r.zone .. r.class, "PRIEST60StratholmePriest")
    assertEqual(r.race, nil)
    local none, why = C.GuildMember(4)
    assertEqual(none, nil)
    assertEqual(why, "offline")
    load({ member("Moss", { mobile = true }), member("Fern", { online = T.secret(true) }), member(T.secret("Elm")),
        member("Ash", { zone = T.secret("Durotar") }) })
    assertEqual(select(2, C.GuildMember(1)), "offline", "in the phone app is not in the game")
    assertEqual(select(2, C.GuildMember(2)), "secret")
    assertEqual(select(2, C.GuildMember(3)), "secret")
    assertEqual(C.GuildMember(4).zone, nil, "a secret zone is skipped, the member kept")
    assertEqual(C.GuildMember(9), nil)
    M.C_GuildInfo, M.GetNumGuildMembers, M.GetGuildRosterInfo = nil, nil, nil
    -- red under: a read that calls an absent API
    assertFalse(C.RequestGuildRoster())
    assertEqual((C.GuildRosterCount()), 0)
    assertEqual(C.GuildMember(1), nil)
end))

test("guildroster_covers: only one's own guild by its exact name, with levels or a class besides", guilded(function()
    local function covers(text) return GR.Covers({ Query.Parse(text) }) end
    assertTrue(covers('g-"Copper Lanterns"'))
    assertTrue(covers('g-"copper lanterns" 50-60'))
    assertTrue(covers('g-"Copper Lanterns" c-"' .. NS.Compat.ClassName("MAGE") .. '"'))
    -- red under: a match on part of the name, which /who's g- does
    for _, text in ipairs({ 'g-"Copper"', 'g-"Copper Lanterns II"', 'g-"Copper Lanterns" n-"Bram"', 'g-"Copper Lanterns" r-"Orc"',
        'g-"Copper Lanterns" z-"Durotar"', 'g-"Copper Lanterns" bram', 'g-"Copper Lanterns" c-"mag"', "60", "" }) do
        assertFalse(covers(text), text .. " is a /who")
    end
    local own = Query.Parse('g-"Copper Lanterns"')
    assertTrue(GR.Covers({ own, Query.Parse('g-"Copper Lanterns" 60') }))
    assertFalse(GR.Covers({ own, Query.Parse("60") }), "a list with another search in it is a /who")
    assertFalse(GR.Covers({}))
    M.GetGuildInfo = function() return T.secret(GUILD) end
    assertFalse(covers('g-"Copper Lanterns"'), "a secret guild name is nobody's")
    M.GetGuildInfo = function() return nil end
    assertFalse(covers('g-"Copper Lanterns"'), "in no guild")
end))

test("guildroster_search: the list is asked for, shown when it comes, and each member online is a sighting", guilded(function()
    local isolde = T.forever and "Isolde Marsh" or "IsoldeMarsh"
    local realm = not T.forever and "ArgentDawn" or nil
    Store.Record{ name = isolde, realm = realm, race = "Dwarf", level = 59, zone = "Ironforge", source = "target", t = 1000 }
    local done = 0
    local target = NS.NewBusTarget()
    target:RegisterMessage(NS.MSG.WHO_DONE, function() done = done + 1 end)
    -- red under: a /who for the player's own guild
    assertTrue(Runner.Start('g-"Copper Lanterns"'))
    assertEqual(#client.sent, 0, "no /who")
    assertEqual(client.asked, 1)
    local st = Runner.State()
    assertTrue(st.running and st.asking)
    assertFalse(st.ready)
    assertFalse(Runner.Continue())
    assertEqual(#Runner.Results(), 0, "what the client holds may be old until the update")
    update(false)
    target:UnregisterAllMessages()
    st = Runner.State()
    assertFalse(st.running or st.asking)
    assertEqual(done, 1)
    assertEqual(st.fromRoster, "all")
    assertEqual(st.found, 3)
    assertEqual(names(), T.forever and "Bram Tolliver,Isolde Marsh,Orla Reed" or "BramTolliver,IsoldeMarsh,OrlaReed")
    local r = Runner.Results()[2]
    assertEqual(r.guild, GUILD)
    assertEqual(r.zone, "Stratholme")
    -- red under: an empty Race column for someone Better Who knows
    assertEqual(r.race, "Dwarf")
    local p = Store.Person(r.key)
    assertEqual(p.level, 60)
    local first = Store.Sightings(r.key)()
    assertEqual(first.source .. first.zone, "whoStratholme")
    assertEqual(Store.Person(Store.Key(T.forever and "Tam Birch" or "TamBirch", realm)), nil, "offline: not seen")
    assertEqual(NS.Saved.Recent()[1].found, 3, "a recent search like any other")
    -- levels and a class narrow it
    assertTrue(Runner.Start('g-"Copper Lanterns" 50-60 c-"' .. NS.Compat.ClassName("PRIEST") .. '"'))
    M.__fireTimers()
    assertEqual(names(), isolde)
    assertEqual(Runner.State().fromRoster, "some")
    assertEqual(client.asked, 1, "a list just updated is not asked for again")
    client.pass(60)
    assertTrue(Runner.Start('g-"Copper Lanterns"'))
    assertEqual(client.asked, 2)
end))

test("guildroster_off: with the /who capture off the list is shown and nobody is recorded", guilded(function()
    local cap = NS.db.profile.capture
    local was = cap.who
    cap.who = false
    Runner.Start('g-"Copper Lanterns"')
    update()
    cap.who = was
    assertEqual(#Runner.Results(), 3)
    assertEqual(Store.Person(Runner.Results()[1].key), nil)
end))

test("guildroster_lost: a list that does not come offers /who, sent by a click", guilded(function()
    load({})
    assertTrue(Runner.Start('g-"Copper Lanterns"'))
    update(false)
    assertTrue(Runner.State().asking, "an empty list is not loaded yet")
    M.__fireTimers()
    local st = Runner.State()
    assertTrue(st.running and st.lost and st.canContinue)
    assertFalse(st.asking)
    assertEqual(#client.sent, 0, "the timeout sends nothing")
    assertTrue(Runner.Continue())
    assertEqual(client.sent[1], 'g-"Copper Lanterns"')
    assertFalse(Runner.State().lost)
    -- late, but before the click: still taken
    Runner.Stop()
    client.pass(60)
    assertTrue(Runner.Start('g-"Copper Lanterns"'))
    M.__fireTimers()
    assertTrue(Runner.State().lost)
    load(FOUR)
    update(false)
    assertEqual(Runner.State().found, 3)
    assertFalse(Runner.State().running)
end))

test("guildroster_secret: a list with a member that cannot be read is never called everyone", guilded(function()
    load({ FOUR[1], member(T.secret("Elm")) })
    assertTrue(Runner.Start('g-"Copper Lanterns"'))
    update(false)
    -- red under: the unread member skipped and the rest called everyone
    assertTrue(Runner.State().asking)
    M.__fireTimers()
    assertTrue(Runner.State().lost)
end))

test("guildroster_more: an update that says the client may ask again asks, and counts when no other follows", guilded(function()
    assertTrue(Runner.Start('g-"Copper Lanterns"'))
    update(true)
    assertEqual(client.asked, 2)
    assertTrue(Runner.State().asking)
    M.__fireTimers()
    assertEqual(Runner.State().found, 3)
    -- nobody searching: an update costs no read
    local reads, real = 0, M.GetGuildRosterInfo
    M.GetGuildRosterInfo = function(i) reads = reads + 1 return real(i) end
    update(false)
    assertEqual(reads, 0)
end))

test("guildroster_stop: Stop and Clear let go of the list", guilded(function()
    assertTrue(Runner.Start('g-"Copper Lanterns"'))
    assertTrue(Runner.Stop())
    update(false)
    assertEqual(#Runner.Results(), 0)
    assertFalse(Runner.State().running)
    assertTrue(Runner.Start('g-"Copper Lanterns"'))
    M.__fireTimers()
    Runner.Clear()
    update(false)
    assertEqual(#Runner.Results(), 0)
    assertTrue(Runner.IsIdle())
end))

test("guildroster_event: the update is one of the addon's feature events", function()
    local seen
    for _, row in ipairs(NS.FEATURE_EVENTS) do seen = seen or (row[1] == "GUILD_ROSTER_UPDATE" and row[2]) end
    assertEqual(seen, "OnGuildRosterUpdate")
end)
