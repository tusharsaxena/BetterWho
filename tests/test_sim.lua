-- tests/test_sim.lua — the in-game simulator's host (preview-mode, *The in-game simulator*):
-- the Sim mode pair, the refusals and the sample people. The scenarios are BW-TESTSIM's.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

test("sim: the instance is the library's, its verb /bwho sim", function()
    assertTrue(type(NS.Sim) == "table" and type(NS.Sim.RunVerb) == "function", "NS.Sim is built")
    assertFalse(NS.Sim:IsActive(), "nothing runs at load")
end)

test("sim: Sim mode reads the panel and ToggleSim opens and closes it", function()
    assertFalse(NS.IsSimMode(), "off at load")
    NS.ToggleSim()
    assertTrue(NS.IsSimMode(), "the toggle opened the sim panel")
    NS.ToggleSim()
    assertFalse(NS.IsSimMode(), "a second toggle closed it")
end)

test("sim: each refusal answers its own line, and none answers nil", function()
    local H = NS.SimHost
    assertEqual(H.Refusal(), nil, "nothing refuses out of combat, solo and outside")
    NS.ToggleTestMode()
    assertTrue(tostring(H.Refusal()):find("test mode", 1, true) ~= nil, "test mode refuses")
    NS.ToggleTestMode()
    NS.Window.Hide()
    local realGroup = M.IsInGroup
    M.IsInGroup = function() return true end
    assertTrue(tostring(H.Refusal()):find("in a group", 1, true) ~= nil, "a group refuses")
    M.IsInGroup = realGroup
    local realInst = M.IsInInstance
    M.IsInInstance = function() return true, "party" end
    assertTrue(tostring(H.Refusal()):find("in an instance", 1, true) ~= nil, "an instance refuses")
    M.IsInInstance = realInst
end)

test("sim: the sample people are the library's, per client", function()
    local people = NS.SampleCharacters()
    assertTrue(#people >= 1, "the library hands sample characters")
    for _, p in ipairs(people) do
        local name = type(p) == "table" and (p.name or p[1]) or p
        assertTrue(tostring(name):find("^Sample") or tostring(name):find("^Mock"), "a made-up name: " .. tostring(name))
    end
    assertEqual(NS.SAMPLE_CLIENT, T.forever and "forever" or "retail")
end)

test("sim: the stand-down stops a session and closes the panel", function()
    NS.ToggleSim()
    NS.SimStandDown()
    assertFalse(NS.IsSimMode(), "the stand-down closed the panel")
end)

-- ── the scenarios (BW-TESTSIM) ──────────────────────────────────────────────────────────────────

local Store = NS.Store

-- A deterministic text of a table (sorted keys), for the byte-identical check (H4).
local function dump(v, seen)
    if type(v) ~= "table" then return type(v) .. ":" .. tostring(v) end
    seen = seen or {}
    if seen[v] then return "<cycle>" end
    seen[v] = true
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local parts = {}
    for _, k in ipairs(keys) do parts[#parts + 1] = tostring(k) .. "=" .. dump(v[k], seen) end
    seen[v] = nil
    return "{" .. table.concat(parts, ",") .. "}"
end

-- Play every step of the running session, the engine's timers run between steps.
local function playAll()
    local played = 0
    for _ = 1, 60 do
        local s = NS.Sim:Step()
        for _ = 1, 4 do M.__fireTimers() end
        if not s then break end
        played = played + 1
    end
    return played
end

-- Each case: one real person in BetterWhoDB.global, the session stopped and the panel hidden after.
local function session(fn)
    return function()
        -- an earlier suite may have emptied the timer queue under a timer its owner still holds (test_history does), and
        -- the owner never arms another: the card's bar would then stand still. The stand-down lets go of them all.
        NS.StandDown()
        NS.StandUp()
        Store.Attach(nil)
        Store.Record{ name = "Realperson", realm = "Argent Dawn", level = 70, zone = "Durotar", source = "who",
            t = (M.time or os.time)() - 3600 }
        local ok, err = pcall(fn)
        if NS.Sim:IsActive() then NS.Sim:Stop() end
        NS.Sim:HidePanel()
        NS.Window.Hide()
        NS.WhoRunner.Clear()
        if not ok then error(err, 0) end
    end
end

test("testsim_scenarios: who, guild, world, group, party and scan are listed, each with a timeline", function()
    local SC = NS.SimHost.SCENARIOS
    assertEqual(table.concat(SC.names, ","), "who,guild,world,group,party,scan")
    for _, name in ipairs(SC.names) do
        local steps = SC.defs[name].timeline(SC.defs[name], {})
        assertTrue(#steps >= 3, name .. " has steps")
        for _, s in ipairs(steps) do assertTrue(type(s.label) == "string" and s.op ~= nil, name .. ": a labeled step") end
    end
end)

test("testsim_guarded: nothing outward reaches the client while a session runs", session(function()
    local realFL = M.C_FriendList
    local sent = 0
    M.C_FriendList = { SendWho = function() sent = sent + 1 end, SetWhoToUi = function() sent = sent + 1 end,
        AddFriend = function() sent = sent + 1 end, AddIgnore = function() sent = sent + 1 end }
    local ok, err = pcall(function()
        assertTrue(NS.Sim:Start({ scenario = "who" }), "started")
        assertTrue(NS.Compat.SendWho("1-10"), "the guard answers the query as sent")
        NS.Compat.SetWhoToUi(true)
        NS.Compat.AddFriend("Someone")
        NS.Compat.AddIgnore("Someone")
        assertEqual(sent, 0, "the client heard nothing")
        NS.Sim:Stop()
        NS.Compat.SendWho("1-10")
        assertEqual(sent, 1, "idle, the member is live again")
    end)
    M.C_FriendList = realFL
    if not ok then error(err, 0) end
end))

test("testsim_who: a split search with scripted replies runs through the real runner into a scratch copy", session(function()
    local Host = NS.SimHost
    local rows = Host.WhoRows()
    assertTrue(#rows > Host.CAP, "more people than one reply lists")
    local gap = NS.WhoRunner.GAP
    NS.WhoRunner.GAP = 5   -- red under: a step played inside the gap, whose Continue is refused
    assertTrue(NS.Sim:Start({ scenario = "who" }), "started")
    local steps = #NS.Sim:Steps()
    assertTrue(steps >= 3, "the first reply is split: " .. steps .. " queries")
    assertEqual(playAll(), steps, "every step played")
    NS.WhoRunner.GAP = gap
    local st = NS.WhoRunner.State()
    assertFalse(st.running, "the search finished")
    assertEqual(st.i, steps, "one query per step")
    assertEqual(#NS.WhoRunner.Results(), #rows, "everyone found past the cap")
    local key = NS.WhoRunner.Results()[1].key
    assertTrue(Store.Person(key) ~= nil, "each result is a sighting, in the scratch copy")
    assertEqual(Store.Person(Store.Key("Realperson", "Argent Dawn")), nil, "the real history is out of the scratch")
    NS.Sim:Stop()
    assertEqual(Store.Person(key), nil, "the simulated people went with the session")
    assertTrue(Store.Person(Store.Key("Realperson", "Argent Dawn")) ~= nil, "the real history is back")
    assertEqual(#NS.WhoRunner.Results(), 0, "the simulated search is cleared")
end))

test("testsim_guild: one's own guild comes from the list, another guild loses a reply and is said not complete", session(function()
    local gap = NS.WhoRunner.GAP
    NS.WhoRunner.GAP = 5
    local realFL, sent = M.C_FriendList, 0
    -- a real search of an earlier case may have gone out on this same standing clock
    local before = NS.WhoRunner.Wait()
    M.C_FriendList = { SendWho = function() sent = sent + 1 end, SetWhoToUi = function() end }
    local ok, err = pcall(function()
        assertTrue(NS.Sim:Start({ scenario = "guild" }), "started")
        NS.Sim:Step()
        assertTrue(NS.WhoRunner.State().asking, "the list is asked for")
        NS.Sim:Step()
        local st = NS.WhoRunner.State()
        assertEqual(st.fromRoster, "all")
        assertEqual(st.found, NS.SimHost.OWN_GUILD)
        NS.Sim:Step()
        st = NS.WhoRunner.State()
        assertTrue(st.running and st.ready and st.wait > 0, "the other guild's next part waits its turn")
        NS.Sim:Step()
        assertTrue(NS.WhoRunner.State().waiting)
        M.__fireTimers()
        assertTrue(NS.WhoRunner.State().timedOut, "its reply is lost")
        NS.Sim:Step()
        st = NS.WhoRunner.State()
        assertFalse(st.running)
        assertTrue(NS.SearchTab.ProgressLine(st):find("^Not complete: 50 found · level %d+ to %d+ got no answer") ~= nil,
            tostring(NS.SearchTab.ProgressLine(st)))
        assertEqual(sent, 0, "the client heard nothing")
        assertEqual(#NS.Sim:Steps(), 5)
        NS.Sim:Stop()
        assertEqual(NS.WhoRunner.Wait(), before, "what a session sent holds back no real search")
    end)
    M.C_FriendList, NS.WhoRunner.GAP = realFL, gap
    if not ok then error(err, 0) end
end))

test("testsim_world: a nameplate burst, the cooldown, a level-up, a change of guild, a duel and an invite", session(function()
    assertTrue(NS.Sim:Start({ scenario = "world" }), "started")
    playAll()
    local steps = NS.Sim:Steps()
    assertEqual(steps[1].detail, "12 new, 0 deduped", "twelve new")
    assertEqual(steps[2].detail, "8 new, 6 deduped", "six seen again inside the cooldown")
    assertEqual(steps[7].detail, "1 new, 0 deduped", "the level-up breaks the cooldown")
    assertEqual(steps[9].detail, "6 new, 0 deduped", "another zone is another sighting")
    assertEqual(steps[10].detail, "0 new, 0 deduped", "a capital: nameplates are left out")
    local people = NS.SimHost.World().people
    local function met(i)
        local who = NS.TestData.Who(people[i])
        return Store.Person(Store.Key(who.name, who.realm))
    end
    local function contact(i)
        local c = Store.Contacts(met(i).key)
        assertEqual(#c, 1, "one contact with person " .. i)
        return c[1].kind .. c[1].sent .. c[1].received
    end
    -- red under: a scenario with no duel, no invite and nobody who changes guild
    assertEqual(contact(21), "duel01", "the target asks for a duel")
    assertEqual(contact(22), "invite10", "you invite the one under the mouse")
    local left = NS.PersonFacts.LeftGuild(met(7).key)
    assertEqual(left and left.guild, people[7].guild, "the guild they were in before")
    local up = NS.PersonFacts.Leveled(met(7).key)
    assertEqual(up and up.gained, 1, "a level since you met, for the tooltip's line")
    assertTrue(met(7).guild ~= people[7].guild and #met(7).levels > 1, "a new guild, and the level-up kept")
    local cap, ups = NS.Compat.MaxLevel(), 0
    for _, p in ipairs(people) do
        local who = NS.TestData.Who(p)
        local person = Store.Person(Store.Key(who.name, who.realm))
        local levels = person and person.levels or {}
        if #levels > 1 then ups = ups + 1 end
        for i, l in ipairs(levels) do
            -- red under: the level-up step raised a player already at the cap past it
            assertTrue(l[2] <= cap, ("%s recorded at %d, past the cap %d"):format(who.name, l[2], cap))
            if i > 1 then assertTrue(l[2] >= levels[i - 1][2], who.name .. ": no level drop") end
        end
    end
    assertTrue(ups >= 1, "the level-up is on the person")
end))

test("testsim_group: a dungeon run opens entries, names the dungeon, records an invite, a talk, a trade and gear", session(function()
    assertTrue(NS.Sim:Start({ scenario = "group" }), "started")
    playAll()
    local people = NS.SimHost.World().people
    local function person(i)
        local w = NS.TestData.Who(people[i])
        return Store.Person(Store.Key(w.name, w.realm))
    end
    for i = 2, 5 do
        local p = person(i)
        assertTrue(p and p.groups and #p.groups == 1, "one group entry for member " .. i)
        assertEqual(p.groups[1].instance, NS.TestData.DUNGEON, "named after the dungeon")
        assertTrue(p.groups[1].stop ~= nil, "closed when the group broke up")
    end
    local function contact(i)
        local c = Store.Contacts(person(i).key)
        assertEqual(#c, 1)
        return c[1].kind .. c[1].sent .. c[1].received
    end
    -- red under: a talk that goes one way, and a group nobody asked you to
    assertEqual(contact(4), "whisper11", "the healer's, answered")
    assertEqual(contact(5), "invite01", "the tank's")
    assertEqual(contact(3), "trade10", "the mage's")
    -- red under: what really happens meanwhile, written into the session
    M.__fireEvent("CHAT_MSG_WHISPER", "a word", "Zul", "", "", "Zul", "", 0, 0, "", 0, 1, nil, 0)
    assertEqual(Store.Person(Store.Key("Zul")), nil)
    local tank = person(5)
    assertTrue(tank.inspect and next(tank.inspect.items) ~= nil, "the tank's gear from the inspect")
    -- red under: a member out of range at the ready check who is never tried again
    local now = NS.Inspect.now
    NS.Inspect.now = function() return now() + 10 end   -- the spacing since the tank's
    for _ = 1, 4 do M.__fireTimers() end
    NS.Inspect.now = now
    assertTrue(person(4).inspect ~= nil, "the healer's, read once in range")
end))

test("testsim_party: a dungeon run ends in the party summary, through the real engine", session(function()
    assertTrue(NS.Sim:Start({ scenario = "party" }), "started")
    local realNow = NS.Groups.now
    playAll()
    assertFalse(NS.PartySummary.IsShown(), "not before it is sure that the group is gone")
    NS.SimHost.World().ahead = NS.SimHost.World().ahead + 5
    NS.PartyRun.Settle()
    -- red under: a scenario too short to be asked about
    assertTrue(NS.PartySummary.IsShown())
    local run = NS.PartyRun.Last()
    assertEqual(run.place, NS.TestData.DUNGEON)
    assertEqual(run.kind, "dungeon")
    assertTrue(run.stop - run.start >= 72 * 60, "over an hour")
    assertEqual(#NS.PartySummary.Keys(), 4)
    for _, m in ipairs(run.members) do
        assertEqual(Store.Person(m.key).tags[1].auto, m.role)
    end
    local f = NS.PartySummary.Frame()
    f.listHost:__setGeom(754, 266)
    f.list:Resize()
    local box = f.list.rows[1].note.box
    box:SetFocus()
    box:SetText("a pretend note")
    local key = NS.PartySummary.Keys()[1]
    NS.Sim:Stop()
    assertFalse(NS.PartySummary.IsShown(), "it goes with the session")
    assertEqual(Store.Person(key), nil, "and makes nobody real")
    assertEqual(NS.PartyRun.Last(), nil)
    assertTrue(NS.Groups.now ~= realNow, "the clock is the real one again")
end))

test("testsim_party_waits: a real group's summary held as a session starts is shown once it stops", session(function()
    local asks, dead, realAsk, realDead = {}, true, NS.PartySummary.Ask, M.UnitIsDeadOrGhost
    NS.PartySummary.Ask = function(run) asks[#asks + 1] = run end
    M.UnitIsDeadOrGhost = function() return dead end
    local root, now = Store.__parts.home(), NS.PartyRun.now()
    NS.PartyRun.Reset()   -- as a login finds it
    root.partyRun = { [NS.Compat.CharacterKey()] = { seen = now, pending = { start = now - 3600, stop = now, kind = "dungeon", place = "Blackmaw Hold",
        members = { { key = Store.Key("Realperson", "Argent Dawn"), joined = now - 3600 } } } } }
    local ok, err = pcall(function()
        NS.bus:SendMessage(NS.MSG.GROUP_SYNCED)
        assertEqual(#asks, 0, "the player is dead")
        assertTrue(NS.Sim:Start({ scenario = "world" }), "started")
        dead = false
        playAll()
        assertEqual(#asks, 0)
        NS.Sim:Stop()
        -- red under: an ask that waits for the next fight to end
        assertEqual(#asks, 1)
        assertEqual(asks[1].place, "Blackmaw Hold")
    end)
    NS.PartySummary.Ask, M.UnitIsDeadOrGhost, root.partyRun = realAsk, realDead, nil
    if not ok then error(err, 0) end
end))

test("testsim_inspect: the tank's inspect brings talents, PvP figures and statistics through the real reads", session(function()
    assertTrue(NS.Sim:Start({ scenario = "group" }), "started")
    for _ = 1, 30 do
        local s = NS.Sim:Step()
        for _ = 1, 4 do
            -- in the order the client's clock runs them: an answer before the time-out for it
            table.sort(M.__timers, function(a, b) return (a.delay or 0) < (b.delay or 0) end)
            M.__fireTimers()
        end
        if not s then break end
    end
    local p = NS.SimHost.World().people[5]
    local w = NS.TestData.Who(p)
    local key = Store.Key(w.name, w.realm)
    local person, talents = Store.Person(key), NS.Talents.For(key)
    assertEqual(person.inspect.pvp.kills, NS.TestData.Figures(p).pvp.kills)
    -- the same build test mode writes by hand
    local _, set = NS.SampleTalents.Set(p.classFile, p.specID)
    local want = NS.SampleTalents.Layout(set, person.inspect.trees)
    assertEqual(#Store.TalentLayout((NS.SampleTalents.Set(p.classFile, p.specID)), true).nodes, #want.nodes)
    local at = {}
    for _, n in ipairs(want.nodes) do at[n.id] = n end
    for _, n in ipairs(Store.TalentLayout((NS.SampleTalents.Set(p.classFile, p.specID)), true).nodes) do
        assertEqual(n.tree .. ":" .. n.col .. ":" .. n.row .. ":" .. n.spell,
            at[n.id].tree .. ":" .. at[n.id].col .. ":" .. at[n.id].row .. ":" .. at[n.id].spell)
    end
    for i, tree in ipairs(talents.trees) do
        assertTrue(#tree.nodes > 0, "tree " .. i)
    end
    local stats = Store.Statistics(key)
    for id, n in pairs(NS.TestData.Statistics(p)) do
        if n >= 1 then assertEqual(stats.values[id], n, "statistic " .. id) end
    end
    -- red under: a sample tank with no profession or no raid kill to show
    local shown = NS.Statistics.For(key)
    assertTrue(#shown.primary == 2 and #shown.secondary == 3 and shown.battlegrounds ~= nil)
    for _, id in ipairs(T.forever and { 63580, 1098 } or { 61277 }) do assertTrue((stats.values[id] or 0) > 0, "raid kills " .. id) end
    -- red under: the boss list a session read kept for the real ones
    NS.Sim:Stop()
    assertEqual(NS.InspectStats.Counters().queued, 0)
end))

test("testsim_first_aid: the simulated client adds the Alchemy to First Aid, as WoW Forever does", session(function()
    assertTrue(NS.Sim:Start({ scenario = "group" }), "started")
    local w = NS.SimHost.World()
    w.compared = { statistics = { [281] = 150, [1527] = 300, [1524] = 300 } }
    -- red under: samples the real read would take the Alchemy out of for nothing
    assertEqual(NS.Compat.ComparisonStatistic(281), "450")
    assertEqual(NS.Compat.ComparisonStatistic(1527), "300")
    assertEqual(NS.Compat.ComparisonStatistic(1524), "300")
    w.compared.statistics[1527] = nil
    assertEqual(NS.Compat.ComparisonStatistic(281), "150")
    w.compared = nil
end))

test("testsim_scan: a card says not scanned yet, then what is missing, then nothing, and a new character's says it is empty", session(function()
    assertTrue(NS.Sim:Start({ scenario = "scan" }), "started")
    local realNow, clock = NS.Inspect.now, 1000
    NS.Inspect.now = function() return clock end
    local function play()
        NS.Sim:Step()
        for _ = 1, 30 do
            clock = clock + 1   -- the queue leaves time between two inspects
            table.sort(M.__timers, function(a, b) return (a.delay or 0) < (b.delay or 0) end)
            M.__fireTimers()
        end
    end
    local function bar() return NS.Popup.Frame().scan end
    play()
    play()
    assertEqual(bar().title:GetText(), "Not scanned yet")
    assertFalse(bar().button:IsShown(), "too far away")
    play()
    assertEqual(bar().title:GetText(), "Scan incomplete")
    assertEqual(bar().text:GetText(), "Not read: 2 gear slots, professions, statistics, PvE")
    assertTrue(bar().button:IsShown())
    play()
    -- red under: a Rescan that leaves the bar up
    assertFalse(bar():IsShown())
    play()
    play()
    assertEqual(bar().title:GetText(), "Not scanned yet")
    play()
    assertFalse(bar():IsShown())
    NS.Inspect.now = realNow
    local s = NS.Popup.Frame().sections
    -- red under: a new character whose statistics count something, so no block says that nothing is counted
    for id, words in pairs({ talents = "No talent points spent", professions = "No professions learned", pve = "No boss kills",
        pvp = "No PvP yet", statistics = "Nothing counted yet" }) do assertEqual(s[id].none:GetText(), words) end
end))

test("testsim_start_zone: a session starts outside the capitals, so a target and a group are recorded as their steps say", session(function()
    -- red under: a world that starts in a capital city, where neither is recorded by default
    for name, step in pairs({ scan = 1, group = 2, party = 1 }) do
        assertTrue(NS.Sim:Start({ scenario = name }), name)
        local people = NS.SimHost.World().people
        for _ = 1, step do
            NS.Sim:Step()
            for _ = 1, 4 do M.__fireTimers() end
        end
        local who = NS.TestData.Who(people[name == "scan" and 21 or 2])
        assertTrue(Store.Sightings(Store.Key(who.name, who.realm))() ~= nil, name .. ": a sighting")
        NS.Sim:Stop()
    end
end))

test("testsim_scan_namesake: another character of a name you know has nothing of the first one's on their card", session(function()
    -- red under: a scenario in which no name passes to somebody else, or one who can be inspected in the first one's gear
    assertTrue(NS.Sim:Start({ scenario = "scan" }), "started")
    local realNow, clock = NS.Inspect.now, 1000
    NS.Inspect.now = function() return clock end
    local ok, err = pcall(function()
        local who = NS.TestData.Who(NS.SimHost.World().people[21])
        local key, first, second = Store.Key(who.name, who.realm), nil, nil
        while true do
            local s = NS.Sim:Step()
            if not s then break end
            for _ = 1, 30 do
                clock = clock + 1
                table.sort(M.__timers, function(a, b) return (a.delay or 0) < (b.delay or 0) end)
                M.__fireTimers()
            end
            if s.op == "rescan" then first = NS.CardData.Build(key) end
            if first and s.op == "card" and NS.Popup.Key() == key then
                second = NS.CardData.Build(key)
                assertEqual(NS.Popup.Frame().scan.title:GetText(), "Not scanned yet")
                assertFalse(NS.Popup.Frame().scan.button:IsShown())
            end
        end
        assertTrue(first and second, "both have a card")
        for _, id in ipairs({ "gear", "talents", "statistics" }) do
            assertTrue(NS.CardData.Section(first, id) ~= nil, "the first one has " .. id)
            assertEqual(NS.CardData.Section(second, id), nil, "and the second has no " .. id)
        end
        assertTrue(Store.Person(key).former ~= nil, "the store knows that the name passed on")
    end)
    NS.Inspect.now = realNow
    if not ok then error(err, 0) end
end))

test("testsim_scan_otherside: a player of the other faction is left out, and their card's bar says why, whatever is targeted for real", session(function()
    -- red under: no such step, or a session that asks the client about the side of the real target
    M.__context.faction = "Alliance"
    local ok, err = pcall(function()
        assertTrue(NS.Sim:Start({ scenario = "scan" }), "started")
        local w = NS.SimHost.World()
        while NS.Sim:Step() do M.__fireTimers() end
        local u = w.units.target
        assertEqual(u.faction, "Horde")
        assertEqual(NS.Compat.UnitFaction("target"), "Horde")
        assertEqual(NS.Compat.UnitFaction("player"), "Alliance", "you are who you are")
        assertEqual(NS.Compat.UnitFaction("focus"), nil, "a unit the world does not hold")
        assertEqual(Store.Person(Store.Key(u.name, u.realm)), nil, "not in the history")
        local bar = NS.Popup.Frame().scan
        assertTrue(bar:IsShown() and not bar.button:IsShown())
        assertTrue(bar.text:GetText():find("Players of the other faction cannot be inspected.", 1, true) ~= nil, bar.text:GetText())
    end)
    M.__context.faction = nil
    if not ok then error(err, 0) end
end))

test("testsim_tooltip: the lines of an inspected player can be seen in the dungeon run, and Shift fills the sample again", session(function()
    local cfg = NS.db.profile.tooltip
    local was, names = cfg.when, NS.Compat.StatisticName
    NS.Compat.StatisticName = function(id) return ("Boss %d kills (Place %d)"):format(id, id) end
    assertTrue(NS.Sim:Start({ scenario = "group" }), "started")
    local function play(untilOp)
        for _ = 1, 30 do
            local s = NS.Sim:Step()
            for _ = 1, 4 do
                table.sort(M.__timers, function(a, b) return (a.delay or 0) < (b.delay or 0) end)
                M.__fireTimers()
            end
            if not s or s.op == untilOp then return end
        end
    end
    play("readyCheck")
    local p = NS.SimHost.World().people[5]
    local w = NS.TestData.Who(p)
    local key = Store.Key(w.name, w.realm)
    -- red under: the place without its map, or your own item level read from the client
    local here = NS.PersonFacts.Here(key)
    assertEqual(here and here.place, T.forever and NS.TestData.DUNGEON or nil, "Retail counts no boss there")
    assertEqual(NS.PersonFacts.Against(key).yours, NS.TestData.OWN_ILVL[NS.SAMPLE_CLIENT])
    play("hover")
    cfg.when = {}
    for _, line in ipairs(NS.TipLines.CATALOG) do cfg.when[line.id] = "always" end
    cfg.when.quests = "shift"
    NS.UnitTip.ApplySettings()
    local tip
    local onUnit = NS.UnitTip.OnUnit
    NS.UnitTip.OnUnit = function(t, data) tip = t return onUnit(t, data) end
    NS.UnitTip.ShowSample(p.guid)
    NS.UnitTip.OnUnit = onUnit
    local lines = {}
    local add, double, set, isShown = tip.AddLine, tip.AddDoubleLine, tip.SetText, tip.IsShown
    tip.SetText = function() lines = {} M.LibStub("LibKa0s-TooltipBlock-1.0").__clearTip(tip) end   -- the client clears it
    tip.AddLine = function(_, left) lines[#lines + 1] = left end
    tip.AddDoubleLine = function(_, left, right) lines[#lines + 1] = left .. "|" .. right end
    tip.IsShown = function() return true end
    local shift = false
    local real = M.IsShiftKeyDown
    M.IsShiftKeyDown = function() return shift end
    local ok, err = pcall(function()
        NS.UnitTip.ShowSample(p.guid)
        local text = table.concat(lines, "\n")
        for _, words in ipairs({ "Item level", "Grouped", "PvE", "PvP", "Battlegrounds|", "Primary professions|", "Secondary professions|", "Dungeon bosses|", "Raid bosses|", "Against yours|",
            "Total kills|", "Total gold acquired|", "Inspected|" }) do
            assertTrue(text:find(words, 1, true) ~= nil, words .. " in " .. text)
        end
        assertTrue(text:find("Hold Shift for 1 more", 1, true) ~= nil and not text:find("Quests", 1, true))
        shift = true
        NS.addon:OnTipModifier("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
        -- red under: a sample tooltip that Shift does nothing to
        assertTrue(table.concat(lines, "\n"):find("Quests completed|", 1, true) ~= nil)
    end)
    tip.AddLine, tip.AddDoubleLine, tip.SetText, tip.IsShown = add, double, set, isShown
    M.IsShiftKeyDown, cfg.when, NS.Compat.StatisticName = real, was, names
    NS.UnitTip.ApplySettings()
    NS.Sim:Stop()
    if not ok then error(err, 0) end
end))

test("testsim_talent_source: a tree is its own group on WoW Forever, its own currency or hero tree on Retail", session(function()
    assertTrue(NS.Sim:Start({ scenario = "world" }), "started")
    local w = NS.SimHost.World()
    local p = w.people[1]
    local function source(class) return NS.Compat.InspectTalentSource(p.specID, class or p.classFile) end
    w.inspected = nil
    assertEqual(source(), nil, "nobody inspected")
    w.inspected = { ilvl = 60 }
    assertEqual(source(), nil, "an inspect with no talents")
    local trees = { { name = "One", icon = 11, points = 6 }, { name = "Two", icon = 12, points = 2 }, { name = "Three", icon = 13, points = 1 } }
    w.inspected = { trees = trees }
    assertEqual(source("NOBODY"), nil, "a class with no sample talents")
    local src = source()
    local key, set = NS.SampleTalents.Set(p.classFile, p.specID)
    assertEqual(src.key .. "/" .. src.build .. "/" .. src.config, key .. "/sample/0")
    assertEqual(src.grouped, T.forever)
    -- red under: a hero tree given a currency, or a group on Retail
    local kinds = T.forever and { { group = 1 }, { group = 2 }, { group = 3 } } or { { currency = 1 }, { currency = 2 }, { sub = 3 } }
    local ids, ranks = {}, NS.SampleTalents.Ranks(set, trees)
    for i, tree in ipairs(src.trees) do
        assertEqual(tree.name .. tree.icon, trees[i].name .. trees[i].icon)
        for _, field in ipairs({ "group", "currency", "sub" }) do assertEqual(tree[field], kinds[i][field], field) end
        for _, n in ipairs(set[i]) do
            ids[#ids + 1] = n.id
            assertEqual(NS.Compat.InspectNodeCurrency(0, n.id), i)
            assertEqual(NS.Compat.InspectNode(0, n.id).rank, ranks[n.id] or 0)
            for _, c in ipairs(n.choice or {}) do assertEqual((NS.Compat.InspectEntry(0, c.entry)), c.spell) end
        end
    end
    assertEqual(#src.trees, 3)
    assertEqual(table.concat(src.nodes, ","), table.concat(ids, ","), "every node, tree by tree")
end))

test("testsim_saved_untouched: BetterWhoDB is byte-identical across a whole session of each scenario (H4)", session(function()
    for _, name in ipairs(NS.SimHost.SCENARIOS.names) do
        local before = dump(_G.BetterWhoDB)
        assertTrue(NS.Sim:Start({ scenario = name }), name .. " started")
        playAll()
        NS.Sim:Stop()
        for _ = 1, 6 do M.__fireTimers() end
        assertEqual(dump(_G.BetterWhoDB), before, name .. ": nothing saved")
    end
end))

test("testsim_purge_refused: Purge history refuses while a session runs", session(function()
    assertTrue(NS.Sim:Start({ scenario = "world" }), "started")
    assertFalse(NS.PageRows.Purge(), "refused")
    NS.Sim:Stop()
    assertTrue(Store.Person(Store.Key("Realperson", "Argent Dawn")) ~= nil, "the real history stays")
end))

test("testsim_unwrapped: every Compat member is behind the seam after the whole addon loads (H2)", function()
    assertEqual(table.concat(NS.SimSeam:Unwrapped(), ","), "")
end)

test("testsim_draft: a note being typed as a session starts or stops never crosses into the other history", session(function()
    local real = Store.Key("Realperson", "Argent Dawn")
    local function draft(text)
        local box = NS.Popup.Frame().note.box
        box:SetFocus()
        box:SetText(text)
    end
    NS.Popup.Show(real)
    draft("a real draft")
    local ok, err = pcall(function()
        assertTrue(NS.Sim:Start({ scenario = "who" }), "started")
        playAll()
        local key = NS.WhoRunner.Results()[1].key
        NS.Popup.Show(key)
        draft("on a simulated player")
        NS.Sim:Stop()
        -- red under: a Prepare or Cleanup that attaches the other root with the draft still in the box
        assertFalse(NS.Popup.IsShown(), "the simulated player's popup closed")
        NS.Popup.Hide()
        assertEqual(Store.Person(key), nil)
        assertEqual(Store.Person(real).note, nil)
        NS.Popup.Show(real)
        assertEqual(NS.Popup.Frame().note.box:GetText(), "a real draft", "theirs again")
    end)
    NS.Popup.Hide()
    NS.CardView.DropDrafts(real)
    if not ok then error(err, 0) end
end))

test("testsim_window: the open Search tab changes world with the session, and nothing picked crosses over", session(function()
    local S, ST = NS.Saved, NS.SearchTab
    local real = S.Create("Real", "n-Pom")
    NS.MainWindow.Open("search")
    local pane = NS.Window.Frame().panes.search
    pane.box:SetText("")
    NS.SavedDetail.Select(real.id)
    local ok, err = pcall(function()
        assertEqual(#pane.start.saved.items, 6, "the defaults and this one")
        assertTrue(NS.Sim:Start({ scenario = "who" }), "started")
        -- red under: a session that starts from an empty list, which no player has
        assertEqual(#pane.start.saved.items, 5, "the scratch store's list: the defaults alone")
        assertEqual(NS.SavedDetail.Selected(), nil)
        playAll()
        assertTrue(pane.results:IsShown())
        assertTrue(pane.box:GetText() ~= "", "the simulated search in the box")
        local sim = S.Create("SimSaved", "n-Zul")
        assertEqual(sim.id, real.id, "ids restart in each store")
        NS.SavedDetail.Select(sim.id)
        ST.SetFilter("level", { 1, 9 })
        NS.Sim:Stop()
        assertTrue(pane.start:IsShown() and not pane.results:IsShown(), "repainted")
        assertEqual(pane.start.saved.items[6].name, "Real")
        assertEqual(NS.SavedDetail.Selected(), nil, "not the real search of the same id")
        assertEqual(next(ST.Filters()), nil)
        assertEqual(pane.box:GetText(), "")
    end)
    if NS.Sim:IsActive() then NS.Sim:Stop() end
    S.Delete(real.id)
    if not ok then error(err, 0) end
end))

test("testsim_sim_strip: the popup and the windows over the cards say sim mode while a session runs", session(function()
    local real = Store.Key("Realperson", "Argent Dawn")
    NS.Popup.Show(real)
    local f = NS.Popup.Frame()
    local ok, err = pcall(function()
        assertTrue(NS.Sim:Start({ scenario = "who" }), "started")
        -- red under: a popup painted while the session was not yet active, and not again
        assertTrue(f.simStrip:IsShown() and not f.strip:IsShown(), "on the open popup")
        playAll()
        local key = NS.WhoRunner.Results()[1].key
        assertTrue(NS.Interactions.Open(key))
        local win = NS.Interactions.Frame()
        assertTrue(win.simStrip:IsShown() and not win.strip:IsShown(), "on a window over the cards")
        NS.Sim:Stop()
        assertFalse(NS.Interactions.IsShown())
        assertTrue(NS.Popup.IsShown())
        assertFalse(f.simStrip:IsShown(), "gone with the session")
    end)
    if NS.Sim:IsActive() then NS.Sim:Stop() end
    NS.Popup.Hide()
    if not ok then error(err, 0) end
end))

test("testsim_lookup_key: Look up your target ends the simulation before it reads the target", session(function()
    local asked, request = {}, NS.Inspect.Request
    local kim, sample = Store.Key("Kim"), nil
    local ok, err = pcall(function()
        NS.Inspect.Request = function(unit, manual) asked[#asked + 1] = unit .. ":" .. tostring(manual) return "queued" end
        M.__units.target = { name = "Kim", guid = "Player-1-0K", level = 60, class = "Warrior", classToken = "WARRIOR",
            race = "Orc", sex = 2 }
        assertTrue(NS.Sim:Start({ scenario = "world" }), "started")
        assertEqual(NS.Compat.UnitPlayer("target"), nil, "the scenario has no target yet")
        M.__resetPrinted()
        NS.Hooks.LookUpTarget()
        -- red under: a target asked of the scenario
        assertFalse(NS.Sim:IsActive(), "the simulation ends")
        assertTrue(NS.Popup.IsShown())
        assertEqual(NS.Popup.Key(), kim)
        NS.Popup.Hide()
        -- the scenario has a target of its own
        assertTrue(NS.Sim:Start({ scenario = "world" }), "started again")
        playAll()
        local who = NS.Compat.UnitPlayer("target")
        assertTrue(who ~= nil, "a sample person is targeted")
        sample = Store.Key(who.name, who.realm)
        local fromMenu
        NS.Hooks.OnUnitMenu(nil, { CreateDivider = function() end,
            CreateButton = function(_, _, fn) fromMenu = fn end }, { unit = "target" })
        NS.Hooks.LookUpTarget()
        assertFalse(NS.Sim:IsActive())
        assertEqual(NS.Popup.Key(), kim, "never the sample person's card")
        assertTrue(sample ~= kim)
        -- the menu's entry, opened over the same unit
        NS.Popup.Hide()
        assertTrue(NS.Sim:Start({ scenario = "world" }))
        fromMenu()
        assertFalse(NS.Sim:IsActive())
        assertEqual(NS.Popup.Key(), kim, "from the menu too")
        assertEqual(asked[#asked], "target:true")
    end)
    if NS.Sim:IsActive() then NS.Sim:Stop() end
    NS.Inspect.Request, M.__units.target = request, nil
    NS.Popup.Hide()
    if not ok then error(err, 0) end
end))

test("testsim_forgotten: a simulated player forgotten while the popup shows them is not made real by a later note", session(function()
    local stranger = Store.Key("Stranger", "Argent Dawn")
    local ok, err = pcall(function()
        assertTrue(NS.Sim:Start({ scenario = "who" }), "started")
        playAll()
        local key = NS.WhoRunner.Results()[1].key
        NS.Popup.Show(key)
        NS.Card.ConfirmForget(key)
        assertEqual(Store.Person(key), nil, "forgotten")
        NS.Sim:Stop()
        -- red under: a Cleanup that asks the scratch root alone, which no longer has them
        assertFalse(NS.Popup.IsShown(), "their popup closed with the session")
        assertEqual(Store.Person(key), nil)
        -- a player the session never touched keeps their popup
        assertTrue(NS.Sim:Start({ scenario = "who" }), "started again")
        NS.Popup.Show(stranger)
        NS.Sim:Stop()
        assertTrue(NS.Popup.IsShown(), "a real stranger's popup stays")
    end)
    NS.Popup.Hide()
    if not ok then error(err, 0) end
end))
