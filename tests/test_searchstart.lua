-- tests/test_searchstart.lua — modules/SearchStart.lua and the Search tab around it (the UX redesign, screen
-- *Saved searches*): the start page's two tables and what a click on them does, the ways back to it, the
-- recent searches (NS.Saved.Recent), and which button is the next step.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, S, Runner, ST, P = NS.Store, NS.Saved, NS.WhoRunner, NS.SearchTab, NS.SearchStart

local server

-- A /who that answers `n` people of `total` to every query once reply() is called.
local function install(n, total)
    server = { sent = {}, count = 0 }
    M.C_FriendList = {
        SendWho = function(text) server.sent[#server.sent + 1] = text end,
        SetWhoToUi = function() end,
        GetNumWhoResults = function() return server.count, total or server.count end,
        GetWhoInfo = function(i)
            return { fullName = "P" .. string.rep("x", i), fullGuildName = "RUNT", level = 20, raceStr = "Orc",
                classStr = "Warrior", filename = "WARRIOR", area = "Durotar", gender = 0 }
        end,
    }
    server.n = n
end
local function reply()
    server.count = server.n
    NS.addon.OnWhoListUpdate(NS.addon, "WHO_LIST_UPDATE")
end

local function reset()
    Runner.Stop()
    Runner.Clear()
    ST.ClearFilters()
    S.ResetState()
    NS.SavedDetail.Clear()
end

-- Each case: a fresh store and an idle runner under the open Search tab, everything put back after.
local function fresh(fn)
    return function()
        local before, realFL = Store.Attach({}), M.C_FriendList
        reset()
        install(1)
        NS.MainWindow.Open("search")
        local pane = NS.Window.Frame().panes.search
        pane.box:SetText("")
        local ok, err = pcall(fn, pane)
        NS.SearchBuilder.Close()
        reset()
        pane.box:SetText("")
        NS.Window.Hide()
        M.C_FriendList = realFL
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

-- Paint with room for the rows: the mock answers no geometry unarmed.
local function paint(pane)
    NS.Window.Render()
    for _, t in ipairs({ pane.start.saved, pane.start.recent }) do
        t.list.frame:__setGeom(500, 220)
        t.list:Resize()
    end
end
local function click(b) b:__fire("OnClick", "LeftButton") end
local function recents()
    local out = {}
    for _, r in ipairs(S.Recent()) do out[#out + 1] = r.text end
    return table.concat(out, ",")
end

test("start_page: the saved searches in words with what changed, and the recent ones", fresh(function(pane)
    paint(pane)
    assertTrue(pane.start:IsShown() and not pane.results:IsShown(), "no search in hand: the start page")
    assertTrue(pane.start.empty:IsShown(), "says how to save one")
    assertFalse(pane.start.recent.host:IsShown(), "no recents, no table")
    assertEqual(NS.Window.Frame().foot.left:GetText(), "")

    local a = S.Create("RUNT online", 'g-"RUNT"')
    S.Create("Healers", { "60 c-Priest", "60 c-Druid" })
    S.Commit(a.id, { { key = "Pom-r", level = 48 } }, os.time() - 600, 1)
    S.Commit(a.id, { { key = "Pom-r", level = 48 }, { key = "Zul-r", level = 60 } }, os.time() - 600, 1)
    S.NoteRecent('z-"Westfall" 10-20', os.time() - 7200)
    paint(pane)
    local saved, recent = pane.start.saved.list.rows, pane.start.recent.list.rows
    assertFalse(pane.start.empty:IsShown())
    assertEqual(saved[1].cells.name:GetText(), "RUNT online")
    assertEqual(saved[1].cells.finds:GetText(), "Guild: RUNT")
    assertEqual(saved[1].cells.last:GetText(), "10 min")
    local found = saved[1].cells.found:GetText()
    assertTrue(found:find("^2 ") ~= nil and found:find("+1 new", 1, true) ~= nil, found)
    assertEqual(saved[2].cells.finds:GetText(), "Priest, Druid · Level 60")
    assertEqual(saved[2].cells.last:GetText(), "never")
    assertEqual((NS.Tip.Read(saved[2])), "Sends 60 c-Priest · 60 c-Druid")
    assertTrue(saved[1].run.primary and not recent[1].run.primary, "Run is the saved row's next step")
    assertEqual(recent[1].cells.search:GetText(), "Zone: Westfall · 10-20")
    assertEqual(NS.Window.Frame().foot.left:GetText(), "2 saved searches")
    for _, t in ipairs({ pane.start.saved, pane.start.recent }) do
        for key, b in pairs(t.head.cols) do
            assertTrue(key == "run" or NS.Tip.Read(b) ~= nil, "a header tooltip on " .. key)
        end
    end
    -- a click shows it in the right pane, its row marked
    click(saved[1])
    assertEqual(NS.SavedDetail.Selected(), a.id)
    assertEqual(NS.Window.Frame().details.search.title:GetText(), "RUNT online")
    -- leaving the tab drops it
    NS.MainWindow.Open("history")
    assertEqual(NS.SavedDetail.Selected(), nil)
    NS.MainWindow.Open("search")
end))

test("start_page_run: a row's Run sends inside the click, and the results take the page's place", fresh(function(pane)
    S.Create("RUNT online", 'g-"RUNT"')
    S.NoteRecent("60 c-Priest + 60 c-Druid", 1000)
    paint(pane)
    NS.MainWindow.ShowCard("Someone-r")
    click(pane.start.saved.list.rows[1].run)
    assertEqual(server.sent[1], 'g-"RUNT"')
    assertTrue(pane.results:IsShown() and not pane.start:IsShown())
    assertEqual(NS.MainWindow.CardKey(), nil, "a new search clears the card")
    reply()
    assertTrue(ST.ToStart())
    paint(pane)
    assertEqual(recents(), 'g-"RUNT",60 c-Priest + 60 c-Druid', "the run is the newest")
    click(pane.start.recent.list.rows[2].run)
    assertEqual(server.sent[2], 'c-"Priest" 60', "a recent search runs its terms in turn")
    assertEqual(Runner.State().n, 2)
end))

test("start_page_back: Enter on an empty box or its clear mark goes back, never while a search runs", fresh(function(pane)
    pane.box:SetText("orc")
    click(pane.searchButton)
    NS.MainWindow.ShowCard("Someone-r")
    pane.box:SetText("")
    pane.box:__fire("OnEnterPressed")
    assertTrue(Runner.State().running, "a running search is not dropped")
    assertTrue(pane.results:IsShown())
    assertEqual(NS.MainWindow.CardKey(), "Someone-r", "nor the card")
    reply()
    ST.SetFilter("class", "WARRIOR")
    pane.box:__fire("OnEnterPressed")
    assertTrue(pane.start:IsShown() and not pane.results:IsShown(), "Enter on the empty box")
    assertEqual(Runner.State().search, nil)
    assertEqual(next(ST.Filters()), nil, "the filters went with the results")
    assertEqual(NS.MainWindow.CardKey(), nil)
    pane.box:SetText("orc")
    click(pane.searchButton)
    reply()
    pane.box:SetText("")
    assertTrue(pane.results:IsShown(), "an emptied box alone keeps the results")
    pane.box.clear:__fire("OnClick", "LeftButton")
    assertTrue(pane.start:IsShown(), "the clear mark")
    assertEqual(#server.sent, 2, "none of it sent a /who")
end))

test("search_box_follows: a search started from a row or the builder is the box's text, whatever it held", fresh(function(pane)
    -- (1) the recent row of the search last typed
    pane.box:SetText('n-"Pom"')
    click(pane.searchButton)
    reply()
    -- (2) the clear mark hands the box the keys, and a click elsewhere does not take them
    pane.box:SetText("")
    pane.box:SetFocus()
    ST.ToStart()
    paint(pane)
    click(pane.start.recent.list.rows[1].run)
    assertEqual(pane.box:GetText(), 'n-"Pom"', "a recent row")
    assertFalse(pane.box:HasFocus())
    reply()
    click(pane.searchButton)
    assertEqual(server.sent[#server.sent], 'n-"Pom"', "Search sends it again, it does not go back")
    reply()
    -- a saved row, the box focused
    local e = S.Create("Zul", "n-Zul")
    pane.box:SetText("")
    pane.box:SetFocus()
    assertTrue(S.Run(e.id))
    assertEqual(pane.box:GetText(), 'n-"Zul"', "a saved search")
    assertFalse(pane.box:HasFocus())
    reply()
    -- (3) the box's Foo, then the builder's Bar and Foo
    pane.box:SetText("Foo")
    click(pane.searchButton)
    reply()
    for _, text in ipairs({ "Bar", "Foo" }) do
        NS.SearchBuilder.Open({ spec = text })
        NS.SearchBuilder.Search()
        assertEqual(pane.box:GetText(), text, "the builder's")
        reply()
    end
    -- a typed /who follows too, but never into a box being typed in
    pane.box:SetText("Bar")
    Runner.Start("Foo")
    assertEqual(pane.box:GetText(), "Foo", "a typed /who for the text last run here")
    reply()
    pane.box:SetText("half a na")
    pane.box:SetFocus()
    Runner.Start("Baz")
    assertEqual(pane.box:GetText(), "half a na")
    pane.box:ClearFocus()
end))

test("start_page_test_mode: going back from the sample search leaves the runner's own alone", fresh(function(pane)
    assertTrue(Runner.Start({ "n-Pom", "n-Zul" }))
    local was = Runner.State().search
    NS.ToggleTestMode()
    local ok, err = pcall(function()
        assertTrue(ST.ToStart())
        assertTrue(pane.start:IsShown(), "the sample's start page")
        assertEqual(Runner.State().search, nil)
    end)
    NS.ToggleTestMode()
    if not ok then error(err, 0) end
    local st = Runner.State()
    assertTrue(st.running and st.waiting, "still in flight")
    assertEqual(st.search, was)
    assertTrue(pane.results:IsShown())
    reply()
    assertEqual(Runner.State().found, 1, "and its reply lands")
    -- a finished one comes back too
    Runner.Stop()
    NS.ToggleTestMode()
    ST.ToStart()
    NS.ToggleTestMode()
    assertEqual(Runner.State().search, was)
    assertEqual(#Runner.Results(), 1)
end))

test("start_page_in_flight: a saved search run over one in flight replaces it, and stamps only itself", fresh(function()
    local a, b = S.Create("One", "n-One"), S.Create("Two", "n-Two")
    assertTrue(S.Run(a.id))
    assertTrue(S.Run(b.id), "the runner's own rule: a new search replaces the one before")
    assertEqual(S.Pending(), b.id)
    reply()
    assertEqual(S.Get(a.id).lastRun, nil, "the replaced run stamps nothing")
    assertTrue(S.Get(b.id).lastRun ~= nil)
    assertEqual(recents(), 'n-"Two",n-"One"')
end))

test("recent_searches: newest first, each text once, ten at most, only for a search that started", fresh(function()
    for i = 1, 12 do S.NoteRecent("n-" .. string.char(96 + i), i) end
    assertEqual(#S.Recent(), S.RECENT_CAP)
    assertEqual(S.Recent()[1].text, "n-l")
    S.NoteRecent("n-h", 50)
    assertEqual(#S.Recent(), S.RECENT_CAP, "a repeat moves, it does not add")
    assertEqual(S.Recent()[1].text, "n-h")
    assertEqual(S.Recent()[1].t, 50)
    assertEqual(select(2, recents():gsub("n%-h", "")), 1, "listed once")
    -- a refused send notes nothing
    M.C_FriendList.SendWho = nil
    local before = recents()
    Runner.Start("n-Refused")
    assertEqual(recents(), before)
    install(1)
    assertTrue(Runner.Start({ "n-Pom", "n-Zul" }))
    assertEqual(S.Recent()[1].text, 'n-"Pom" + n-"Zul"', "kept as text that runs both again")
end))

test("box_after_test_mode: the sample search's text goes with the sample, and what the player typed stays", fresh(function(pane)
    local function sampled()
        NS.ToggleTestMode()
        NS.Window.Render()
        assertTrue(pane.box:GetText() ~= "" and pane.box:GetText() == Runner.State().search, "the box shows the sample's search")
    end
    -- red under: the sample's text left in the box over an empty start page
    sampled()
    NS.ToggleTestMode()
    NS.Window.Render()
    assertEqual(pane.box:GetText(), "", "nothing was typed before")
    pane.box:SetText("orc")
    sampled()
    NS.ToggleTestMode()
    NS.Window.Render()
    assertEqual(pane.box:GetText(), "orc", "what was there before the sample comes back")
    sampled()
    pane.box:SetText("troll")
    NS.ToggleTestMode()
    NS.Window.Render()
    assertEqual(pane.box:GetText(), "troll", "typed over the sample: the player's own")
    -- Home empties the sample first
    pane.box:SetText("")
    sampled()
    ST.ToStart()
    NS.ToggleTestMode()
    NS.Window.Render()
    assertEqual(pane.box:GetText(), "")
    -- a real search in hand is written back, as ever
    Runner.Start("n-Real")
    reply()
    NS.Window.Render()
    sampled()
    NS.ToggleTestMode()
    NS.Window.Render()
    assertEqual(pane.box:GetText(), Runner.State().search)
end))

test("recent_searches_purged: Purge history empties the table on show; the saved searches stay", fresh(function(pane)
    S.Create("Kept", "n-Kept")
    S.NoteRecent("n-Gone", 10)
    NS.Window.Render()
    assertTrue(pane.start.recent.host:IsShown(), "one recent search listed")
    Store.Purge()
    assertFalse(pane.start.recent.host:IsShown(), "gone from the page at once")
    assertEqual(#S.Recent(), 0)
    assertEqual(S.Count(), 1)
end))

test("recent_searches_test_mode: a search over the sample world is noted nowhere", fresh(function()
    S.NoteRecent("n-Real", 10)
    NS.ToggleTestMode()
    local ok, err = pcall(function()
        local sample = recents()
        assertTrue(sample:find("n-Real", 1, true) == nil and sample ~= "", "the sample's own list")
        assertTrue(Runner.Start("n-Typed"))
        assertEqual(recents(), sample)
    end)
    NS.ToggleTestMode()
    if not ok then error(err, 0) end
    assertEqual(recents(), "n-Real")
end))

test("search_next_step: Search is primary while idle or with other text; Save needs something to save", fresh(function(pane)
    NS.Window.Render()
    assertTrue(pane.searchButton.primary, "idle")
    assertFalse(pane.saveButton:IsEnabled(), "nothing to save")
    pane.box:SetText("orc")
    pane.box:__fire("OnTextChanged", true)
    assertTrue(pane.saveButton:IsEnabled(), "the box's text")
    install(50, 120)
    pane.box:SetText("1-60")
    click(pane.searchButton)
    assertFalse(pane.searchButton.primary, "waiting for the reply")
    pane.box:SetText("troll")
    pane.box:__fire("OnTextChanged", true)
    assertTrue(pane.searchButton.primary, "another search typed")
end))

test("start_page_room: the recents keep their rows, the saved table takes the rest and never fewer than three", function()
    local fixed = P.TITLE_H + P.HEADER_H + 1
    assertEqual(P.SavedHeight(600, 4, 3), fixed + 4 * P.ROW_H, "both fit")
    assertEqual(P.SavedHeight(400, 40, 3), 400 - 8 - fixed - 3 * P.ROW_H, "many saved: the rest of the room")
    assertEqual(P.SavedHeight(200, 40, 10), fixed + 3 * P.ROW_H, "never fewer than three")
    assertEqual(P.SavedHeight(400, 40, 0), 400, "no recents: all of it")
    assertEqual(P.SavedHeight(600, 0, 0), fixed + 2 * P.ROW_H, "room for the empty line")
end)

-- ── the filters and the box belong to the search in hand ────────────────────────────────────────

test("search_filters_go: another search, from any way in, starts with no filters, and Save keeps none", fresh(function(pane)
    local e = S.Create("Recruits", "1-20", { noGuild = true })
    S.NoteRecent('z-"Durotar"', os.time() - 60)
    -- a saved search still brings its own
    local function runSaved()
        assertTrue(S.Run(e.id))
        assertTrue(ST.Filters().noGuild, "the saved search's own filter")
        reply()
        assertEqual(ST.Counts(), 0)
    end
    local ways = {
        ["a recent row"] = function() ST.Submit('z-"Durotar"') end,
        ["the box"] = function() pane.box:SetText("orc"); click(pane.searchButton) end,
        ["the builder"] = function() NS.SearchBuilder.Open({ spec = 'g-"RUNT"' }); NS.SearchBuilder.Search() end,
        ["a guild's button"] = function() NS.GuildsTab.WhoAllOf("RUNT") end,
        ["a typed /who, the window shut"] = function() NS.Window.Hide(); Runner.Start("n-Pom") end,
    }
    for way, run in pairs(ways) do
        runSaved()
        run()
        assertEqual(next(ST.Filters()), nil, way)
        reply()
        assertEqual(ST.Counts(), 1, way)
        NS.MainWindow.Open("search")
    end
    runSaved()
    ST.Submit('g-"RUNT"')
    reply()
    ST.SaveSearch()
    NS.SearchBuilder.Save()
    local list = S.List()
    assertEqual(#list, 2, "kept")
    for _, s in ipairs(list) do
        if s.id ~= e.id then assertEqual(s.filters and next(s.filters), nil, "no filter of the search before") end
    end
end))

test("search_box_typed_twice: the text run before another search is that search's no more", fresh(function(pane)
    pane.box:SetFocus()
    pane.box:SetText("runt")
    ST.Submit("runt", pane)
    assertFalse(pane.searchButton.primary, "the search in hand, though the runner writes it another way")
    Runner.Stop()
    install(50, 120)
    pane.box:ClearFocus()
    assertTrue(Runner.Start('z-"Durotar"'), "a typed /who")
    pane.box:SetText("runt")
    pane.box:__fire("OnTextChanged", true)
    assertTrue(pane.searchButton.primary, "another search")
    assertTrue(ST.Submit("runt", pane), "sent while the other waits")
    assertFalse(Runner.State().search == 'z-"Durotar"', "the new search is in hand")
    -- a refused search is not what ran
    reply()
    local was = Runner.State().search
    M.C_FriendList.SendWho = nil
    assertFalse(ST.Submit("troll", pane))
    assertEqual(Runner.State().search, was)
    pane.box:SetText("troll")
    pane.box:__fire("OnTextChanged", true)
    assertTrue(pane.searchButton.primary, "still to be searched")
end))

test("search_box_sample: test mode's sample search leaves the box with it, a typed text stays", fresh(function(pane)
    NS.ToggleTestMode()
    local sample = pane.box:GetText()
    pane.box:SetFocus()   -- a click in the box alone types nothing
    NS.ToggleTestMode()
    pane.box:ClearFocus()
    assertTrue(sample ~= "", "the sample was in it")
    assertEqual(pane.box:GetText(), "")
    assertTrue(pane.start:IsShown())
    assertFalse(ST.CanSave(), "nothing to save")
    NS.ToggleTestMode()
    pane.box:SetText("half a na")
    NS.ToggleTestMode()
    assertEqual(pane.box:GetText(), "half a na")
end))

test("search_over_sample: Search on the sample's own text, the box focused, leaves the text that ran", fresh(function(pane)
    -- red under: the box put back to what it held before the sample, while the search it says runs
    for _, before in ipairs({ "", "old words" }) do
        pane.box:SetText(before)
        NS.ToggleTestMode()
        local ok, err = pcall(function()
            local text = pane.box:GetText()
            assertTrue(text ~= "" and text ~= before, "the sample's text")
            pane.box:SetFocus()
            click(pane.searchButton)
            assertEqual(Runner.State().search, text)
            assertEqual(pane.box:GetText(), text, "while it runs")
            reply()
            assertEqual(pane.box:GetText(), text, "after the reply")
        end)
        pane.box:ClearFocus()
        NS.ToggleTestMode()
        if not ok then error(err, 0) end
        assertFalse(pane.box:GetText() == before, "nor when test mode is turned off")
        Runner.Clear()
    end
end))

test("search_draft_test_mode: text typed over a search in hand outlasts test mode, the sample's does not", fresh(function(pane)
    pane.box:SetText("orc")
    click(pane.searchButton)
    reply()
    local ran = Runner.State().search
    local function through(over)
        NS.ToggleTestMode()
        if over then over() end
        NS.ToggleTestMode()
        assertEqual(Runner.State().search, ran)
        return pane.box:GetText()
    end
    assertEqual(through(), ran, "nothing typed: the search in hand")
    pane.box:SetText("half a search")
    assertEqual(through(), "half a search", "typed before test mode")
    assertEqual(through(function() pane.box:SetText("troll") end), "troll", "typed in test mode")
    pane.box:SetText("half a search")
    assertEqual(through(function()
        pane.box:SetText("")
        ST.ToStart()
    end), ran, "the sample's start page leaves nothing typed")
    -- a search the box has not shown yet is written, not the text from before it
    NS.Window.Hide()
    Runner.Start("n-Zul")
    reply()
    ran = Runner.State().search
    NS.ToggleTestMode()
    NS.MainWindow.Open("search")
    NS.ToggleTestMode()
    assertEqual(pane.box:GetText(), ran, "the newer search")
end))

test("search_continue_test_mode: Search still continues a split search, and Save keeps its filters, after test mode", fresh(function(pane)
    install(50, 120)
    pane.box:SetFocus()
    pane.box:SetText("z-durotar")
    click(pane.searchButton)
    reply()
    local st = Runner.State()
    assertTrue(st.canContinue and st.search ~= "z-durotar", "split, and written another way by the runner")
    ST.SetFilter("class", "WARRIOR")
    local kept
    local open = NS.SearchBuilder.Open
    NS.SearchBuilder.Open = function(o) kept = o.filters end
    NS.ToggleTestMode()
    local ok, err = pcall(ST.SaveSearch)
    local inSample = kept
    NS.ToggleTestMode()
    if ok then ok, err = pcall(ST.SaveSearch) end
    NS.SearchBuilder.Open = open
    if not ok then error(err, 0) end
    assertEqual(inSample, nil, "the sample's filters are not this search's")
    assertEqual(kept and kept.class, "WARRIOR")
    assertEqual(pane.box:GetText(), "z-durotar")
    click(pane.searchButton)
    assertEqual(Runner.State().run, st.run, "the same search goes on")
    assertEqual(Runner.State().found, st.found)
    assertEqual(#server.sent, 2)
    pane.box:ClearFocus()
end))

test("start_page_drag: a drag lays the page out once a frame and reads the searches once, at its end", fresh(function(pane)
    for i = 1, 30 do S.Create("Search " .. i, "n-Pom") end
    paint(pane)
    for _ = 1, 4 do M.__fireTimers() end
    local host, reads, lays = pane.start, 0, 0
    local list, set = S.List, host.saved.host.SetHeight
    S.List = function(...) reads = reads + 1 return list(...) end
    rawset(host.saved.host, "SetHeight", function(self, h) lays = lays + 1 return set(self, h) end)
    local grip = NS.Window.Frame().resizeGrip
    local ok, err = pcall(function()
        grip:__fire("OnMouseDown", "LeftButton")
        for frame = 1, 5 do
            for tick = 1, 3 do
                host:__setGeom(600 + frame * 10 + tick, 400 + frame * 10 + tick)
                host:__fire("OnSizeChanged")
            end
            assertEqual(lays, frame - 1, "nothing inside the size ticks")
            M.__fireTimers()
            assertEqual(lays, frame, "one pass a frame")
        end
        assertEqual(reads, 0, "no read of the searches while sizing")
        grip:__fire("OnMouseUp", "LeftButton")
        assertEqual(reads, 1, "one redraw at the release")
    end)
    S.List = list
    rawset(host.saved.host, "SetHeight", nil)
    host:__setGeom(nil, nil)
    if not ok then error(err, 0) end
end))
