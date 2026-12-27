-- tests/test_searchtab.lua — modules/SearchTab.lua (BW-SEARCH, spec §4.1, §4.2): the Search tab's local
-- filters, its sort and grouping, its progress line with Continue and Stop, and the footer's count.
local T = _G.BW_TEST
local tipLines = dofile("tests/tip_lines.lua")
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, Runner, ST = NS.Store, NS.WhoRunner, NS.SearchTab

-- ── a fake /who server (tests/test_who.lua's, cut down) ─────────────────────────────────────────

local server

local function row(name, over)
    local r = { fullName = name, fullGuildName = "", level = 60, raceStr = "Orc", classStr = "Warrior",
        filename = "WARRIOR", area = "Durotar", gender = 0 }
    for k, v in pairs(over or {}) do r[k] = v end
    return r
end

local function install(answer)
    server = { sent = {}, rows = {}, total = 0, pending = nil }
    M.C_FriendList = {
        SendWho = function(text)
            server.sent[#server.sent + 1] = text
            local rows, total = answer(text)
            server.pending = { rows = rows or {}, total = total }
        end,
        SetWhoToUi = function() end,
        GetNumWhoResults = function() return #server.rows, server.total end,
        GetWhoInfo = function(i) return server.rows[i] end,
    }
end

local function reply()
    local p = assert(server.pending, "a reply with no query in flight")
    server.pending = nil
    server.rows, server.total = p.rows, p.total or #p.rows
    NS.addon.OnWhoListUpdate(NS.addon, "WHO_LIST_UPDATE")
end

-- Five people: two guilds and the guildless, three classes, three zones, levels 12 to 60.
local FIVE = {
    row("Zul", { fullGuildName = "Raiders", level = 60, classStr = "Rogue", filename = "ROGUE", area = "Orgrimmar" }),
    row("Kim", { fullGuildName = "Raiders", level = 58, raceStr = "Troll", classStr = "Mage", filename = "MAGE" }),
    row("Bob", { level = 12, classStr = "Mage", filename = "MAGE", area = "Mulgore", raceStr = "Tauren" }),
    row("Ann", { fullGuildName = "Night Watch", level = 60, area = "Orgrimmar" }),
    row("Dae'gun", { fullGuildName = "Night Watch", level = 41 }),
}

-- Each case: a fresh store, the runner cleared, the tab's filters and sort put back, the window shut,
-- the real C_FriendList back after.
local function fresh(fn)
    return function()
        local before = Store.Attach({})
        Runner.Stop()
        Runner.Clear()
        ST.ClearFilters()
        ST.SetSort("name", false)
        ST.SetGroupBy("none")
        local realFL = M.C_FriendList
        local ok, err = pcall(fn)
        NS.Window.Hide()
        Runner.Stop()
        Runner.Clear()
        ST.ClearFilters()
        ST.SetSort("name", false)
        ST.SetGroupBy("none")
        M.C_FriendList = realFL
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

-- The five people found by one search typed into the open Search tab; answers the tab's pane.
local function searchFive()
    install(function() return FIVE end)
    NS.MainWindow.Open("search")
    local pane = NS.Window.Frame().panes.search
    pane.box:SetText("orc")
    pane.searchButton:GetScript("OnClick")(pane.searchButton, "LeftButton")
    reply()
    NS.Window.Render()
    return pane
end

local function names(items)
    local out = {}
    for _, it in ipairs(items) do
        if it.kind == "row" then out[#out + 1] = it.row.name else out[#out + 1] = "[" .. it.label .. "]" end
    end
    return table.concat(out, ",")
end

-- ── the cases ───────────────────────────────────────────────────────────────────────────────────

test("searchtab_filters_local: the filters narrow the results without a new /who", fresh(function()
    local pane = searchFive()
    assertEqual(#server.sent, 1, "one search sent")
    assertEqual(ST.Counts(), 5)
    assertEqual(NS.Window.Frame().foot.left:GetText(), "5 people found", "the footer's count")

    ST.SetFilter("class", "MAGE")
    assertEqual(names(ST.View()), "Bob,Kim", "class")
    local shown, total = ST.Counts()
    assertEqual(shown, 2)
    assertEqual(total, 5)
    NS.Window.Render()
    assertEqual(NS.Window.Frame().foot.left:GetText(), "2 of 5 people shown", "the footer says what the filters left")

    ST.SetFilter("level", { 50, 59 })
    assertEqual(names(ST.View()), "Kim", "class and level band together")
    ST.ClearFilters()
    ST.SetFilter("level", { 60, 60 })
    assertEqual(names(ST.View()), "Ann,Zul", "level")
    ST.ClearFilters()
    ST.SetFilter("race", "Tauren")
    assertEqual(names(ST.View()), "Bob", "race")
    ST.ClearFilters()
    ST.SetFilter("zone", "Orgrimmar")
    assertEqual(names(ST.View()), "Ann,Zul", "zone")
    ST.ClearFilters()
    ST.SetFilter("guild", "Night Watch")
    assertEqual(names(ST.View()), "Ann,Dae'gun", "guild")
    ST.SetFilter("noGuild", true)
    assertEqual(names(ST.View()), "Bob", "no guild replaces the guild filter")
    assertEqual(ST.Filters().guild, nil)
    ST.SetFilter("guild", "Raiders")
    assertEqual(ST.Filters().noGuild, nil, "and a guild replaces no guild")
    assertEqual(names(ST.View()), "Kim,Zul")
    ST.ClearFilters()
    assertEqual(#ST.View(), 5, "Clear filters shows everyone again")
    assertEqual(#server.sent, 1, "no filter sent a /who")

    -- the Filter menu offers what the results hold
    local classes = ST.Options("class")
    assertEqual(#classes, 3, "three classes in the results")
    local zones = ST.Options("zone")
    assertEqual(zones[1].value, "Durotar")
    local bands = ST.Options("level")
    assertTrue(#bands >= 3, "level bands of the results")
    assertTrue(pane.filterButton ~= nil, "the Filter button")
    assertEqual(ST.MatchCount({ class = "MAGE" }), 2, "MatchCount counts a filter set without keeping it")
end))

test("searchtab_sort: every column sorts both ways, ties by name, and Group by heads the groups", fresh(function()
    local pane = searchFive()
    assertEqual(names(ST.View()), "Ann,Bob,Dae'gun,Kim,Zul", "name ascending by default")
    ST.SetSort("level")
    assertEqual(names(ST.View()), "Bob,Dae'gun,Kim,Ann,Zul", "level ascending, ties by name")
    ST.SetSort("level")
    local st = ST.Sort()
    assertEqual(st.col, "level")
    assertTrue(st.desc, "a second click on the column turns it round")
    assertEqual(names(ST.View()), "Ann,Zul,Kim,Dae'gun,Bob", "level descending, ties still by name")
    ST.SetSort("guild")
    assertFalse(ST.Sort().desc, "a new column starts ascending")
    assertEqual(names(ST.View()), "Ann,Dae'gun,Kim,Zul,Bob", "guild ascending, the guildless last")
    ST.SetSort("class")
    assertEqual(names(ST.View()), "Bob,Kim,Zul,Ann,Dae'gun", "class")
    ST.SetSort("zone")
    assertEqual(names(ST.View()), "Dae'gun,Kim,Bob,Ann,Zul", "zone")
    ST.SetSort("race")
    assertEqual(names(ST.View()), "Ann,Dae'gun,Zul,Bob,Kim", "race")
    assertEqual(NS.db.profile.search.sort, "race", "the sort is remembered")

    -- seen and info: the most seen and the inspected first on the first click
    local now = NS.Capture.now()
    Store.Record({ name = "Kim", level = 50, zone = "Durotar", source = "nameplate", t = now - 10 * 86400 })
    Store.Record({ name = "Dae'gun", level = 40, zone = "Durotar", source = "nameplate", t = now - 9 * 86400 })
    Store.Record({ name = "Dae'gun", level = 41, zone = "Mulgore", source = "nameplate", t = now - 8 * 86400 })
    assertTrue(ST.Known(Store.Key("Kim")), "seen ten days ago")
    assertFalse(ST.Known(Store.Key("Bob")), "first seen by this search")
    ST.SetSort("seen")
    assertEqual(names(ST.View()), "Dae'gun,Kim,Ann,Bob,Zul", "times seen, the new ones last")
    ST.SetSort("seen")
    assertEqual(names(ST.View()), "Ann,Bob,Zul,Kim,Dae'gun", "and turned round")
    Store.Person(Store.Key("Bob")).inspect = { t = now - 7200, items = {} }
    ST.SetSort("info")
    assertEqual(ST.View()[1].row.name, "Bob", "the inspected one first")

    -- the header's column click sorts
    ST.SetSort("name", false)
    NS.Window.Render()
    local head = pane.columns.level
    head:GetScript("OnClick")(head, "LeftButton")
    assertEqual(ST.Sort().col, "level")

    -- Group by heads each group, groups in order, the guildless last
    ST.SetSort("name", false)
    ST.SetGroupBy("guild")
    assertEqual(names(ST.View()), "[Night Watch (2)],Ann,Dae'gun,[Raiders (2)],Kim,Zul,[No guild (1)],Bob")
    ST.SetGroupBy("class")
    assertEqual(names(ST.View()), "[Mage (2)],Bob,Kim,[Rogue (1)],Zul,[Warrior (2)],Ann,Dae'gun")
    ST.SetGroupBy("zone")
    assertEqual(ST.View()[1].label, "Durotar (2)")
    assertEqual(NS.db.profile.search.groupBy, "zone", "the grouping is remembered")
    ST.SetGroupBy("nope")
    assertEqual(ST.GroupBy(), "zone", "an unknown grouping changes nothing")
end))

test("searchtab_old_sort: a sort kept on a column that is gone opens by name, A to Z", fresh(function()
    searchFive()
    local s = NS.db.profile.search
    s.sort, s.desc = "known", true
    -- red under: the gone column's direction kept for the names
    assertFalse(ST.Sort().desc)
    assertEqual(names(ST.View()), "Ann,Bob,Dae'gun,Kim,Zul")
    ST.SetSort("name")
    assertTrue(ST.Sort().desc, "the first click on Name turns it round")
end))

-- `fn(pane, pass)`: the tab on show with a search past the cap answered once, the gap on, its own clock moved on
-- by `pass(secs)`.
local function counting(fn)
    return fresh(function()
        local now = 100
        local gap = Runner.GAP
        Runner.GAP = 5
        local clock = Runner.UseClock({ now = function() return now end })
        local ok, err = pcall(function()
            local fifty = {}
            for i = 1, 50 do fifty[i] = row("Lo" .. string.char(96 + i % 26 + 1) .. string.char(96 + math.floor(i / 26) + 1)) end
            install(function(text) if text == "1-60" then return fifty, 108 end return {} end)
            NS.MainWindow.Open("search")
            local pane = NS.Window.Frame().panes.search
            pane.box:SetText("1-60")
            pane.searchButton:GetScript("OnClick")(pane.searchButton, "LeftButton")
            reply()
            fn(pane, function(secs) now = now + secs end)
        end)
        Runner.Stop()
        Runner.UseClock(clock)
        Runner.GAP = gap
        if not ok then error(err, 0) end
    end)
end

-- The one timer the countdown waits on, or nil.
local function tick()
    local t = ST.CountdownTimer()
    return t and M.__timers[#M.__timers].delay or nil
end

test("searchtab_countdown: Continue counts down each second, lights up at 0 and is what sends", counting(function(pane, pass)
    local b = pane.continueButton
    -- red under: a button that offers a press the server will not answer
    assertTrue(b:IsShown())
    assertFalse(b:IsEnabled())
    assertEqual(b.text:GetText(), "Continue in 5 s")
    assertEqual(pane.progress:GetText(), "50 found so far · more to find")
    pass(1.5)
    M.__fireTimers()
    assertEqual(b.text:GetText(), "Continue in 4 s", "3.5 seconds left")
    assertTrue(tick() > 0.5 and tick() < 0.6, "the next repaint is when the figure changes")
    pane.box:GetScript("OnEnterPressed")(pane.box)
    assertEqual(#server.sent, 1, "Enter too early sends nothing")
    pass(3.6)
    M.__fireTimers()
    assertTrue(b:IsEnabled())
    assertEqual(b.text:GetText(), "Continue")
    assertEqual(ST.CountdownTimer(), nil, "nothing left to count")
    assertEqual(#server.sent, 1, "the end of the wait sends nothing")
    b:GetScript("OnClick")(b, "LeftButton")
    assertEqual(#server.sent, 2)
end))

test("searchtab_countdown_held: a new search inside the gap waits on Continue", counting(function(pane, pass)
    pane.box:SetText("n-Zul")
    pane.searchButton:GetScript("OnClick")(pane.searchButton, "LeftButton")
    assertEqual(#server.sent, 1)
    assertEqual(pane.progress:GetText(), "Ready to search · the game answers one /who every few seconds")
    assertEqual(pane.continueButton.text:GetText(), "Continue in 5 s")
    assertEqual(pane.empty:GetText(), "Nobody found so far.")
    pass(6)
    M.__fireTimers()
    pane.box:GetScript("OnEnterPressed")(pane.box)
    assertEqual(server.sent[2], 'n-"Zul"')
end))

test("searchtab_countdown_stops: Stop, Clear, a finished search, another tab and a shut window end it", counting(function(pane, pass)
    assertTrue(ST.CountdownTimer() ~= nil)
    pane.stopButton:GetScript("OnClick")(pane.stopButton, "LeftButton")
    -- red under: a timer that goes on after Stop
    assertEqual(ST.CountdownTimer(), nil, "Stop")
    local function again()
        pass(10)
        assertTrue(Runner.Start("1-60"))
        reply()
        NS.Window.Render()
        assertTrue(ST.CountdownTimer() ~= nil, "counting again")
    end
    again()
    pane.clearButton:GetScript("OnClick")(pane.clearButton, "LeftButton")
    assertEqual(ST.CountdownTimer(), nil, "Clear")
    again()
    NS.MainWindow.Open("history")
    M.__fireTimers()
    assertEqual(ST.CountdownTimer(), nil, "no repaint for a tab that is not on show")
    NS.MainWindow.Open("search")
    assertTrue(ST.CountdownTimer() ~= nil, "and on again with the tab")
    NS.Window.Hide()
    M.__fireTimers()
    assertEqual(ST.CountdownTimer(), nil, "a shut window")
    Runner.Stop()
    NS.MainWindow.Open("search")
    pass(10)
    assertTrue(Runner.Start("n-Zul"))
    reply()
    assertFalse(Runner.State().running)
    assertEqual(ST.CountdownTimer(), nil, "a finished search")
end))

test("searchtab_countdown_disabled: turning the addon off ends the countdown and the wait for the guild list", function()
    local iNS, m = T.enableAddon()
    m.C_FriendList = { SendWho = function() end, SetWhoToUi = function() end,
        GetNumWhoResults = function() return 0, 80 end, GetWhoInfo = function() end }
    iNS.MainWindow.Open("search")
    assertTrue(iNS.SearchTab.Submit("1-60"))
    iNS.addon.OnWhoListUpdate(iNS.addon, "WHO_LIST_UPDATE")
    iNS.Window.Render()
    assertTrue(iNS.SearchTab.CountdownTimer() ~= nil, "counting")
    iNS.StandDown()
    -- red under: a handle kept past the stand-down, which cancels every timer
    assertEqual(iNS.SearchTab.CountdownTimer(), nil)
    assertFalse(iNS.WhoRunner.State().running)
    assertFalse(iNS.WhoRunner.Continue())
end)

test("searchtab_standdown_missing: a search the addon's turning off cut short says what is missing", function()
    local iNS, m = T.enableAddon()
    m.C_FriendList = { SendWho = function() end, SetWhoToUi = function() end,
        GetNumWhoResults = function() return 0, 80 end, GetWhoInfo = function() end }
    assertTrue(iNS.WhoRunner.Start("1-60"))
    iNS.addon.OnWhoListUpdate(iNS.addon, "WHO_LIST_UPDATE")
    iNS.StandDown()
    -- red under: a stand-down that drops the parts still to send and names none, so what was found reads as all there is
    assertEqual(iNS.SearchTab.ProgressLine(iNS.WhoRunner.State()), "Not complete: 0 found · level 1 to 60 not finished")
end)

test("searchtab_line_room: the line takes the hidden buttons' room, and its tooltip has it whole", counting(function(pane)
    local function edge()
        for i = 1, pane.progress:GetNumPoints() do
            local point, to = pane.progress:GetPoint(i)
            if point == "RIGHT" then return to end
        end
    end
    assertEqual(edge(), pane.continueButton)
    Runner.Stop()
    -- red under: a line cut short of the room Continue and Stop no longer take
    assertEqual(edge(), pane.progressLine)
    -- red under: missing parts past the line's end that can be read nowhere
    assertEqual((NS.Tip.Read(pane.progressLine)), pane.progress:GetText() .. "\nDone: 33%")
end))

test("searchtab_try_again: an unanswered part says which, and the button says Try again", counting(function(pane, pass)
    pass(5)
    assertTrue(Runner.Continue())
    server.pending = nil
    M.__fireTimers()
    assertEqual(pane.progress:GetText(), "Not complete: 50 found · level 1 to 59 got no answer")
    assertEqual(pane.continueButton.text:GetText(), "Try again in 5 s")
    pass(5)
    M.__fireTimers()
    assertEqual(pane.continueButton.text:GetText(), "Try again")
    pane.stopButton:GetScript("OnClick")(pane.stopButton, "LeftButton")
    assertEqual(pane.progress:GetText(), "Not complete: 50 found · level 1 to 59 got no answer · level 60 not finished")
end))

test("searchtab_guild_list: the button offers /who when one's guild list did not come", function()
    assertEqual(ST.NextLabel({ ready = true, lost = true, wait = 0 }), "Use /who")
    assertEqual(ST.NextLabel({ ready = true, lost = true, wait = 1.2 }), "Use /who in 2 s")
end)

test("searchtab_progress_line: the line follows the runner, Continue comes with the reply, Stop ends it", fresh(function()
    -- the pure line, state by state
    assertEqual(ST.ProgressLine({ running = false }), nil, "no search, no line")
    assertEqual(ST.ProgressLine({ running = true, waiting = true, i = 4, n = 6, found = 143 }),
        "Searching 4 of 6 · 143 found")
    -- red under: a line that reads like a total while more is to come
    assertEqual(ST.ProgressLine({ running = true, ready = true, i = 3, n = 6, found = 143 }),
        "143 found so far · more to find")
    assertEqual(ST.ProgressLine({ running = true, ready = true, i = 0, n = 1, found = 0 }),
        "Ready to search · the game answers one /who every few seconds")
    assertEqual(ST.ProgressLine({ running = true, ready = true, timedOut = true, noAnswer = "level 54 to 60", i = 2, n = 6, found = 56 }),
        "Not complete: 56 found · level 54 to 60 got no answer")
    assertEqual(ST.ProgressLine({ running = true, ready = true, timedOut = true, noAnswer = "", i = 1, n = 1, found = 0 }),
        "Not complete: 0 found · no answer came")
    assertEqual(ST.ProgressLine({ running = false, stopped = true, i = 2, n = 6, found = 9 }),
        "Stopped after 2 of 6 · 9 found")
    assertEqual(ST.ProgressLine({ stopped = true, noAnswer = "level 54 to 59", notAsked = "level 60", i = 2, n = 3, found = 56 }),
        "Not complete: 56 found · level 54 to 59 got no answer · level 60 not finished")
    assertEqual(ST.ProgressLine({ stopped = true, notAsked = "", i = 0, n = 1, found = 0 }), "Stopped after 0 of 1 · 0 found")
    assertEqual(ST.ProgressLine({ running = true, asking = true, i = 0, n = 1, found = 0 }), "Reading your guild's list")
    assertEqual(ST.ProgressLine({ running = true, ready = true, lost = true, i = 0, n = 1, found = 0 }),
        "Your guild's list did not come · /who can look instead")
    assertEqual(ST.ProgressLine({ fromRoster = "all", i = 1, n = 1, found = 108 }), "108 found · everyone online in your guild")
    assertEqual(ST.ProgressLine({ fromRoster = "some", i = 1, n = 1, found = 12 }),
        "12 found · everyone online in your guild who matches")
    assertEqual(ST.ProgressLine({ running = false, floorHit = true, i = 30, n = 30, found = 450 }),
        "450 found · 50+ (could not split further)")
    assertEqual(ST.ProgressLine({ running = false, i = 1, n = 1, found = 5 }), nil, "a clean finish needs no line")

    -- live: a search at the cap plans two halves, each sent by a click
    install(function(text)
        local rows = {}
        local lv = text == "1-60" and 60 or tonumber(text:match("(%d+)$"))
        local stem = "P" .. text:gsub("%d", function(d) return string.char(97 + tonumber(d)) end):gsub("%W", "")
        for i = 1, (text == "1-60" and 50 or 3) do
            rows[i] = row(stem .. string.char(96 + (i - 1) % 26 + 1) .. string.char(97 + math.floor((i - 1) / 26)),
                { level = lv })
        end
        return rows, text == "1-60" and 120 or nil
    end)
    NS.MainWindow.Open("search")
    local pane = NS.Window.Frame().panes.search
    pane.box:SetText("1-60")
    pane.box:GetScript("OnEnterPressed")(pane.box)
    assertEqual(server.sent[1], "1-60", "Enter in the box searches")
    NS.Window.Render()
    assertEqual(pane.progress:GetText(), "Searching 1 of 1 · 0 found")
    assertFalse(pane.continueButton:IsShown(), "no Continue until the reply")
    assertTrue(pane.track ~= nil and pane.progressLine:IsShown(), "the line and its bar show")
    assertTrue(pane.stopButton:IsShown(), "Stop shows while a search runs")
    reply()
    assertEqual(pane.progress:GetText(), "50 found so far · more to find",
        "the reply repaints the line by itself")
    assertTrue(pane.continueButton:IsShown() and pane.continueButton:IsEnabled(), "Continue comes with the reply")
    assertEqual(("%.2f"):format(pane.track.share), "0.33", "the bar: 1 of 3")
    pane.continueButton:GetScript("OnClick")(pane.continueButton, "LeftButton")
    assertEqual(server.sent[2], "1-59", "Continue sends the next part")
    assertFalse(pane.continueButton:IsShown())
    reply()
    -- Enter in the box with the same text continues; the Search button does too
    pane.box:GetScript("OnEnterPressed")(pane.box)
    assertEqual(server.sent[3], "60", "Enter on the running search's text continues it")
    reply()
    assertFalse(Runner.State().running, "done")
    NS.Window.Render()
    assertFalse(pane.progress:IsShown(), "a clean finish hides the line")
    assertFalse(pane.stopButton:IsShown())
    assertFalse(pane.progressLine:IsShown(), "and gives its room to the list")
    assertEqual(NS.Window.Frame().foot.left:GetText(), "56 people found")

    -- Stop abandons the rest and says so
    pane.searchButton:GetScript("OnClick")(pane.searchButton, "LeftButton")
    assertEqual(server.sent[4], "1-60", "Search on a finished search runs it again")
    reply()
    pane.stopButton:GetScript("OnClick")(pane.stopButton, "LeftButton")
    assertFalse(Runner.State().running)
    assertEqual(pane.progress:GetText(), "Not complete: 50 found · level 1 to 60 not finished")

    -- a typed /who (another way in) shows its text in the box
    NS.WhoRunner.Start("n-Zul")
    NS.Window.Render()
    assertEqual(pane.box:GetText(), 'n-"Zul"', "the box shows the search the runner started")
end))

test("searchtab_press_while_waiting: Enter or Search on the running search's text does nothing until the reply", fresh(function()
    install(function(text)
        local rows = {}
        for i = 1, (text == "1-60" and 50 or 3) do rows[i] = row((text == "1-60" and "Pa" or "Qa") .. string.rep("x", i), { level = text == "1-60" and 60 or 20 }) end
        return rows, text == "1-60" and 120 or nil
    end)
    NS.MainWindow.Open("search")
    local pane = NS.Window.Frame().panes.search
    pane.box:SetText("1-60")
    pane.box:GetScript("OnEnterPressed")(pane.box)
    reply()
    pane.box:GetScript("OnEnterPressed")(pane.box)
    assertEqual(#server.sent, 2, "Enter after the reply continues")
    -- the reply to part 2 is not back yet
    pane.box:GetScript("OnEnterPressed")(pane.box)
    pane.searchButton:GetScript("OnClick")(pane.searchButton, "LeftButton")
    assertEqual(#server.sent, 2, "a press while waiting sends nothing")
    assertEqual(Runner.State().found, 50, "and keeps what was found")
    assertFalse(ST.Submit("1-60", pane), "Submit answers no query sent")
    reply()
    assertEqual(Runner.State().found, 53, "the outstanding reply still lands")
end))

-- The list's bound row for `name`.
local function rowOf(pane, name)
    pane.list.frame:__setGeom(400, 200)
    pane.list:Resize()
    for _, r in ipairs(pane.list.rows) do
        if r:IsShown() and r.item and r.item.kind == "row" and r.item.row.name == name then return r end
    end
end

test("searchtab_seen_info: Seen is the lifetime count or new, Info an eye, and both filter", fresh(function()
    local now = NS.Capture.now()
    Store.Record({ name = "Kim", level = 50, zone = "Mulgore", source = "nameplate", t = now - 10 * 86400 })
    Store.Record({ name = "Ann", level = 60, zone = "Orgrimmar", source = "nameplate", t = now - 60 })
    local pane = searchFive()
    local function good() return { NS.Skin.Color("sem.good") } end
    assertEqual(rowOf(pane, "Kim").cells.seen:GetText(), "2×")
    -- red under: a count of one read as new (this search's sighting fell inside the cooldown)
    assertEqual(rowOf(pane, "Ann").cells.seen:GetText(), "1×", "met a minute before the search")
    local zul = rowOf(pane, "Zul").cells.seen
    assertEqual(zul:GetText(), "new")
    assertEqual(select(2, zul:GetTextColor()), good()[2], "in the good color")
    assertEqual(NS.Window.Frame().foot.right:GetText(), "3 new to you")
    -- the store changes under the list
    Store.AddTag(Store.Key("Zul"), "healer", "good")
    Store.Person(Store.Key("Kim")).inspect = { t = now - 7200, items = {} }
    NS.Window.Render()
    assertEqual(rowOf(pane, "Zul").cells.seen:GetText(), "1×", "a tag: no longer new")
    assertTrue(rowOf(pane, "Kim").info:IsShown(), "the eye")
    assertFalse(rowOf(pane, "Zul").info:IsShown())
    assertTrue(NS.Tip.Read(rowOf(pane, "Kim")):find("\nInspected: 2 h ago\nClick to see their card.", 1, true) ~= nil)
    assertTrue(NS.Tip.Read(pane.box):find('\nZone: z-"..."\nLevel: 10-20', 1, true) ~= nil, "a line for each part of the syntax")
    -- red under: no title, so a name the column cuts is read nowhere
    local kim = rowOf(pane, "Kim").item.row
    assertEqual(select(2, NS.Tip.Read(rowOf(pane, "Kim"))), NS.Tip.Person("Kim", kim.classToken))
    Store.SetRating(Store.Key("Kim"), 4)
    assertTrue(NS.Tip.Read(rowOf(pane, "Kim")):find("\nInspected: 2 h ago\nYour rating: 4 stars\nClick to see their card.", 1, true) ~= nil)
    -- red under: the rating in words alone, or in the color of the rest
    local stars = tipLines.at(tipLines(M, rowOf(pane, "Kim")), "Your rating:")
    assertEqual(select(2, stars[1]:gsub("|T", "")), 5, stars[1])
    assertEqual(stars.token, "text.accent")
    -- red under: a rating not read as the player's own words, or a role tag read as them
    assertTrue(select(2, ST.Seen(Store.Key("Bob"))), "new")
    Store.AddRoleTag(Store.Key("Bob"), "TANK")
    assertTrue(select(2, ST.Seen(Store.Key("Bob"))), "still")
    Store.SetRating(Store.Key("Bob"), 1)
    assertFalse(select(2, ST.Seen(Store.Key("Bob"))))
    assertTrue(ST.Known(Store.Key("Bob")))
    assertTrue(NS.Tip.Read(rowOf(pane, "Bob")):find("\nYour rating: 1 star\nClick to see their card.", 1, true) ~= nil)
    Store.SetRating(Store.Key("Bob"), nil)
    ST.SetFilter("seen", 2)
    assertEqual(names(ST.View()), "Kim")
    ST.SetFilter("seen", "new")
    assertEqual(names(ST.View()), "Bob,Dae'gun")
    ST.ClearFilters()
    ST.SetFilter("info", "yes")
    assertEqual(names(ST.View()), "Kim")
    ST.SetFilter("info", "no")
    assertEqual(#ST.View(), 4)
    -- a saved search keeps them, in words
    local e = NS.Saved.Create("Regulars", "orc", { seen = 5, info = "yes" })
    assertEqual(NS.Saved.FiltersText(e.filters), "5 or more, Inspected")
    -- the menu offers both
    ST.ClearFilters()
    local menu = NS.ContextMenu
    local rows
    NS.ContextMenu = function(_, r) rows = r end
    pane.filterButton:__fire("OnClick", "LeftButton")
    NS.ContextMenu = menu
    local got = {}
    for _, r in ipairs(rows) do got[r.label or ""] = r.submenu end
    got["Times seen"][3].onClick()
    assertEqual(ST.Filters().seen, 2)
    got["Inspected"][3].onClick()
    assertEqual(ST.Filters().info, "no")
    -- the next search meets the same people again
    ST.ClearFilters()
    local realNow = NS.Capture.now
    NS.Capture.now = function() return now + 60 end
    local ok, err = pcall(function()
        ST.Submit("troll")
        reply()
        NS.Window.Render()
        assertEqual(rowOf(pane, "Bob").cells.seen:GetText(), "1×", "met by the search before")
        assertEqual(NS.Window.Frame().foot.right:GetText(), "")
    end)
    NS.Capture.now = realNow
    if not ok then error(err, 0) end
end))

test("searchtab_name_width: Name is as wide as its names and no wider, the rest to Guild and Zone", function()
    local at = ST.ColumnLayout(800, 90)
    assertEqual(at.name.w, 96)
    assertTrue(at.guild.w > 1.5 * at.name.w and at.guild.w == at.zone.w)
    assertEqual(ST.ColumnLayout(800, 400).name.w, ST.NAME_MAX, "never the whole row")
    assertEqual(ST.ColumnLayout(800, 0).name.w, ST.NAME_MIN)
    for _, w in ipairs({ 420, 800, 1400 }) do
        local l = ST.ColumnLayout(w, 150)
        assertTrue(l.info.x + l.info.w <= w, "the last column fits " .. w)
        assertTrue(l.guild.w > 0)
    end
end)

test("searchtab_picked: the picked row wears the black ground and outline", fresh(function()
    local pane = searchFive()
    local kim = rowOf(pane, "Kim")
    kim:__fire("OnClick", "LeftButton")
    kim = rowOf(pane, "Kim")
    assertTrue(kim.pickMark and kim.pickMark:IsShown(), "picked")
    local other = rowOf(pane, "Ann")
    assertFalse(other.pickMark ~= nil and other.pickMark:IsShown(), "no other")
    NS.MainWindow.ClearCard()
end))

test("searchtab: a row click shows that person's card", fresh(function()
    local pane = searchFive()
    pane.list.frame:__setGeom(400, 200)   -- the list measures its viewport for its pool of rows
    pane.list:Resize()
    local first
    for _, r in ipairs(pane.list.rows) do
        if r:IsShown() and r.item and r.item.kind == "row" then first = r break end
    end
    assertTrue(first ~= nil, "a bound row")
    first:GetScript("OnClick")(first, "LeftButton")
    assertEqual(NS.MainWindow.CardKey(), first.item.row.key)
    NS.MainWindow.ClearCard()
end))

test("searchtab_colors: a name wears its class's color, and every header says what its column is", fresh(function()
    local real = M.RAID_CLASS_COLORS
    M.RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.5, b = 0.75 } }
    local ok, err = pcall(function()
        local pane = searchFive()
        pane.list.frame:__setGeom(400, 200)
        pane.list:Resize()
        local seen
        for _, r in ipairs(pane.list.rows) do
            if r:IsShown() and r.item and r.item.kind == "row" and r.item.row.name == "Kim" then seen = r end
        end
        local _, g = seen.cells.name:GetTextColor()
        assertEqual(g, 0.5, "Kim, a mage")
        for key, b in pairs(pane.columns) do
            -- red under: a head that sorts and does not say so
            assertTrue(tostring(NS.Tip.Read(b)):find("\nClick to sort by it, and again to turn the order round.", 1, true) ~= nil, key)
        end
    end)
    M.RAID_CLASS_COLORS = real
    if not ok then error(err, 0) end
end))

test("searchtab_filter_menu: guilds and zones open by letter once long, and a class wears its color", fresh(function()
    local many = {}
    for i = 1, 26 do
        local letter = string.char(64 + i)
        many[i] = row(letter .. "aa", { fullGuildName = letter .. "guild", area = letter .. "zone" })
    end
    install(function() return many end)
    local realColors, realMenu, rows = M.RAID_CLASS_COLORS, NS.ContextMenu, nil
    M.RAID_CLASS_COLORS = { WARRIOR = { r = 0.25, g = 0.5, b = 0.75 } }
    NS.ContextMenu = function(_, r) rows = r end
    local ok, err = pcall(function()
        NS.MainWindow.Open("search")
        local pane = NS.Window.Frame().panes.search
        ST.Submit("orc")
        reply()
        local function menu(label)
            pane.filterButton:__fire("OnClick", "LeftButton")
            for _, r in ipairs(rows) do if r.label == label then return r.submenu end end
        end
        local function labels(list)
            local out = {}
            for i, r in ipairs(list) do out[i] = r.label .. (r.submenu and " >" or "") end
            return table.concat(out, ",")
        end
        assertEqual(labels(menu("Guild")), "Any,No guild,A–L >,M–X >,Y–Z >")
        assertEqual(labels(menu("Zone")), "Any,A–L >,M–X >,Y–Z >")
        menu("Guild")[4].submenu[2].onClick()
        assertEqual(ST.Filters().guild, "Nguild", "a name in a group sets the filter")
        assertTrue(menu("Guild")[4].selected, "its group is ticked")
        local class = menu("Class")
        assertEqual(class[1].color, nil, "Any has none")
        assertEqual(class[2].color[2], 0.5, "the warriors' color")
    end)
    M.RAID_CLASS_COLORS, NS.ContextMenu = realColors, realMenu
    if not ok then error(err, 0) end
end))

test("searchtab_bar_room: the search box keeps its room at every window size, the buttons on a second row when they must", fresh(function()
    local K = NS.Constants.WINDOW
    for width = K.MIN_W, K.WIDTH do
        local list = NS.SplitPane.Widths(width - 2 * K.INSET)
        local rows, box, second = ST.BarLayout(list)
        assertTrue(box >= ST.BOX_MIN, ("a box of %d in a window of %d"):format(box, width))
        assertTrue(second <= list, "the second row fits")
        if width == K.WIDTH then assertEqual(rows, 1) end
    end
    NS.MainWindow.Open("search")
    local pane = NS.Window.Frame().panes.search
    pane.bar:__setGeom(340, ST.BAR_H)
    pane.bar:__fire("OnSizeChanged", 340, ST.BAR_H)
    assertEqual(pane.bar.rows, 2)
    pane.bar:__setGeom(800, ST.BAR_H)
    pane.bar:__fire("OnSizeChanged", 800, ST.BAR_H)
    assertEqual(pane.bar.rows, 1, "and back")
end))

test("searchtab: an empty box searches nothing and shows the start page", fresh(function()
    install(function() return {} end)
    NS.MainWindow.Open("search")
    local pane = NS.Window.Frame().panes.search
    pane.box:SetText("")
    pane.searchButton:GetScript("OnClick")(pane.searchButton, "LeftButton")
    assertEqual(#server.sent, 0)
    NS.Window.Render()
    assertTrue(pane.start:IsShown() and not pane.results:IsShown(), "the start page")
    assertEqual(NS.Window.Frame().foot.left:GetText(), "", "no search, no count")
end))

test("searchtab_filters_test_mode: the real search's filters come back when test mode ends, never on another search", fresh(function()
    searchFive()
    ST.SetFilter("class", "MAGE")
    local function inTestMode(fn)
        NS.ToggleTestMode()
        local ok, err = pcall(fn)
        if NS.IsTestMode() then NS.ToggleTestMode() end
        if not ok then error(err, 0) end
    end
    inTestMode(function()
        assertEqual(next(ST.Filters()), nil, "the sample search starts with none")
        ST.SetFilter("class", "ROGUE")
    end)
    -- red under: every change of the search shown dropping the filters
    assertEqual(ST.Filters().class, "MAGE", "the real search's own again")
    assertEqual(names(ST.View()), "Bob,Kim")
    inTestMode(function() ST.ToStart() end)
    assertEqual(ST.Filters().class, "MAGE", "after the start page over the sample too")
    -- a search started in test mode is another search, with its own filters
    inTestMode(function()
        assertTrue(ST.Submit("elf"))
        assertEqual(next(ST.Filters()), nil)
        reply()
        ST.SetFilter("class", "WARRIOR")
    end)
    assertEqual(ST.Filters().class, "WARRIOR", "a real search's filters outlive the mode it was started in")
    assertTrue(ST.Submit("troll"))
    assertEqual(next(ST.Filters()), nil, "a new search has none")
    -- the stand-down ends the mode with no message sent: the next paint puts them back
    reply()
    ST.SetFilter("class", "MAGE")
    NS.ToggleTestMode()
    ST.SetFilter("class", "ROGUE")
    NS.SetByPath("enabled", false)
    NS.SetByPath("enabled", true)
    NS.MainWindow.Open("search")
    assertEqual(ST.Filters().class, "MAGE", "after a disable and an enable")
end))

test("searchtab_paint_state: one paint builds the runner's state once, on the start page and over results", fresh(function()
    local real, n = Runner.State, 0
    local function paint()
        n = 0
        Runner.State = function() n = n + 1; return real() end
        local ok, err = pcall(NS.Window.Render)
        Runner.State = real
        assertTrue(ok, err)
        return n
    end
    NS.MainWindow.Open("search")
    NS.Window.Render()
    assertEqual(paint(), 1, "the start page")
    searchFive()
    NS.Window.Render()
    assertEqual(paint(), 1, "the results")
end))
