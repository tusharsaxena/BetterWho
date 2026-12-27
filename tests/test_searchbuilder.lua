-- tests/test_searchbuilder.lua — modules/SearchBuilder.lua (the UX redesign, screen *Build a search*): the
-- form's text, its pickers and suggestions, My level, the keys, Search sent straight from the press, Save
-- and its name, editing a saved search with one term or several, and every way it closes.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local B, S, Runner, Store = NS.SearchBuilder, NS.Saved, NS.WhoRunner, NS.Store

local sent   -- the /who texts sent

-- Each case: a store of its own, the runner cleared, a recording SendWho, everything shut after.
local function fresh(fn)
    return function()
        local before, realFL = Store.Attach({}), M.C_FriendList
        Runner.Stop()
        Runner.Clear()
        sent = {}
        M.C_FriendList = { SendWho = function(text) sent[#sent + 1] = text end, SetWhoToUi = function() end,
            GetNumWhoResults = function() return 0, 0 end, GetWhoInfo = function() end }
        local ok, err = pcall(fn)
        B.Close()
        Runner.Stop()
        Runner.Clear()
        NS.MainWindow.Open("search")
        NS.Window.Hide()
        M.C_FriendList = realFL
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

-- Type `text` into the window's box `key` as the player would.
local function type_(key, text)
    local box = B.Frame().boxes[key]
    box:SetText(text)
    box:__fire("OnTextChanged", true)
end
local function press(b) b:__fire("OnClick", "LeftButton") end
local function rowOf(rows, label)
    for _, r in ipairs(rows) do if r.label == label then return r end end
end

test("whoquery_words: a query reads in words, and terms that differ in one field read as one", function()
    local function words(...)
        local specs = {}
        for i, t in ipairs({ ... }) do specs[i] = NS.WhoQuery.Parse(t) end
        return NS.WhoQuery.Words(specs)
    end
    assertEqual(words('g-"Copper Lanterns"'), "Guild: Copper Lanterns")
    assertEqual(words("c-Priest 55-60", "c-Druid 55-60"), "Priest, Druid · 55-60")
    assertEqual(words('n-Pom r-Orc z-"Redridge Mountains" 60 pvp'),
        "Name: Pom · Orc · Zone: Redridge Mountains · Level 60 · Words: pvp")
    assertEqual(words("45-"), "Level 45 and up")
    assertEqual(words("-20"), "Up to level 20")
    assertEqual(words("c-Priest 60", "g-RUNT"), "Priest · Level 60 + Guild: RUNT", "nothing in common")
    assertEqual(words("c-Priest 60", "60"), "Priest · Level 60 + Level 60", "a wider term is never folded away")
    assertEqual(NS.WhoQuery.Words({}), "")
end)

test("builder_fields: every field writes its part of the live line, and the levels go in order", fresh(function()
    assertTrue(B.Open({ spec = "" }))
    local f = B.Frame()
    assertTrue(B.IsShown())
    assertFalse(f.searchButton:IsEnabled(), "nothing to search for yet")
    assertFalse(f.saveButton:IsEnabled())
    type_("name", "Pom")
    type_("guild", "Copper Lanterns")
    type_("zone", "Westfall")
    type_("minLevel", "60")
    type_("maxLevel", "55")
    type_("free", "pvp")
    rowOf(B.ClassRows(), NS.Compat.ClassName("PRIEST")).onClick()
    local race = NS.Compat.Races()[1]
    rowOf(B.RaceRows(), race).onClick()
    local want = ('n-"Pom" g-"Copper Lanterns" c-"%s" r-"%s" z-"Westfall" 55-60 pvp'):format(
        NS.Compat.ClassName("PRIEST"), race)
    assertEqual(f.sends:GetText(), want)
    assertTrue(f.searchButton:IsEnabled())
    assertTrue(rowOf(B.ClassRows(), NS.Compat.ClassName("PRIEST")).selected, "the menu marks the pick")
    local real = M.RAID_CLASS_COLORS
    M.RAID_CLASS_COLORS = { PRIEST = { r = 1, g = 0.5, b = 0 } }
    local color = rowOf(B.ClassRows(), NS.Compat.ClassName("PRIEST")).color
    B.Pick("class", NS.Compat.ClassName("PRIEST"))
    local label = f.classButton.text:GetText()
    M.RAID_CLASS_COLORS = real
    assertEqual(color and color[2], 0.5, "in the class's color")
    assertEqual(label, "|cffff8000" .. NS.Compat.ClassName("PRIEST") .. "|r", "on the button too")
    B.ClassRows()[1].onClick()
    assertEqual(B.Spec().class, nil, "any class again")
    press(f.clearButton)
    assertEqual(B.Text(), "", "Clear empties every field")
    assertEqual(B.Spec().race, nil)
end))

test("builder_opens_filled: from the Search tab's box, and Search sends from the press and closes", fresh(function()
    NS.MainWindow.Open("search")
    local pane = NS.Window.Frame().panes.search
    pane.box:SetText('g-RUNT c-Mage 10-20')
    assertTrue(B.Open())
    local f = B.Frame()
    assertEqual(f.boxes.guild:GetText(), "RUNT")
    assertEqual(f.boxes.minLevel:GetText(), "10")
    assertEqual(f.boxes.maxLevel:GetText(), "20")
    assertEqual(B.Spec().class, "Mage")
    press(f.searchButton)
    assertEqual(#sent, 1, "sent inside the click")
    assertEqual(sent[1], 'g-"RUNT" c-"Mage" 10-20')
    assertFalse(B.IsShown(), "and closed")
    pane.box:SetText("")
end))

test("builder_keys: Enter searches, Tab walks the boxes, Escape closes this window alone", fresh(function()
    B.Open({ spec = "n-Pom" })
    local f = B.Frame()
    f.boxes.name:__fire("OnTabPressed")
    assertTrue(f.boxes.guild:HasFocus(), "Tab moves on")
    f.boxes.free:__fire("OnTabPressed")
    assertTrue(f.boxes.name:HasFocus(), "and round, past the boxes out of sight")
    f.boxes.name:__fire("OnEnterPressed")
    assertEqual(sent[1], 'n-"Pom"')
    assertFalse(B.IsShown())
    B.Open({ spec = "n-Pom" })
    local function listed(name)
        for _, n in ipairs(M.UISpecialFrames) do if n == name then return true end end
        return false
    end
    -- red under: the window left in UISpecialFrames, where one Escape hides every name
    assertTrue(listed(NS.Constants.BUILDER.NAME), "Escape reaches this window")
    assertFalse(listed(NS.Window.FRAME_NAME), "and not the one under it")
    f:Hide()             -- what the client does on Escape
    f:__fire("OnHide")
    assertFalse(listed(NS.Constants.BUILDER.NAME))
    assertTrue(listed(NS.Window.FRAME_NAME), "the window's place is put back")
    assertTrue(NS.Window.IsShown())
    B.Open({ spec = "n-Pom" })
    f.boxes.name:__fire("OnEscapePressed")
    assertFalse(B.IsShown(), "Escape in a box closes it too")
end))

test("builder_over_modal: opening it closes a window over the cards, so Escape still closes it alone", fresh(function()
    Store.Record({ name = "Pom", realm = "Argent Dawn", level = 60, zone = "Westfall", source = "who", t = 1800000000 })
    NS.MainWindow.Open("search")
    assertTrue(NS.Interactions.Open(Store.Key("Pom", "Argent Dawn")))
    assertTrue(B.Open({ spec = "n-Pom" }))
    assertFalse(NS.Interactions.IsShown())
    local function listed(name)
        for _, n in ipairs(M.UISpecialFrames) do if n == name then return true end end
        return false
    end
    assertTrue(listed(NS.Constants.BUILDER.NAME))
    -- red under: the window's name put back over an open builder by the other window's close
    assertFalse(listed(NS.Window.FRAME_NAME))
    B.Close()
    assertTrue(listed(NS.Window.FRAME_NAME))
end))

test("builder_my_level: five levels either side, within 1 and the cap", fresh(function()
    local real = M.__context.level
    local cap = NS.Compat.MaxLevel()
    B.Open({ spec = "" })
    local f = B.Frame()
    local ok, err = pcall(function()
        for lv, want in pairs({ [3] = "1-8", [30] = "25-35", [cap] = (cap - 5) .. "-" .. cap }) do
            M.__context.level = lv
            press(f.myLevel)
            assertEqual(B.Text(), want)
        end
    end)
    M.__context.level = real
    if not ok then error(err, 0) end
end))

test("builder_suggestions: guilds and zones the store knows, by start then by how many, and Enter picks without searching", fresh(function()
    local function seen(name, guild, zone)
        Store.Record({ name = name, level = 20, guild = guild, zone = zone, source = "who", t = 1000 })
    end
    seen("Ann", "Copper Lanterns", "Westfall")
    seen("Bob", "Copper Lanterns", "Westfall")
    seen("Cid", "Copperheads", "Duskwood")
    seen("Dot", "Old Copper", "Westfall")
    seen("Eve", "", "Westfall")
    B.Open({ spec = "" })
    assertEqual(table.concat(B.Suggest("guild", "cop"), ","), "Copper Lanterns,Copperheads,Old Copper")
    assertEqual(#B.Suggest("guild", "Copperheads"), 0, "nothing for the whole name")
    assertEqual(B.Suggest("zone", "west")[1], "Westfall")
    assertEqual(#B.Suggest("guild", ""), 0)
    local box = B.Frame().boxes.guild
    box:SetText("cop")
    box.bwSuggest:Refresh()
    box:__fire("OnArrowPressed", "DOWN")
    box:__fire("OnEnterPressed")
    assertEqual(box:GetText(), "Copper Lanterns", "Enter picks the marked one")
    assertEqual(#sent, 0, "and does not search")
    box:__fire("OnEnterPressed")
    assertEqual(#sent, 1, "the next Enter does")
end))

test("builder_tab_keeps_text: Tab leaves a part of a name as typed, and takes only a suggestion marked with the arrows", fresh(function()
    for i, guild in ipairs({ "RUNTS OF WAR", "RUNTS OF WAR", "RUNTIME" }) do
        Store.Record({ name = "P" .. string.char(96 + i), level = 20, guild = guild, source = "who", t = 1000 })
    end
    B.Open({ spec = "" })
    local boxes = B.Frame().boxes
    local box = boxes.guild
    local function typed(...)
        box:SetText("RUNT")
        box.bwSuggest:Refresh()
        assertTrue(box.bwSuggest:IsShown(), "the list is open")
        for _, key in ipairs({ ... }) do box:__fire("OnArrowPressed", key) end
        box:__fire("OnTabPressed")
        assertFalse(box.bwSuggest:IsShown())
        assertTrue(boxes.zone:HasFocus(), "and Tab moves on")
        boxes.zone:ClearFocus()
        return box:GetText()
    end
    -- red under: the library's Tab, which takes the first row with nothing marked
    assertEqual(typed(), "RUNT", "part of a name is a search of its own")
    assertEqual(typed("DOWN"), "RUNTS OF WAR", "a marked one is taken")
    assertEqual(typed("DOWN", "DOWN", "DOWN"), "RUNTIME", "the mark stops at the last row")
    assertEqual(typed("DOWN", "UP"), "RUNT", "the mark taken off again")
end))

test("builder_save: Save asks for the name in the same window, then keeps the search", fresh(function()
    B.Open({ spec = 'g-"RUNT" 60', filters = { class = "MAGE" } })
    local f = B.Frame()
    assertFalse(f.rows.saveAs:IsShown())
    press(f.saveButton)
    assertTrue(f.rows.saveAs:IsShown(), "the name's row")
    assertEqual(S.Count(), 0, "nothing kept yet")
    assertEqual(f.boxes.saveAs:GetText(), "Guild: RUNT · Level 60", "filled with the search in words")
    assertTrue(f.saveButton.primary and not f.searchButton.primary, "Save is the next step now")
    f.boxes.saveAs:SetText("  RUNT at the cap ")
    f.boxes.saveAs:__fire("OnEnterPressed")
    assertEqual(S.Count(), 1)
    local e = S.List()[1]
    assertEqual(e.name, "RUNT at the cap")
    assertEqual(e.terms[1], 'g-"RUNT" 60')
    assertEqual(e.filters.class, "MAGE", "the filters it was handed")
    assertFalse(B.IsShown())
    assertEqual(#sent, 0, "a save never searches")
    -- opened by Save itself, the name is asked for at once
    B.Open({ spec = "n-Pom", saving = true })
    assertTrue(f.rows.saveAs:IsShown())
end))

test("builder_edit: a saved search is edited in place; a new name alone keeps its last run", fresh(function()
    local e = S.Create("Healers", "60 c-Priest", { zone = "Orgrimmar" })
    e.lastRun = 100
    assertTrue(B.Open({ savedId = e.id }))
    local f = B.Frame()
    assertEqual(f.boxes.saveAs:GetText(), "Healers")
    assertTrue(f.rows.saveAs:IsShown())
    assertEqual(f.boxes.minLevel:GetText(), "60")
    f.boxes.saveAs:SetText("Priests")
    press(f.saveButton)
    assertEqual(S.Count(), 1, "the same one")
    assertEqual(e.name, "Priests")
    assertEqual(e.terms[1], "60 c-Priest", "its own text")
    assertEqual(e.lastRun, 100, "not run anew")
    assertEqual(e.filters.zone, "Orgrimmar")
    B.Open({ savedId = e.id })
    type_("maxLevel", "70")
    press(f.saveButton)
    assertEqual(e.terms[1], 'c-"Priest" 60-70')
    assertEqual(e.lastRun, nil, "another search: never run")
    -- an unchanged one searched from here is that saved search's run
    B.Open({ savedId = e.id })
    press(f.searchButton)
    assertEqual(S.Pending(), e.id)
    assertFalse(B.Open({ savedId = 999 }), "no such search")
end))

test("builder_start: what it was handed goes before the saved search's own, and the first box takes the focus", fresh(function()
    assertFalse(B.Open({ savedId = 999 }))
    -- red under: the window opened before the search is looked for
    assertFalse(NS.Window.IsShown(), "a search that is gone opens nothing")
    -- a table of fields fills the form as it is
    assertTrue(B.Open({ spec = { guild = "RUNT", class = "Mage", minLevel = 10 } }))
    local f = B.Frame()
    assertEqual(B.Text(), 'g-"RUNT" c-"Mage" 10-')
    assertTrue(f.boxes.name:HasFocus(), "the form starts at its first box")
    assertFalse(f.rows.saveAs:IsShown())
    -- a list of texts, one or several
    B.Open({ spec = { "n-Pom" } })
    assertEqual(f.boxes.name:GetText(), "Pom")
    B.Open({ spec = { "n-Pom", "n-Zul" }, name = "Both" })
    assertEqual(f.boxes.terms:GetText(), "n-Pom + n-Zul")
    -- red under: the focus given to a box out of sight
    assertTrue(f.boxes.terms:HasFocus(), "several terms start at the text")
    assertEqual(f.boxes.saveAs:GetText(), "Both", "the name it was handed")
    B.Open({ spec = "", saving = true })
    -- red under: a name asked for with nothing to keep
    assertFalse(f.rows.saveAs:IsShown(), "nothing to save yet")
    assertTrue(f.boxes.name:HasFocus())
    -- over a saved search, a text and a name of its own
    local e = S.Create("Healers", "60 c-Priest")
    B.Open({ savedId = e.id, spec = "n-Pom", name = "Poms" })
    assertEqual(f.boxes.name:GetText(), "Pom")
    -- red under: the saved search's own name put first
    assertEqual(f.boxes.saveAs:GetText(), "Poms")
    assertTrue(f.rows.saveAs:IsShown(), "still the saved search's edit")
end))

test("builder_test_mode: it closes when test mode comes or goes, and never writes to the other world's searches", fresh(function()
    local e = S.Create("REAL ONE", 'g-"RealGuild"')
    e.lastRun = 100
    local function unchanged(when)
        assertEqual(e.name, "REAL ONE", when)
        assertEqual(e.terms[1], 'g-"RealGuild"', when)
        assertEqual(e.lastRun, 100, when)
    end
    NS.MainWindow.Open("search")
    NS.ToggleTestMode()
    local ok, err = pcall(function()
        assertTrue(B.Open({ savedId = e.id }), "the sample's own search with that id")
        assertTrue(B.Frame().boxes.saveAs:GetText() ~= "REAL ONE")
    end)
    NS.ToggleTestMode()
    if not ok then error(err, 0) end
    assertFalse(B.IsShown(), "closed as test mode ends")
    assertEqual(B.Save(), nil, "a press while it fades out")
    unchanged("after a Save")
    -- the other way: an edit of the real one is not kept in the sample world
    B.Open({ savedId = e.id })
    NS.ToggleTestMode()
    local shown = B.IsShown()
    NS.ToggleTestMode()
    assertFalse(shown, "closed as test mode starts")
    -- the second guard, with no message sent: Save and Search both refuse
    for _, act in ipairs({ "Save", "Search" }) do
        B.Open({ savedId = e.id })
        Store.Overlay({})
        local other = S.Create("Other", "n-Other")
        local done = B[act]()
        Store.Overlay(nil)
        assertFalse(done and true or false, act)
        assertEqual(other.name, "Other", act)
        assertFalse(B.IsShown(), act .. " closes it")
    end
    assertEqual(#sent, 0)
    unchanged("at the end")
    -- a change to the history alone leaves it open
    B.Open({ savedId = e.id })
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, nil)
    assertTrue(B.IsShown())
end))

test("builder_edit_terms: a search of several terms is edited as text and loses none", fresh(function()
    local e = S.Create("Healers", { "60 c-Priest", "60 c-Druid", "60 c-Shaman" })
    B.Open({ savedId = e.id })
    local f = B.Frame()
    assertTrue(f.rows.terms:IsShown() and not f.rows.guild:IsShown(), "one text box in place of the form")
    assertEqual(f.boxes.terms:GetText(), "60 c-Priest + 60 c-Druid + 60 c-Shaman")
    press(f.saveButton)
    assertEqual(#e.terms, 3)
    assertEqual(table.concat(e.terms, "|"), "60 c-Priest|60 c-Druid|60 c-Shaman")
    B.Open({ savedId = e.id })
    type_("terms", "60 c-Priest + 60 c-Druid")
    press(f.saveButton)
    assertEqual(#e.terms, 2)
    B.Open({ spec = "n-Pom" })
    assertTrue(f.rows.guild:IsShown() and not f.rows.terms:IsShown(), "the form again for one term")
end))

test("builder_closes: with a tab pick, the window's body hidden, and the stand-down; it never opens while off", fresh(function()
    B.Open({ spec = "n-Pom" })
    local f = B.Frame()
    assertTrue(f.shade:IsShown())
    assertEqual(f:GetFrameStrata(), NS.Constants.LAYERS.STRATA.MODAL)
    NS.MainWindow.SelectTab("history")
    assertFalse(B.IsShown(), "a tab pick")
    assertFalse(f.shade:IsShown())
    B.Open({ spec = "n-Pom" })
    assertEqual(NS.MainWindow.ActiveTab(), "search", "it opens over Search")
    NS.Window.Frame().split:__fire("OnHide")
    assertFalse(B.IsShown(), "the window closed or folded")
    B.Open({ spec = "n-Pom" })
    NS.SetByPath("enabled", false)
    local shown, opened = B.IsShown(), B.Open({ spec = "n-Pom" })
    NS.SetByPath("enabled", true)
    assertFalse(shown, "the stand-down")
    assertFalse(opened, "refused while off")
end))

test("builder_tips: every control says what it does", fresh(function()
    B.Open({ spec = "" })
    local f = B.Frame()
    for key, box in pairs(f.boxes) do assertTrue(NS.Tip.Read(box) ~= nil, "a tooltip on " .. key) end
    for _, key in ipairs({ "searchButton", "saveButton", "clearButton", "myLevel", "classButton", "raceButton" }) do
        assertTrue(NS.Tip.Read(f[key]) ~= nil, "a tooltip on " .. key)
    end
end))

test("builder_title: the bare name, then what the window is for", fresh(function()
    local e = S.Create("Healers", "60 c-Priest")
    B.Open({ spec = "n-Pom" })
    -- red under: the branded name, or the view alone
    assertEqual(B.Frame().title:GetText(), "Better Who · Build a search")
    B.Close()
    B.Open({ savedId = e.id })
    assertEqual(B.Frame().title:GetText(), "Better Who · Edit a saved search")
end))

test("builder_layer: toplevel and clamped at the modal tier, a question asked before it kept over it, the close mark alone in the shared strip", fresh(function()
    local raised, real = 0, NS.RaiseStaticPopups
    NS.RaiseStaticPopups = function() raised = raised + 1 end
    local ok, err = pcall(B.Open, { spec = "n-Pom" })
    NS.RaiseStaticPopups = real
    if not ok then error(err, 0) end
    local f = B.Frame()
    assertEqual(raised, 1, "a question on screen is raised over it")
    assertTrue(f:IsToplevel(), "a click raises it among its peers")
    assertTrue(f:IsClampedToScreen())
    assertEqual(f:GetFrameStrata(), NS.Constants.LAYERS.STRATA.MODAL)
    assertTrue(f:GetFrameLevel() > f.shade:GetFrameLevel(), "over its shade")
    local hb = f.headerButtons
    assertTrue(hb ~= nil and hb.companion == true, "a companion window's strip")
    assertEqual(hb.settings, nil, "with no settings mark")
    assertEqual(hb.close, f.closeButton)
    press(f.closeButton)
    assertFalse(B.IsShown(), "and it closes the window")
end))

test("builder_deleted_under_it: the saved search it edits deleted meanwhile closes it; another one's deletion does not", fresh(function()
    local e, other = S.Create("Healers", "60 c-Priest"), S.Create("Other", "n-Other")
    B.Open({ savedId = e.id })
    S.Delete(other.id)
    assertTrue(B.IsShown(), "another search went")
    -- red under: a window left up whose Save and Search do nothing
    S.Delete(e.id)
    assertFalse(B.IsShown())
    -- the second guard, with nothing said: a press closes it rather than do nothing
    for _, act in ipairs({ "Save", "Search" }) do
        local gone = S.Create("Gone", "n-Gone")
        B.Open({ savedId = gone.id })
        table.remove(S.List())
        assertFalse(B[act]() and true or false, act)
        assertFalse(B.IsShown(), act .. " closes it")
    end
    assertEqual(#sent, 0)
    -- a new search is no saved one's
    B.Open({ spec = "n-Pom" })
    S.Delete(S.Create("Third", "n-Third").id)
    assertTrue(B.IsShown())
end))

test("builder_pick_stays_shut: a picked suggestion's list does not open again until the player types", fresh(function()
    for i, guild in ipairs({ "RUNT", "RUNT", "RUNTIME" }) do
        Store.Record({ name = "P" .. string.char(96 + i), level = 20, guild = guild, source = "who", t = 1000 })
    end
    B.Open({ spec = "" })
    local box = B.Frame().boxes.guild
    -- the client's order: Enter drops the focus, the pick writes the text and takes the focus back
    local real = box.SetFocus
    rawset(box, "SetFocus", function(self)
        real(self)
        self:__fire("OnEditFocusGained")
    end)
    local ok, err = pcall(function()
        box:SetText("RUN")
        box.bwSuggest:Refresh()
        box:__fire("OnArrowPressed", "DOWN")
        box:__fire("OnEnterPressed")
        assertEqual(box:GetText(), "RUNT")
        M.__fireTimers()
        -- red under: the focus the pick takes back opening the list on the longer names
        assertFalse(box.bwSuggest:IsShown(), "shut after the pick")
        box:SetFocus()
        M.__fireTimers()
        assertFalse(box.bwSuggest:IsShown(), "and on the way back into the box")
        box:__fire("OnTextChanged", true)
        M.__fireTimers()
        assertTrue(box.bwSuggest:IsShown(), "typing asks again")
    end)
    rawset(box, "SetFocus", real)
    if not ok then error(err, 0) end
end))
