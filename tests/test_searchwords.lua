-- tests/test_searchwords.lua — modules/SearchWords.lua and what reads it (feedback round 5, task S): the words of a
-- search that fill themselves in at each run, in the box, the Build window and a saved search; a word with no
-- value or an unknown one; a run compared only with the same filled-in search; the five default searches.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, S, Runner, ST, B, W, Query = NS.Store, NS.Saved, NS.WhoRunner, NS.SearchTab, NS.SearchBuilder,
    NS.SearchWords, NS.WhoQuery

local me       -- the player: { guild, zone, level, class, token, race }
local server   -- { sent, rows }

local function row(name, over)
    local r = { fullName = name, fullGuildName = "", level = 30, raceStr = "Orc", classStr = "Warrior",
        filename = "WARRIOR", area = "Winterspring", gender = 0 }
    for k, v in pairs(over or {}) do r[k] = v end
    return r
end
local function reply(...)
    server.rows = { ... }
    NS.addon.OnWhoListUpdate(NS.addon, "WHO_LIST_UPDATE")
end

local CALLS = { "GetGuildInfo", "GetRealZoneText", "UnitLevel", "UnitClass", "UnitRace", "C_FriendList", "C_GuildInfo" }

local function reset()
    if NS.IsTestMode() then NS.ToggleTestMode() end
    B.Close()
    Runner.Stop()
    Runner.Clear()
    ST.ClearFilters()
    S.ResetState()
    NS.SavedDetail.Clear()
end

-- Each case: a fresh store, a player of its own, a /who that records, the Search tab open; all put back after.
local function fresh(fn)
    return function()
        local before, real = Store.Attach({}), {}
        for _, k in ipairs(CALLS) do real[k] = M[k] end
        me = { guild = "Copper Lanterns", zone = "Winterspring", level = 30, class = "Mage", token = "MAGE", race = "Gnome" }
        server = { sent = {}, rows = {} }
        M.GetGuildInfo = function(u) if u == "player" then return me.guild, "Member" end return real.GetGuildInfo(u) end
        M.GetRealZoneText = function() return me.zone end
        M.UnitLevel = function(u) if u == "player" then return me.level end return real.UnitLevel(u) end
        M.UnitClass = function(u) if u == "player" then return me.class, me.token end return real.UnitClass(u) end
        M.UnitRace = function(u) if u == "player" then return me.race, me.race end return real.UnitRace(u) end
        M.C_FriendList = {
            SendWho = function(text) server.sent[#server.sent + 1] = text end,
            SetWhoToUi = function() end,
            GetNumWhoResults = function() return #server.rows, #server.rows end,
            GetWhoInfo = function(i) return server.rows[i] end,
        }
        M.C_GuildInfo = { GuildRoster = function() end }
        reset()
        NS.MainWindow.Open("search")
        local pane = NS.Window.Frame().panes.search
        pane.box:SetText("")
        M.__resetPrinted()
        local ok, err = pcall(fn, pane)
        reset()
        pane.box:SetText("")
        NS.Window.Hide()
        for _, k in ipairs(CALLS) do M[k] = real[k] end
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function click(b) b:__fire("OnClick", "LeftButton") end
local function paint(pane)
    NS.Window.Render()
    for _, t in ipairs({ pane.start.saved, pane.start.recent }) do
        t.list.frame:__setGeom(500, 220)
        t.list:Resize()
    end
end
-- `text` filled in as it would be sent, and why it cannot be.
local function filled(text)
    local specs, why = W.Fill({ Query.Parse(text) })
    return Query.Format(specs[1]), why
end
local function has(text, part) return tostring(text):find(part, 1, true) ~= nil end

-- ── the words ───────────────────────────────────────────────────────────────────────────────

test("words_round_trip: a search with words reads and writes back with the words, whatever their case", function()
    for _, text in ipairs({ 'g-"$myguild$"', 'z-"$myzone$"', "$mylevel-3$-$mylevel+3$", "$mylevel$", "$MyLevel$-",
        "-$mylevel+3$", "10-$mylevel$", 'c-"$myclass$" r-"$myrace$" $mylevel-1$', '"$mylevel$"', '"$myguild$"' }) do
        -- red under: a level term that takes digits alone, which leaves the words to free text
        assertEqual(Query.Format(Query.Parse(text)), text)
    end
    assertEqual(Query.Parse("$mylevel-3$-$mylevel+3$").minLevel, "$mylevel-3$")
    assertEqual(Query.Parse("$mylevel-3$-$mylevel+3$").free, nil)
    -- one word on its own is that kind of search
    assertEqual(Query.Format(Query.Parse("$myguild$ $myclass$ $myrace$ $myzone$")),
        'g-"$myguild$" c-"$myclass$" r-"$myrace$" z-"$myzone$"')
end)

test("words_fill: each word has the player's value of now, the level held between 1 and the cap", fresh(function()
    local cap = NS.Compat.MaxLevel()
    assertEqual(filled('g-"$MYGUILD$"'), 'g-"Copper Lanterns"')
    assertEqual(filled("z-$myzone$"), 'z-"Winterspring"')
    assertEqual(filled("c-$myclass$ r-$myrace$"), ('c-"%s" r-"Gnome"'):format(NS.Compat.ClassName("MAGE")))
    assertEqual(filled("$mylevel-3$-$mylevel+3$"), "27-33")
    assertEqual(filled("$mylevel$"), "30")
    assertEqual(filled("$mylevel+3$-$mylevel-3$"), "27-33", "put in order once filled in")
    assertEqual(filled("n-Pom 10-20"), 'n-"Pom" 10-20', "a search with no words is left alone")
    me.level = 1
    -- red under: a sum with no bounds ("-2-4")
    assertEqual(filled("$mylevel-3$-$mylevel+3$"), "1-4", "level 1")
    me.level = cap
    assertEqual(filled("$mylevel-3$-$mylevel+3$"), (cap - 3) .. "-" .. cap, "the cap")
    -- red under: a value put into the text before it is read, its quote ending the filter early
    me.zone = 'The "Old" Mill'
    assertEqual(filled('z-"$myzone$" 10-20'), 'z-"The Old Mill" 10-20', "a zone name with quotes in it")
    me.zone = "Zul%1Farrak"
    assertEqual(filled("z-$myzone$"), 'z-"Zul%1Farrak"')
end))

test("words_no_value: a word with nothing to fill in, or one that is not known, says so and sends nothing", fresh(function(pane)
    me.guild = nil
    local _, why = filled("g-$myguild$")
    assertTrue(has(why, "$myguild$"), why)
    me.zone = T.secret("Winterspring")
    _, why = filled("z-$myzone$")
    assertTrue(has(why, "$myzone$"), "a secret zone is no value")
    me.level = nil
    _, why = filled("$mylevel+3$")
    assertTrue(has(why, "$mylevel+3$"), why)
    for _, text in ipairs({ "$myguld$", "n-$name$", "g-$myguild+1$", "$mylevel3$", "z-$myzone", "$mylevel - 3$" }) do
        _, why = filled(text)
        -- red under: the odd word sent to the server as it is written
        assertTrue(has(why, "not a word") and has(why, "$mylevel$"), text .. ": " .. tostring(why))
    end
    -- typed: chat says it, nothing is sent, noted or in hand
    pane.box:SetText("g-$myguild$")
    click(pane.searchButton)
    assertEqual(#M.__printed(), 1)
    assertTrue(has(M.__printed()[1], "$myguild$"), M.__printed()[1])
    assertFalse(ST.Submit("$nope$"))
    assertTrue(has(M.__printed()[2], "$nope$"), M.__printed()[2])
    assertEqual(#server.sent, 0)
    assertEqual(#S.Recent(), 0)
    assertTrue(Runner.IsIdle())
end))

test("words_typed: the box keeps the words, the /who has the values, and so has Recent", fresh(function(pane)
    pane.box:SetText("z-$myzone$ $mylevel-3$-$mylevel+3$")
    click(pane.searchButton)
    assertEqual(server.sent[1], 'z-"Winterspring" 27-33')
    local words = 'z-"$myzone$" $mylevel-3$-$mylevel+3$'
    assertEqual(pane.box:GetText(), words)
    assertEqual(S.Recent()[1].text, 'z-"Winterspring" 27-33', "Recent: as it was sent")
    reply(row("Pom"))
    -- red under: what it found looked up under the words
    assertEqual(S.Recent()[1].found, 1)
    ST.SaveSearch()
    B.Save()
    assertEqual(S.List()[1].terms[1], words, "Save keeps the words")
    -- a search over several /who holds the values it began with
    me.zone = "Felwood"
    local n = #server.sent
    assertTrue(Runner.Start({ "z-$myzone$", "n-$mylevel$" }))
    me.zone, me.level = "Ashenvale", 31
    reply()
    assertTrue(Runner.Continue())
    assertEqual(server.sent[n + 1] .. "|" .. server.sent[n + 2], 'z-"Felwood"|n-"30"')
end))

test("words_typed_who: a typed /who fills them in too, and one that cannot is not handed to the game", fresh(function()
    assertTrue(NS.db.profile.hooks.who ~= false)
    NS.WhoHook.OnSlashWho("z-$myzone$")
    assertEqual(server.sent[1], 'z-"Winterspring"')
    me.guild = nil
    NS.WhoHook.OnSlashWho("g-$myguild$")
    -- red under: the refused line passed through as the game's own /who
    assertEqual(#server.sent, 1)
    assertTrue(has(M.__printed()[1], "$myguild$"), tostring(M.__printed()[1]))
end))

-- ── the Build window ────────────────────────────────────────────────────────────────────────

test("words_builder: the form holds the words, shows the values it sends and says why it cannot", fresh(function()
    local e = S.Create("Around me", "$mylevel-3$-$mylevel+3$")
    e.lastRun, e.found = 5, 7
    B.Open({ savedId = e.id })
    local f = B.Frame()
    assertEqual(f.boxes.minLevel:GetText() .. "|" .. f.boxes.maxLevel:GetText(), "$mylevel-3$|$mylevel+3$")
    assertEqual(f.sends:GetText(), "27-33")
    f.boxes.saveAs:SetText("Near me")
    B.Save()
    -- red under: the levels read as numbers alone, so an edit empties the search
    assertEqual(e.terms[1], "$mylevel-3$-$mylevel+3$")
    assertEqual(e.name .. e.found, "Near me7", "a new name alone keeps the last run")

    B.Open({ spec = "" })
    f.boxes.guild:SetText("$myguild$")
    f.boxes.guild:__fire("OnTextChanged", true)
    assertEqual(f.sends:GetText(), 'g-"Copper Lanterns"')
    assertTrue(f.searchButton:IsEnabled())
    for _, rows in ipairs({ B.ClassRows(), B.RaceRows() }) do rows[2].onClick() end
    assertEqual(B.Terms()[1], 'g-"$myguild$" c-"$myclass$" r-"$myrace$"')
    assertTrue(has(f.classButton.text:GetText(), NS.Compat.ClassName("MAGE")), f.classButton.text:GetText())
    assertTrue(B.ClassRows()[2].selected and B.RaceRows()[2].selected)
    me.guild = nil
    f.boxes.guild:__fire("OnTextChanged", true)
    assertFalse(f.searchButton:IsEnabled())
    assertTrue(has(f.sends:GetText(), "$myguild$"))
    assertTrue(has(NS.Tip.Read(f.searchButton), "$myguild$"), "the reason in its tooltip")
    assertFalse(B.Search())
    assertTrue(f.saveButton:IsEnabled(), "it can still be kept for a character with a guild")
    f.boxes.guild:SetText("$myguld$")
    f.boxes.guild:__fire("OnTextChanged", true)
    assertFalse(f.saveButton:IsEnabled(), "a word that is not known can never run")
    f.boxes.guild:SetText("")
    f.boxes.minLevel:SetText("abc")
    f.boxes.minLevel:__fire("OnTextChanged", true)
    -- red under: letters in a level box dropped without a word, and everyone searched for
    assertFalse(f.searchButton:IsEnabled())
    assertTrue(has(f.sends:GetText(), "abc"), f.sends:GetText())
    assertEqual(#server.sent, 0)
end))

-- ── a saved search ──────────────────────────────────────────────────────────────────────────

test("words_saved_row: a row shows the values of now, its Run off with the reason while there is none", fresh(function(pane)
    local e = S.Create("My guild", 'g-"$myguild$"')
    paint(pane)
    local r = pane.start.saved.list.rows[1]
    assertEqual(r.cells.finds:GetText(), "Guild: Copper Lanterns")
    assertEqual((NS.Tip.Read(r)), 'What it finds: Guild: Copper Lanterns\nLast run: never\nSends: g-"Copper Lanterns"\nSaved as: g-"$myguild$"\nClick for what changed since its last run.')
    assertTrue(r.buttons.run:IsEnabled())
    me.guild = nil
    S.SetOption(e.id, "pin", true)
    NS.SavedDetail.Select(e.id)
    paint(pane)
    local detail = NS.Window.Frame().details.search
    -- red under: a Run that is pressed and does nothing
    assertFalse(r.buttons.run:IsEnabled())
    assertTrue(has(NS.Tip.Read(r.buttons.run), "$myguild$"))
    assertTrue(has(NS.Tip.Read(r), "$myguild$"))
    assertEqual(r.cells.finds:GetText(), "Guild: $myguild$")
    assertFalse(detail.run:IsEnabled())
    assertTrue(has(NS.Tip.Read(detail.run), "$myguild$"))
    local pinned = S.MenuRows()[1]
    assertTrue(pinned.disabled and has(pinned.tooltip, "$myguild$"))
    -- the login line's link has no tooltip: chat says it
    S.OnItemRef("addon:BetterWho:saved:" .. e.id)
    assertTrue(has(M.__printed()[1], "$myguild$"), tostring(M.__printed()[1]))
    assertEqual(#server.sent, 0)
    assertEqual(e.lastRun, nil)
    -- a guild joined with the page on show
    me.guild = "Tin Whistles"
    NS.addon.OnMyselfChanged(NS.addon, "PLAYER_GUILD_UPDATE")
    M.__fireTimers()
    assertTrue(r.buttons.run:IsEnabled(), "painted again")
    assertEqual(r.cells.finds:GetText(), "Guild: Tin Whistles")
end))

test("words_read_once: one paint of the page reads each of the player's values once, and the next one reads them again", fresh(function(pane)
    S.Create("Mine", 'g-"$myguild$" $mylevel-3$-$mylevel+3$')
    S.Create("Mine too", 'g-"$myguild$" + z-"$myzone$"')
    paint(pane)
    local real, n = M.GetGuildInfo, 0
    M.GetGuildInfo = function(...) n = n + 1 return real(...) end
    NS.SearchStart.Refresh(pane.start)
    -- red under: every row reading them for its words, and once more for its Run button
    assertEqual(n, 1)
    me.guild = "Other Sample Guild"
    NS.SearchStart.Refresh(pane.start)
    assertEqual(n, 2, "nothing kept for the next paint")
    -- red under: an error in a paint that leaves its values in use
    local ok = pcall(W.ReadingOnce, function() W.FillTerms({ "$myguild$" }) error("sample") end)
    me.guild = "Third Sample Guild"
    assertFalse(ok, "the error is passed on")
    assertEqual(W.FillTerms({ "$myguild$" })[1].guild, "Third Sample Guild")
    M.GetGuildInfo = real
end))

test("words_two_characters: a run is compared only with a run of the same filled-in search", fresh(function(pane)
    local e = S.Create("Zone", 'z-"$myzone$"')
    local function run(...)
        assertTrue(S.Run(e.id))
        reply(...)
        ST.ToStart()
        paint(pane)
    end
    run(row("Pom"), row("Zul"))
    run(row("Pom"), row("Kim"))
    assertEqual(S.NewText(e) .. "," .. S.DeltaCount(e, "gone"), "+1 new,1", "the same zone twice compares")
    local cells = pane.start.saved.list.rows[1].cells
    assertTrue(has(cells.found:GetText(), "+1 new"))
    -- another character, elsewhere: before it runs, the figures of the other place are not shown as this one's
    me.zone = "Durotar"
    NS.SavedDetail.Select(e.id)
    paint(pane)
    local detail = NS.Window.Frame().details.search
    assertEqual(cells.found:GetText(), "-")
    assertTrue(has(detail.note:GetText(), "Winterspring"), detail.note:GetText())
    assertFalse(detail.stats[1]:IsShown() or detail.names:IsShown())
    -- red under: Winterspring's people as "not online" and Durotar's as "new"
    run(row("Tam", { area = "Durotar" }))
    assertEqual(e.delta, nil, "a first run")
    assertEqual(S.DeltaLines(e).first, "First run: nothing to compare with yet.")
    assertEqual(cells.found:GetText(), "1")
    run(row("Tam", { area = "Durotar" }), row("Ann", { area = "Durotar" }))
    assertEqual(S.NewText(e), "+1 new")
    -- a partial run somewhere else keeps nobody of the other place
    S.Commit(e.id, { { key = "Orla-r", level = 5 } }, 10, 1, true, 'z-"Felwood"')
    assertEqual(e.last, nil)
    S.Commit(e.id, { { key = "Orla-r", level = 5 } }, 20, 1, false, 'z-"Felwood"')
    assertEqual(e.delta, nil)
    -- new terms forget which one it was
    S.Edit(e.id, 'z-"Westfall"')
    assertEqual(e.ran, nil)
end))

test("words_two_realms: the same text sent on another realm or side is another search too", fresh(function(pane)
    local realm, side = M.GetRealmName, M.UnitFactionGroup
    local e = S.Create("Around", "$mylevel-3$-$mylevel+3$")
    local function run(...)
        assertTrue(S.Run(e.id))
        reply(...)
        ST.ToStart()
        paint(pane)
    end
    local function to(name, faction)
        M.GetRealmName = function() return name end
        M.UnitFactionGroup = function() return faction, faction end
    end
    local ok, err = pcall(function()
        to("SampleRealm", "Alliance")
        run(row("Pom"))
        run(row("Pom"), row("Kim"))
        assertEqual(S.NewText(e), "+1 new")
        for _, there in ipairs({ { "OtherRealm", "Alliance" }, { "OtherRealm", "Horde" } }) do
            to(there[1], there[2])
            -- red under: the last run told by its text alone, the same on two characters of one level
            assertTrue(S.IsElsewhere(e))
            assertEqual(S.FoundText(e), "")
            assertEqual(S.DeltaLines(e).first, "Its last run was on another realm or faction, so nothing is compared.")
            run(row("Tam"))
            assertEqual(e.delta, nil, "a first run")
            assertFalse(S.IsElsewhere(e))
        end
        run(row("Tam"), row("Zul"))
        assertEqual(S.NewText(e), "+1 new")
        S.Edit(e.id, "$mylevel$")
        assertEqual(e.ranAt, nil)
        -- a run kept before the realm was: told by its text, as it was
        run(row("Tam"))
        e.ranAt = nil
        assertFalse(S.IsElsewhere(e))
    end)
    M.GetRealmName, M.UnitFactionGroup = realm, side
    if not ok then error(err, 0) end
end))

test("words_builder_levels: a level box takes a level from 1 up or a level word, and names anything else", fresh(function()
    B.Open({ spec = 'g-"Tin Whistles"' })
    local f = B.Frame()
    -- red under: "0" and "-5" dropped without a word, the search then for every level
    for _, bad in ipairs({ "0", "-5", "1e1", "0x1F", "99999999", "abc" }) do
        f.boxes.minLevel:SetText(bad)
        f.boxes.minLevel:__fire("OnTextChanged", true)
        assertTrue(has(f.sends:GetText(), bad .. " is not a level."), bad .. ": " .. tostring(f.sends:GetText()))
        assertFalse(f.searchButton:IsEnabled(), bad)
    end
    f.boxes.minLevel:SetText("12")
    f.boxes.minLevel:__fire("OnTextChanged", true)
    assertTrue(f.searchButton:IsEnabled())
end))

test("words_saved_before: a search saved before this compares with its last run as ever", fresh(function()
    local e = S.Create("Old", 'g-"Tin Whistles"')
    e.lastRun, e.found, e.last = 5, 1, { [Store.Key("Pom")] = 30 }
    -- red under: every run stored before this taken for a run of another search
    assertEqual(S.FoundText(e), "1")
    assertTrue(S.Run(e.id))
    reply(row("Pom"), row("Zul"))
    assertEqual(S.NewText(e), "+1 new")
    assertEqual(e.ran, nil, "nothing kept for a search with no words")
end))

-- ── the default searches ────────────────────────────────────────────────────────────────────

local NAMES = "My guild|My zone|No guild, in my zone|Around my level|No guild, around my level"
local function names(list)
    local out = {}
    for i, e in ipairs(list) do out[i] = e.name end
    return table.concat(out, "|")
end

test("defaults_first_login: a new history has the five searches, once, and one deleted stays away", function()
    local iNS = T.enableAddon()
    local saved = iNS.db.global.saved
    assertEqual(names(saved.list), NAMES)
    local guildless = 0
    for _, e in ipairs(saved.list) do if e.filters then guildless = guildless + (e.filters.noGuild and 1 or 0) end end
    assertEqual(guildless, 2)
    iNS.Saved.Delete(saved.list[2].id)
    iNS.Saved.Delete(saved.list[1].id)
    iNS.db.global.schemaVersion = 6
    -- red under: a step that goes by the stamp alone, or by which names are there
    iNS:RunMigrations()
    assertEqual(#saved.list, 3, "deleted for good")
    assertEqual(iNS.db.global.schemaVersion, iNS.SCHEMA_VERSION)
end)

test("defaults_upgrade: a list saved by the version before keeps its searches, order, names and ids", function()
    local iNS = T.enableAddon()
    local g = iNS.db.global
    local mine = { id = 4, name = "My guild", terms = { 'g-"Tin Whistles"' }, remind = true, pin = true, created = 7,
        lastRun = 9, found = 2, queries = 1, last = { ["Pom-r"] = 30 } }
    local other = { id = 2, name = "Recruits", terms = { "1-20" }, filters = { noGuild = true }, remind = false, pin = false }
    g.saved = { list = { mine, other }, nextId = 5 }
    g.schemaVersion = 6
    iNS:RunMigrations()
    -- red under: the defaults put first, or a search of the same name taken for one of them
    assertEqual(names(g.saved.list), "My guild|Recruits|" .. NAMES)
    assertTrue(g.saved.list[1] == mine and g.saved.list[2] == other)
    assertEqual(mine.terms[1] .. mine.found .. mine.last["Pom-r"] .. tostring(mine.pin), 'g-"Tin Whistles"230true')
    local seen = {}
    for _, e in ipairs(g.saved.list) do
        assertFalse(seen[e.id] == true, "an id of its own")
        seen[e.id] = true
    end
    assertEqual(g.saved.nextId, 10)
    -- a history that never held a saved search
    g.saved, g.schemaVersion = nil, 6
    iNS:RunMigrations()
    assertEqual(names(g.saved.list), NAMES)
end)

test("defaults_run: the five send what they say, the guild's from the guild list, two of them for the guildless", fresh(function(pane)
    S.AddDefaults(Store.SavedSearches())
    assertEqual(names(S.List()), NAMES)
    paint(pane)
    local finds = {}
    for i, r in ipairs(pane.start.saved.list.rows) do if i <= 5 then finds[i] = r.cells.finds:GetText() end end
    assertEqual(table.concat(finds, "|"), "Guild: Copper Lanterns|Zone: Winterspring|"
        .. "Zone: Winterspring · only without a guild|27-33|27-33 · only without a guild")
    local sends = { [2] = 'z-"Winterspring"', [3] = 'z-"Winterspring"', [4] = "27-33", [5] = "27-33" }
    for i, want in pairs(sends) do
        assertTrue(S.Run(S.List()[i].id))
        assertEqual(server.sent[#server.sent], want)
        reply(row("Pom"), row("Zul", { fullGuildName = "Tin Whistles" }))
        assertEqual(S.List()[i].found, (i == 3 or i == 5) and 1 or 2)
    end
    local n = #server.sent
    assertTrue(S.Run(S.List()[1].id))
    assertTrue(Runner.State().asking, "the guild list is asked")
    assertEqual(#server.sent, n)
end))
