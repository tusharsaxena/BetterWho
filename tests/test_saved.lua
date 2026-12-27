-- tests/test_saved.lua — modules/Saved.lua and modules/SavedDetail.lua (BW-SAVED, spec §4.3): saved searches made, edited, renamed and deleted; several /who terms
-- run in turn and merged; what changed since the last run (new, not online now, level-ups); the login
-- reminder, a chat line whose link runs the search on a click and never by itself; the pin to the Search
-- tab's Filter menu; one search's detail in the right pane.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, S, Runner, ST = NS.Store, NS.Saved, NS.WhoRunner, NS.SearchTab

-- ── a fake /who server (tests/test_who.lua's) ───────────────────────────────────────────────────

local server

local function row(name, over)
    local r = { fullName = name, fullGuildName = "RUNT", level = 60, raceStr = "Orc", classStr = "Warrior",
        filename = "WARRIOR", area = "Orgrimmar", gender = 0 }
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
    local p = server.pending or error(debug.traceback("a reply with no query in flight"), 2)
    server.pending = nil
    server.rows, server.total = p.rows, p.total or #p.rows
    NS.addon.OnWhoListUpdate(NS.addon, "WHO_LIST_UPDATE")
end

-- Each case: a fresh store, the runner stopped and cleared, the Search tab's filters dropped, the
-- module's session state reset, the real C_FriendList put back after, the window shut.
local function fresh(fn)
    return function()
        local before = Store.Attach({})
        Runner.Stop()
        Runner.Clear()
        S.ResetState()
        NS.SavedDetail.Clear()
        local realFL = M.C_FriendList
        local ok, err = pcall(fn)
        Runner.Stop()
        Runner.Clear()
        ST.ClearFilters()
        S.ResetState()
        NS.SavedDetail.Clear()
        NS.Window.Hide()
        M.C_FriendList = realFL
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function keys(list)
    local out = {}
    for _, k in ipairs(list or {}) do out[#out + 1] = type(k) == "table" and k.key or k end
    table.sort(out)
    return table.concat(out, ",")
end

local function key(name) return Store.Key(name) end

-- ── the cases ───────────────────────────────────────────────────────────────────────────────────

test("saved_crud: make, list, edit, rename, the options and delete; bad input refused", fresh(function()
    assertEqual(S.Count(), 0)
    local a = S.Create("RUNT online", 'g-"RUNT"')
    assertTrue(a ~= nil, "made")
    assertEqual(a.name, "RUNT online")
    assertEqual(#a.terms, 1)
    assertEqual(a.terms[1], 'g-"RUNT"')
    assertEqual(a.lastRun, nil, "never run")
    assertFalse(a.remind, "Remind me on login starts off")
    assertFalse(a.pin, "Pin starts off")

    -- several terms, from text joined by " + " or from a list; the name defaults to the search
    local b = S.Create(nil, '60 c-Priest z-Orgrimmar + 60 c-Druid z-Orgrimmar + 60 c-Shaman z-Orgrimmar')
    assertEqual(#b.terms, 3)
    assertEqual(b.terms[2], "60 c-Druid z-Orgrimmar")
    assertEqual(b.name, table.concat(b.terms, " + "), "no name: the search itself")
    local c = S.Create("Friends' alts", { 'n-"Stabbz"', '  n-"Pom"  ', "" })
    assertEqual(#c.terms, 2, "blank terms dropped, the rest trimmed")
    assertEqual(c.terms[2], 'n-"Pom"')
    assertEqual(NS.Tip.Plain(S.TipText(c)), 'Sends: n-"Stabbz" · n-"Pom"\nClick for what changed since its last run.')
    assertEqual(S.Count(), 3)
    assertEqual(S.List()[1].id, a.id, "in the order made")
    assertTrue(a.id ~= b.id and b.id ~= c.id, "each its own id")

    -- refused: no terms, only blanks, a secret
    assertEqual(S.Create("Empty", ""), nil)
    assertEqual(S.Create("Blanks", { " ", "" }), nil)
    assertEqual(S.Create("Secret", T.secret('g-"RUNT"')), nil)
    assertEqual(S.Count(), 3)

    -- Rename; a blank name keeps the old one
    assertTrue(S.Rename(a.id, "  RUNT, all of it "))
    assertEqual(S.Get(a.id).name, "RUNT, all of it")
    assertFalse(S.Rename(a.id, "   "))
    assertEqual(S.Get(a.id).name, "RUNT, all of it")
    assertFalse(S.Rename(999, "x"), "no such search")

    -- Edit: a new search forgets the last run (its delta belongs to the old one); the same keeps it
    S.Get(a.id).lastRun, S.Get(a.id).found, S.Get(a.id).last = 100, 3, { [key("Pom")] = 60 }
    assertTrue(S.Edit(a.id, ' g-"RUNT" '))
    assertEqual(S.Get(a.id).lastRun, 100, "the same terms and filters keep the last run")
    assertTrue(S.Edit(a.id, 'g-"RUNT"', { level = { 60, 60 } }))
    assertEqual(S.Get(a.id).lastRun, nil, "new filters: never run")
    assertEqual(S.Get(a.id).filters.level[1], 60, "the filters kept")
    S.Get(a.id).lastRun = 100
    assertTrue(S.Edit(a.id, 'g-"RUNT"', { level = { 60, 60 } }))
    assertEqual(S.Get(a.id).lastRun, 100, "the same filters again keep it")
    assertTrue(S.Edit(a.id, 'g-"RUNT" 60 + g-"RUNT" 1-59'))
    assertEqual(#S.Get(a.id).terms, 2)
    assertEqual(S.Get(a.id).lastRun, nil, "new terms: never run")
    assertEqual(S.Get(a.id).last, nil)
    assertFalse(S.Edit(a.id, ""), "an edit to nothing is refused")
    assertEqual(#S.Get(a.id).terms, 2)

    -- the options
    assertTrue(S.SetOption(a.id, "remind", true))
    assertTrue(S.SetOption(a.id, "pin", true))
    assertTrue(S.Get(a.id).remind and S.Get(a.id).pin)
    assertFalse(S.SetOption(a.id, "sound", true), "an unknown option")

    -- Delete
    assertTrue(S.Delete(b.id))
    assertEqual(S.Get(b.id), nil)
    assertEqual(S.Count(), 2)
    assertFalse(S.Delete(b.id), "gone already")

    -- account-wide: they live in the store's root (BetterWhoDB.global), so a scratch root has none
    local mine = Store.Attach({})
    assertEqual(S.Count(), 0, "a fresh root has no saved searches")
    Store.Attach(mine)
    assertEqual(S.Count(), 2)

    -- the Search tab's Save: the search in hand and the filters in force, through the builder
    NS.MainWindow.Open("search")
    NS.Window.Frame().panes.search.box:SetText("")
    assertFalse(ST.CanSave(), "no search in hand")
    ST.SaveSearch()
    assertFalse(NS.SearchBuilder.IsShown(), "nothing to save, nothing opens")
    install(function() return { row("Pom") } end)
    assertTrue(Runner.Start({ 'g-"RUNT"', 'g-"Stormchasers"' }), "a search of two terms")
    ST.SetFilter("class", "WARRIOR")
    ST.SaveSearch()
    assertTrue(NS.SearchBuilder.IsShown() and NS.SearchBuilder.Frame().rows.saveAs:IsShown(), "asks for the name")
    assertEqual(NS.SearchBuilder.Frame().boxes.saveAs:GetText(), "Guild: RUNT, Stormchasers", "the search in words")
    local cur = S.Get(NS.SearchBuilder.Save())
    assertEqual(NS.SavedDetail.Selected(), cur.id, "its detail shows")
    assertEqual(#cur.terms, 2)
    assertEqual(cur.terms[2], 'g-"Stormchasers"')
    assertEqual(cur.filters.class, "WARRIOR", "the filters in force")
    assertEqual(cur.name, "Guild: RUNT, Stormchasers", "named after the search")
    assertEqual(S.WhatText(cur), "Guild: RUNT, Stormchasers · filtered: " .. NS.Compat.ClassName("WARRIOR"))
    assertEqual(S.Create("", { 'g-"RUNT"', "Bob" }).name, 'g-"RUNT" + Bob', "a blank name is the search's text")
    -- a box holding another search is saved without the filters of the one in hand
    NS.Window.Frame().panes.search.box:SetText("n-Pom")
    ST.SaveSearch()
    cur = S.Get(NS.SearchBuilder.Save())
    assertEqual(cur.terms[1], "n-Pom")
    assertEqual(cur.filters, nil)
end))

test("saved_delta: new names, names not online now and level-ups since the last run", fresh(function()
    local s = S.Create("RUNT online", 'g-"RUNT"')
    local function r(name, level, over)
        local o = { key = key(name), name = name, level = level, guild = "RUNT", classToken = "ROGUE" }
        for k, v in pairs(over or {}) do o[k] = v end
        return o
    end

    -- the pure delta
    local d, last, found = S.Delta(nil, { r("Pom", 48), r("Selwyn", 33) })
    assertEqual(d, nil, "a first run has nothing to compare with")
    assertEqual(found, 2)
    assertEqual(last[key("Pom")], 48)
    d, last, found = S.Delta(last, { r("Selwyn", 35), r("Grimtusk", 60), r("Grimtusk", 60) })
    assertEqual(found, 2, "one person in two replies counts once")
    assertEqual(keys(d.new), key("Grimtusk"))
    assertEqual(keys(d.gone), key("Pom"), "not online now")
    assertEqual(#d.ups, 1)
    assertEqual(d.ups[1].key, key("Selwyn"))
    assertEqual(d.ups[1].from, 33)
    assertEqual(d.ups[1].to, 35)
    assertEqual(last[key("Pom")], nil)
    -- an unread level is never a level-up, and never forgets the known one
    d, last = S.Delta(last, { r("Selwyn"), r("Grimtusk", 60) })
    assertEqual(#d.ups, 0)
    assertEqual(last[key("Selwyn")], 35, "the known level kept")
    assertEqual(#d.new + #d.gone, 0)

    -- the filters narrow what is compared
    d, last, found = S.Delta(nil, { r("Pom", 48, { classToken = "MAGE" }), r("Selwyn", 33) }, { class = "ROGUE" })
    assertEqual(d, nil, "a first run")
    assertEqual(found, 1, "the mage is filtered out")
    assertEqual(last[key("Pom")], nil)

    -- Commit stamps the search: last run, found, the delta's count
    S.Commit(s.id, { r("Pom", 48), r("Selwyn", 33) }, 1000, 1)
    local e = S.Get(s.id)
    assertEqual(e.lastRun, 1000)
    assertEqual(e.found, 2)
    assertEqual(e.delta, nil)
    assertEqual(S.FoundText(e), "2")
    S.Commit(s.id, { r("Pom", 49), r("Selwyn", 33), r("Grimtusk", 60), r("Alistair", 52) }, 2000, 3)
    e = S.Get(s.id)
    assertEqual(e.found, 4)
    assertEqual(e.queries, 3, "the run took three queries")
    assertEqual(keys(e.delta.new), key("Alistair") .. "," .. key("Grimtusk"))
    assertEqual(S.FoundText(e), "4")
    assertEqual(S.NewText(e), "+2 new")
    local lines = S.DeltaLines(e)
    assertTrue(lines.new:find("Grimtusk", 1, true) ~= nil, lines.new)
    assertTrue(lines.new:find("2 new", 1, true) ~= nil, lines.new)
    assertTrue(lines.ups:find("Pom 48 to 49", 1, true) ~= nil, lines.ups)
    assertEqual(lines.gone, nil, "no one dropped off")
    assertEqual(S.LastRunText(e, 2000 + 600), "10 min")
    assertEqual(S.LastRunText(S.Create("x", "Bob"), 2000), "never")

    -- through the runner: a run's results land when the run finishes, never on Stop
    install(function() return { row("Pom", { level = 50 }), row("Selwyn", { level = 33 }) } end)
    assertTrue(S.Run(s.id))
    assertEqual(S.Pending(), s.id)
    reply()
    e = S.Get(s.id)
    assertTrue(e.lastRun ~= nil and e.lastRun > 2000, "stamped when the run finished")
    assertEqual(e.found, 2)
    assertEqual(keys(e.delta.gone), key("Alistair") .. "," .. key("Grimtusk"))
    assertEqual(e.delta.ups[1].to, 50)
    assertEqual(S.Pending(), nil)

    local stamp = e.lastRun
    S.Edit(s.id, 'g-"RUNT" + g-"Other"')
    S.Commit(s.id, { r("Pom", 50) }, stamp, 1)
    assertTrue(S.Run(s.id))
    reply()
    assertTrue(Runner.Stop(), "stopped before the second term")
    assertEqual(S.Get(s.id).lastRun, stamp, "a stopped run changes nothing")
    assertEqual(S.Pending(), nil)

    -- another search started meanwhile is never taken for the saved one
    assertTrue(S.Run(s.id))
    assertTrue(Runner.Start("Bob"))
    reply()
    assertEqual(S.Get(s.id).lastRun, stamp, "Bob's search is not the saved search's run")
end))

test("saved_login_reminder_never_runs: the login line's link runs it on a click, never by itself", fresh(function()
    local a = S.Create("RUNT online", 'g-"RUNT"')
    S.Create("Rivals", 'g-"Stormchasers" 60')
    S.SetOption(a.id, "remind", true)
    install(function() return { row("Pom") } end)
    M.__resetPrinted()
    assertEqual(S.Remind(), 1, "one line for the one search with the option on")
    local out = M.__printed()
    assertEqual(#out, 1)
    assertTrue(out[1]:find("RUNT online", 1, true) ~= nil, out[1])
    local link = out[1]:match("|H(addon:BetterWho:saved:%d+)|h")
    assertTrue(link ~= nil, "a clickable link: " .. out[1])
    assertEqual(#server.sent, 0, "the reminder never runs the search")
    assertEqual(S.Remind(), 0, "once a session")
    assertEqual(#server.sent, 0)

    -- the stand-up step reminds once too, and never sends
    S.ResetState()
    M.__resetPrinted()
    for _, step in ipairs(NS.STAND_UP) do pcall(step) end
    assertEqual(#M.__printed(), 1, "the stand-up's reminder")
    for _, step in ipairs(NS.STAND_UP) do pcall(step) end
    assertEqual(#M.__printed(), 1, "a second stand-up in the session says nothing")
    assertEqual(#server.sent, 0, "still nothing sent")

    -- a click on the link (SetItemRef's post-hook) runs it
    S.OnItemRef(link)
    assertEqual(#server.sent, 1, "the click sent the search")
    assertEqual(server.sent[1], 'g-"RUNT"')
    assertEqual(S.Pending(), a.id)
    assertEqual(NS.MainWindow.ActiveTab(), "search", "the Search tab, where Continue is")
    -- other links and a deleted search do nothing
    reply()
    S.OnItemRef("player:Pom")
    S.OnItemRef("addon:OtherAddon:saved:1")
    S.Delete(a.id)
    S.OnItemRef(link)
    assertEqual(#server.sent, 1, "nothing more sent")
    assertEqual(S.Remind(), 0)
end))

test("saved_multiterm_merge: each term run in turn, one click each, merged by person", fresh(function()
    local s = S.Create("60 healers in Org", { "60 c-Priest z-Orgrimmar", "60 c-Druid z-Orgrimmar",
        "60 c-Shaman z-Orgrimmar" }, { zone = "Orgrimmar" })
    local answers = {
        Priest = { row("Mendsalot", { classStr = "Priest", filename = "PRIEST" }),
            row("Holypally", { classStr = "Priest", filename = "PRIEST" }) },
        Druid = { row("Barkbark", { classStr = "Druid", filename = "DRUID" }) },
        Shaman = { row("Totems", { classStr = "Shaman", filename = "SHAMAN" }),
            row("Elsewhere", { classStr = "Shaman", filename = "SHAMAN", area = "Durotar" }) },
    }
    -- the runner writes each term out again (NS.WhoQuery.Format): answer by the class it names
    install(function(text) return answers[text:match('c%-"?(%a+)')] or {} end)
    ST.SetFilter("class", "MAGE")
    assertTrue(S.Run(s.id))
    assertEqual(#server.sent, 1, "one query per click")
    assertEqual(ST.Filters().zone, "Orgrimmar", "the saved filters replace the tab's")
    assertEqual(ST.Filters().class, nil)
    reply()
    assertEqual(Runner.State().canContinue, true, "the next term waits for a click")
    assertTrue(Runner.Continue())
    reply()
    assertTrue(Runner.Continue())
    assertEqual(server.sent[3], NS.WhoQuery.Format(NS.WhoQuery.Parse("60 c-Shaman z-Orgrimmar")),
        "the terms in turn")
    reply()
    assertFalse(Runner.State().running, "done")
    local e = S.Get(s.id)
    assertEqual(e.found, 4, "five people merged; the shaman in Durotar is outside the saved zone filter")
    assertEqual(e.queries, 3)
    assertEqual(#Runner.Results(), 5, "the runner merged all five")

    -- the same again: nothing changed
    assertTrue(S.Run(s.id))
    reply()
    Runner.Continue()
    reply()
    Runner.Continue()
    reply()
    e = S.Get(s.id)
    assertEqual(e.found, 4)
    assertEqual(#e.delta.new + #e.delta.gone + #e.delta.ups, 0, "nothing changed")

    -- a person in two terms' replies is one person
    local g = S.Create("RUNT and Org", { 'g-"RUNT"', 'z-"Orgrimmar"' })
    install(function(text)
        if text:find("RUNT", 1, true) then return { row("Pom"), row("Selwyn") } end
        return { row("Selwyn"), row("Grimtusk") }
    end)
    assertTrue(S.Run(g.id))
    reply()
    assertTrue(Runner.Continue())
    reply()
    assertEqual(S.Get(g.id).found, 3, "Selwyn in both replies counts once")

    -- the pin: the Search tab's Filter menu runs it from the click
    S.SetOption(s.id, "pin", true)
    local rows = S.MenuRows()
    assertEqual(rows[1].label, "60 healers in Org")
    local before = #server.sent
    rows[1].onClick()
    assertEqual(#server.sent, before + 1, "the pinned row ran the search")
    assertTrue(rows[#rows].label ~= nil and rows[#rows].onClick ~= nil, "Save this search")
end))

test("saved_delta_cap: a delta keeps its first 50 people per list and says how many there were", fresh(function()
    local e = S.Create("Everyone", "10-60")
    local function crowd(n)
        local out = {}
        for i = 1, n do out[i] = { key = ("p%03d-r"):format(i), name = "P", level = 20 } end
        return out
    end
    S.Commit(e.id, crowd(1), 1000, 1)
    S.Commit(e.id, crowd(1 + S.DELTA_CAP + 12), 2000, 1)
    assertEqual(#e.delta.new, S.DELTA_CAP, "stored names capped")
    assertEqual(S.DeltaCount(e, "new"), S.DELTA_CAP + 12)
    assertEqual(S.NewText(e), "+62 new")
    assertTrue(S.DeltaLines(e).new:find("+62 new", 1, true) ~= nil, "the line has the whole number")
    assertEqual(S.DeltaCount(e, "gone"), 0)
    S.Commit(e.id, crowd(63), 3000, 1)
    assertEqual(e.delta.counts, nil, "no count kept for a list that fits")
end))

test("saved_detail: a saved search in the right pane says what changed, and its buttons act", fresh(function()
    local a = S.Create("RUNT online", 'g-"RUNT"', { class = "ROGUE" })
    Store.Record({ name = "Selwyn", level = 33, zone = "Westfall", classToken = "ROGUE", source = "who", t = 1000 })
    install(function() return { row("Pom") } end)
    NS.MainWindow.Open("search")
    local f = NS.Window.Frame()
    assertEqual(f.cardHost.placeholder:GetText(), "Pick a saved search to see what changed since its last run.",
        "nothing selected: only the pick text")
    assertTrue(f.cardHost:IsShown())
    NS.SavedDetail.Select(a.id)
    local d = f.details.search
    assertTrue(d:IsShown() and not f.cardHost:IsShown())
    assertEqual(d.title:GetText(), "RUNT online")
    assertEqual(d.sub:GetText(), "Guild: RUNT · filtered: " .. NS.Compat.ClassName("ROGUE"))
    assertTrue(d.note:IsShown() and not d.stats[1]:IsShown(), "never run: no figures, the reason")

    S.Commit(a.id, { { key = key("Pom"), level = 48, classToken = "ROGUE" }, { key = key("Zul"), level = 60,
        classToken = "ROGUE" } }, os.time() - 600, 1)
    S.Commit(a.id, { { key = key("Pom"), level = 49, classToken = "ROGUE" }, { key = key("Selwyn"), level = 33,
        classToken = "ROGUE" } }, os.time() - 600, 3)
    NS.Window.Render()
    assertEqual(d.stats[1].value:GetText(), "+1", "new")
    assertEqual(d.stats[2].value:GetText(), "1", "not online")
    assertEqual(d.stats[3].value:GetText(), "1", "leveled up")
    assertFalse(d.note:IsShown())
    local tip = NS.Tip.Read(d.stats[3])
    assertTrue(tostring(tip):find("Pom 48 to 49", 1, true) ~= nil, "a figure's tooltip names them: " .. tostring(tip))
    assertTrue(d.sub:GetText():find("3 searches", 1, true) ~= nil, d.sub:GetText())

    -- the new names, each opening its card
    d.list.frame:__setGeom(300, 60)
    d.list:Resize()
    local first = d.list.rows[1]
    assertEqual(first.name:GetText(), "Selwyn")
    assertEqual(first.more:GetText(), "33 · Westfall")
    first:__fire("OnClick", "LeftButton")
    assertEqual(NS.MainWindow.CardKey(), key("Selwyn"))
    NS.SavedDetail.Select(a.id)
    assertEqual(NS.MainWindow.CardKey(), nil, "a selection takes the card's place")

    -- the options write through
    d.remind:__fire("OnClick")
    assertTrue(S.Get(a.id).remind)
    d.pin:__fire("OnClick")
    assertTrue(S.Get(a.id).pin)

    -- Edit opens the builder on it
    d.edit:__fire("OnClick")
    assertEqual(NS.SearchBuilder.Frame().boxes.saveAs:GetText(), "RUNT online")
    NS.SearchBuilder.Close()

    -- Delete asks first
    local asked
    local realShow = M.StaticPopup_Show
    M.StaticPopup_Show = function(which, _, _, data) asked = { which, data } end
    local ok, err = pcall(function()
        d.delete:__fire("OnClick")
        assertEqual(asked[1], "BETTERWHO_SAVED_DELETE")
        assertEqual(asked[2], a.id)
        assertTrue(S.Get(a.id) ~= nil, "not deleted until confirmed")
        local b = S.Create("Second", "n-Pom")
        M.StaticPopupDialogs.BETTERWHO_SAVED_DELETE.OnAccept(nil, a.id)
        assertEqual(S.Get(a.id), nil)
        assertTrue(f.cardHost:IsShown() and not d:IsShown(), "the pick text again")
        -- Run now sends inside the click, and the search clears the right pane
        NS.SavedDetail.Select(b.id)
        d.run:__fire("OnClick")
        assertEqual(server.sent[1], 'n-"Pom"')
        assertEqual(NS.SavedDetail.Selected(), nil)
        assertEqual(f.cardHost.placeholder:GetText(), "Pick a player to see their card.")
    end)
    M.StaticPopup_Show = realShow
    if not ok then error(err, 0) end
end))

test("saved_delete_test_mode: the delete question goes when test mode comes or goes, and its Yes never reaches the other world", fresh(function()
    local e = S.Create("REAL ONE", 'g-"RealGuild"')
    NS.MainWindow.Open("search")
    NS.ToggleTestMode()
    NS.SavedDetail.Select(e.id)
    NS.SavedDetail.AskDelete()
    M.__popupsHidden = {}
    NS.ToggleTestMode()
    assertEqual(M.__popupsHidden[1], "BETTERWHO_SAVED_DELETE", "taken down with the sample world")
    M.StaticPopupDialogs.BETTERWHO_SAVED_DELETE.OnAccept(nil, e.id)
    assertTrue(S.Get(e.id) ~= nil, "a Yes asked over the sample world")
    NS.SavedDetail.Select(e.id)
    NS.SavedDetail.AskDelete()
    M.StaticPopupDialogs.BETTERWHO_SAVED_DELETE.OnAccept(nil, e.id)
    assertEqual(S.Get(e.id), nil, "asked and answered in the same world")
end))

test("saved_detail_room: the new names take what the pane leaves them, the options always inside it", fresh(function()
    local D = NS.SavedDetail
    local H, TEXTS = D.ROW_H, 60
    local fixed = D.FIXED_H + TEXTS
    assertEqual(D.NamesHeight(1000, 500, TEXTS), D.ROWS * H, "a tall pane: the most it shows")
    assertEqual(D.NamesHeight(1000, 3, TEXTS), 3 * H, "few names: their own rows")
    local h = D.NamesHeight(fixed + 4 * H + 5, 50, TEXTS)
    assertEqual(h, 4 * H, "a short pane: the whole rows that fit")
    assertEqual(D.NamesHeight(fixed + 4 * H, 50, TEXTS + 1), 3 * H, "a longer line above takes a row")
    assertEqual(D.NamesHeight(100, 50, TEXTS), D.MIN_ROWS * H, "never fewer than the least")
    assertEqual(D.NamesHeight(nil, 50, TEXTS), D.ROWS * H, "a pane not measured yet")

    -- a new height alone lays the list again
    local e = S.Create("Crowd", "1-60")
    local rows = {}
    S.Commit(e.id, rows, 1000, 1)
    for i = 1, 20 do rows[i] = { key = key("P" .. string.rep("x", i)), level = 10 } end
    S.Commit(e.id, rows, 2000, 1)
    NS.MainWindow.Open("search")
    D.Select(e.id)
    local d = NS.Window.Frame().details.search
    local asked
    local real = d.names.SetHeight
    d.names.SetHeight = function(self, v) asked = v return real(self, v) end
    d:__setGeom(300, 310)
    d:__fire("OnSizeChanged", 300, 310)
    local short = asked
    d:__setGeom(300, 700)
    d:__fire("OnSizeChanged", 300, 700)
    assertTrue(short >= D.MIN_ROWS * H and short < D.ROWS * H, "at the least window height: " .. tostring(short))
    assertEqual(asked, D.ROWS * H, "and grown with the pane")
end))

test("saved_delta_filtered_out: a person still in the reply but outside the saved filters is not 'not online now'; a level-up out of the band is a level-up", fresh(function()
    local function r(name, level, over)
        local o = { key = key(name), name = name, level = level, guild = "RUNT", classToken = "PRIEST",
            zone = "Orgrimmar" }
        for k, v in pairs(over or {}) do o[k] = v end
        return o
    end
    -- red under: the saved filters dropping a person before the compare, so moving zone reads as gone
    local zone = { zone = "Orgrimmar" }
    local _, last = S.Delta(nil, { r("Mendsalot", 60), r("Holypally", 60) }, zone)
    local d, now, found = S.Delta(last, { r("Mendsalot", 60, { zone = "Durotar" }), r("Holypally", 60) }, zone)
    assertEqual(found, 1, "only the person inside the filters is found")
    assertEqual(#d.gone, 0, "Mendsalot is online, in Durotar: not 'not online now'")
    assertEqual(now[key("Mendsalot")], nil, "and no longer one of the search's people")
    -- red under: a ding out of the saved level band reported as gone, never as a level-up
    local band = { level = { 50, 59 } }
    _, last = S.Delta(nil, { r("Stabbz", 59), r("Pom", 55) }, band)
    d = S.Delta(last, { r("Stabbz", 60), r("Pom", 55) }, band)
    assertEqual(#d.gone, 0, "Stabbz dinged 60: not 'not online now'")
    assertEqual(#d.ups, 1, "the ding is a level-up")
    assertEqual(d.ups[1].key, key("Stabbz"))
    assertEqual(d.ups[1].from, 59)
    assertEqual(d.ups[1].to, 60)
    -- someone truly gone is still gone
    d = S.Delta(last, { r("Pom", 55) }, band)
    assertEqual(keys(d.gone), key("Stabbz"))
end))

test("saved_floor_hit_partial: a run that hit the planner's floor is stamped partial and never compared", fresh(function()
    local s = S.Create("Orc warriors", "60 c-Warrior r-Orc")
    local function many(prefix, n)
        local out = {}
        for i = 1, n do out[i] = row(prefix .. string.char(96 + (i - 1) % 26 + 1) .. string.char(97 + math.floor((i - 1) / 26))) end
        return out
    end
    -- a full first run
    install(function() return { row("Grimtusk"), row("Selwyn") } end)
    assertTrue(S.Run(s.id))
    reply()
    local e = S.Get(s.id)
    assertEqual(e.found, 2)
    local fullLast = e.last
    -- red under: WHO_DONE(floorHit) committed as a full run, its 50 of 120 compared with the last run
    install(function() return many("Orc", 50), 120 end)
    assertTrue(S.Run(s.id))
    reply()
    assertTrue(Runner.State().floorHit, "the runner hit its floor")
    e = S.Get(s.id)
    assertTrue(e.partial == true, "stamped partial")
    assertEqual(e.delta, nil, "nothing compared")
    assertEqual(e.found, 50)
    assertTrue(e.last == fullLast, "the last full run's people kept for the next compare")
    local lines = S.DeltaLines(e)
    assertTrue(lines.first ~= nil and lines.first:find("50", 1, true) ~= nil, tostring(lines.first))
    assertEqual(S.FoundText(e), "50+")
    -- the next full run compares with the last full one
    install(function() return { row("Grimtusk"), row("Barkbark") } end)
    assertTrue(S.Run(s.id))
    reply()
    e = S.Get(s.id)
    assertEqual(e.partial, nil, "a full run clears the mark")
    assertEqual(keys(e.delta.new), key("Barkbark"))
    assertEqual(keys(e.delta.gone), key("Selwyn"))
end))

-- BW-RVW-02 (review F-002): a run started on one store root (test mode's sample one) finished after
-- that root was taken away, and its delta landed on whichever search had the same id in the other.
-- red under: S.OnDone committing without checking the run's root is still the one shown.
test("saved_run_root_crossing: a run started over test mode's sample root never stamps a real search", fresh(function()
    local real = S.Create("Real one", "Bob")
    local ok, err = pcall(function()
        Store.Overlay({})
        local sample = S.Create("Sample one", "Bob")
        assertEqual(sample.id, real.id, "the two roots number their searches alike")
        install(function() return { row("Bob", { level = 30 }) } end)
        assertTrue(S.Run(sample.id))
        Store.Overlay(nil)
        reply()
        assertEqual(S.Get(real.id).lastRun, nil, "the real search was not run")
        assertEqual(S.Get(real.id).last, nil, "and keeps no people")
        assertEqual(S.Pending(), nil, "the run is over")
    end)
    Store.Overlay(nil)
    if not ok then error(err, 0) end
end))

-- F-002 (review of 2026-12-27): a player looked at test mode while a saved search waited for its reply.
-- red under: S.OnDone matching the runner's `serial`, which test mode's sample moves, not its `run`
test("saved_run_spans_test_mode: a run that ends after test mode came and went is stamped", fresh(function()
    local e = S.Create("Bob", "Bob")
    local ok, err = pcall(function()
        install(function() return { row("Bob", { level = 30 }) } end)
        assertTrue(S.Run(e.id))
        Store.Overlay({})
        Runner.Preview({ { key = "Sample-Realm", name = "Sample" } }, "sample")
        Runner.Preview(nil)
        Store.Overlay(nil)
        reply()
        assertTrue(S.Get(e.id).lastRun ~= nil, "the run is stamped")
        assertEqual(S.Get(e.id).found, 1, "with what it found")
        assertEqual(S.Pending(), nil, "and is over")
    end)
    Runner.Preview(nil)
    Store.Overlay(nil)
    if not ok then error(err, 0) end
end))

-- red under: S.OnDone without its check of the runner's run (another search's end stamped on the saved one)
test("saved_run_replaced: a search started over a saved one's run never stamps it", fresh(function()
    install(function() return { row("Bob", { level = 30 }) } end)
    local e = S.Create("Bob", "Bob")
    assertTrue(S.Run(e.id))
    assertTrue(Runner.Start("Zul"))
    reply()
    assertEqual(S.Get(e.id).lastRun, nil, "the saved search did not run to its end")
end))

-- red under: a row the menu hides before its onClick (WoW Forever blocks a /who sent from a hidden button)
test("saved_pin_menu_open: a pinned row's /who goes out with the menu still open, and the menu closes after", fresh(function()
    install(function() return {} end)
    local e = S.Create("RUNT online", 'g-"RUNT"')
    S.SetOption(e.id, "pin", true)
    NS.MainWindow.Open("search")
    local pane = NS.Window.Frame().panes.search
    local menu = NS.ContextMenu(pane.filterButton, S.MenuRows())
    local real, open = M.C_FriendList.SendWho, nil
    M.C_FriendList.SendWho = function(...) open = menu:IsShown() return real(...) end
    menu.buttons[1]:GetScript("OnClick")(menu.buttons[1], "LeftButton")
    assertEqual(open, true, "open while the /who is sent")
    assertFalse(menu:IsShown(), "and closed after")
    menu:__fire("OnHide")   -- the client's, which lets go of the outside-press event
    NS.Window.Hide()
end))
