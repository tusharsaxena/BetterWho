-- tests/test_history.lua — modules/HistoryView.lua and modules/HistoryTab.lua (BW-HIST, spec §7): the
-- History tab's one row a player, its filters (each dimension), its group heads, Save / Reset / Clear with Loot History's
-- semantics, the export, the level-up mark, the row menu, the footer and the stale re-read.
local T = _G.BW_TEST
local tipLines = dofile("tests/tip_lines.lua")
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, HV, HT = NS.Store, NS.HistoryView, NS.HistoryTab
local H, D = 3600, 86400
local NOW = os.time()

local MAGE, BANK = "Ka0smage-Realm", "Ka0sbank-Realm"

local function record(name, over)
    local s = { name = name, realm = "Realm", level = 60, guild = "RUNT", race = "Human", class = "ROGUE", sex = 2,
        zone = "Blackrock Mountain", source = "who", t = NOW - H, by = BANK }
    for k, v in pairs(over or {}) do s[k] = v end
    assert(Store.Record(s) == "new", "recorded " .. name)
end

-- Seven sightings of three people: Stabbz levels 59 to 60 under your eyes, Adeline joins a guild,
-- Pom is a low gnome seen 40 days ago.
local function seed()
    record("Pom", { t = NOW - 40 * D, level = 20, guild = "", race = "Gnome", class = "MAGE", zone = "Elwynn Forest",
        source = "target", by = MAGE })
    record("Adeline", { t = NOW - 10 * D, level = 58, guild = "", race = "Night Elf", class = "DRUID",
        zone = "Winterspring", subzone = "Everlook", source = "mouseover", by = MAGE })
    record("Stabbz", { t = NOW - 3 * D - 600, level = 59, zone = "Burning Steppes", subzone = "Dreadmaul Rock",
        source = "target", by = MAGE })
    record("Stabbz", { t = NOW - 3 * D, zone = "Burning Steppes", subzone = "Flame Crest", source = "nameplate",
        by = MAGE })
    record("Stabbz", { t = NOW - 2 * D, zone = "Blackrock Spire", subzone = "Hordemar City", source = "group",
        by = MAGE })
    record("Adeline", { t = NOW - H - 60, race = "Night Elf", class = "DRUID" })
    record("Stabbz", { t = NOW - H })
end

-- Each case: a fresh store with the seed, the History views back to stock with nothing saved, the
-- window shut.
local function fresh(fn)
    return function()
        local before = Store.Attach({})
        HV.Reset("history")
        HV.Reset("insights")
        seed()
        HT.Reload()
        local ok, err = pcall(fn)
        NS.Window.Hide()
        if NS.IsTestMode() then NS.ToggleTestMode() end
        HV.Reset("history")
        HV.Reset("insights")
        Store.Attach(before)
        HT.Reload()
        if not ok then error(err, 0) end
    end
end

-- The rows `view` keeps, gathered in one go and ordered, as "Name@level" in order.
local function gather(view)
    local job = HV.NewGather(view, NOW)
    assertTrue(job.Step(nil), "one unbudgeted step walks everything")
    return HV.Order(job.Result().rows, view), job.Result()
end

local function names(rows)
    local out = {}
    for _, r in ipairs(rows) do out[#out + 1] = r.name .. "@" .. tostring(r.level) end
    return table.concat(out, ",")
end

local function with(over)
    local v = HV.Stock()
    for k, x in pairs(over) do v[k] = x end
    return v
end

-- ── the cases ───────────────────────────────────────────────────────────────────────────────────

test("history_filter_each_dimension: every filter keeps players at their newest match, last seen first", fresh(function()
    local all, res = gather(HV.Stock())
    assertEqual(names(all), "Stabbz@60,Adeline@60,Pom@20", "the stock view: everyone once, last seen first")
    assertEqual(res.total, 7)
    assertEqual(res.people, 3)
    assertEqual(res.players, 3)
    assertEqual(res.sightings, 7)

    -- today is the calendar day (just after midnight it can hold no sighting at all)
    local today = {}
    for _, r in ipairs(all) do
        if os.date("%Y-%m-%d", r.t) == os.date("%Y-%m-%d", NOW) then today[#today + 1] = r end
    end
    assertEqual(names(gather(with{ date = "today" })), names(today), "date: today")
    local function kept(over) return select(2, gather(with(over))).sightings end
    assertEqual(kept{ date = "7d" }, 5, "date: last 7 days")
    assertEqual(kept{ date = "30d" }, 6, "date: last 30 days")
    assertEqual(names(gather(with{ date = "30d" })), "Stabbz@60,Adeline@60", "which drops Pom")
    assertEqual(names(gather(with{ source = "target" })), "Stabbz@59,Pom@20", "source: at the match, not the newest")
    assertEqual(names(gather(with{ zone = "Burning Steppes" })), "Stabbz@60", "zone")
    assertEqual(kept{ zone = "Burning Steppes" }, 2, "both his sightings there counted")
    assertEqual(names(gather(with{ class = "DRUID" })), "Adeline@60", "class")
    assertEqual(names(gather(with{ level = { 50, 59 } })), "Stabbz@59,Adeline@58", "level band")
    assertEqual(names(gather(with{ guild = "RUNT" })), "Stabbz@60,Adeline@60", "guild")
    assertEqual(kept{ guild = "RUNT" }, 5, "guild")
    assertEqual(names(gather(with{ noGuild = true })), "Adeline@58,Pom@20", "no guild")
    assertEqual(names(gather(with{ by = BANK })), "Stabbz@60,Adeline@60", "seen by")
    assertEqual(names(gather(with{ search = "everl" })), "Adeline@58", "search: a sub-zone, case folded")
    assertEqual(names(gather(with{ search = "pom" })), "Pom@20", "search: a name")
    assertEqual(#gather(with{ search = "runt" }), 2, "search: a guild")
    assertEqual(names(gather(with{ class = "ROGUE", source = "nameplate" })), "Stabbz@60", "filters stack")

    -- every menu offers what the store holds, whatever the other filters keep
    local _, narrow = gather(with{ class = "MAGE" })
    local zones = {}
    for _, o in ipairs(HV.Options(narrow.options, "zone")) do zones[#zones + 1] = o.label end
    assertEqual(table.concat(zones, ","), "Blackrock Mountain,Blackrock Spire,Burning Steppes,Elwynn Forest,Winterspring")
    local bys = {}
    for _, o in ipairs(HV.Options(narrow.options, "by")) do bys[#bys + 1] = o.label end
    assertEqual(table.concat(bys, ","), "Ka0sbank,Ka0smage", "seen by shows the character's name")
    local bands = {}
    for _, o in ipairs(HV.Options(narrow.options, "level")) do bands[#bands + 1] = o.label end
    assertEqual(bands[1], "20-29", "level bands in level order")

    -- through the tab: a filter set there is a new gather
    HT.Set("class", "DRUID")
    NS.MainWindow.Open("history")
    assertEqual(#HT.Result().rows, 1, "the tab gathered for its filter")
    assertEqual(NS.Window.Frame().foot.left:GetText(), "Showing 1 of 3 players · 2 sightings")
end))

test("history_one_row_a_player: at the newest sighting that matches, under every grouping and a stepped walk",
    fresh(function()
        -- red under: a row a sighting; or a person's row taken from their newest sighting and then filtered
        local job = HV.NewGather(with{ search = "dreadmaul" }, NOW)
        job.Step(nil)
        local rows = job.Result().rows
        assertEqual(#rows, 1)
        assertEqual(rows[1].t, NOW - 3 * D - 600, "the older sighting is the match")
        assertEqual(rows[1].subzone, "Dreadmaul Rock")
        assertEqual(rows[1].seen, 4, "Seen stays the lifetime count")

        local realPeople = Store.CHUNK_PEOPLE
        Store.CHUNK_PEOPLE = 1   -- the walk reuses its rows: a kept row must be its own
        job = HV.NewGather(HV.Stock(), NOW)
        local steps = 0
        repeat steps = steps + 1 until job.Step(1000) or steps > 100
        Store.CHUNK_PEOPLE = realPeople
        assertTrue(steps >= 3, "steps: " .. steps)
        rows = HV.Order(job.Result().rows, HV.Stock())
        assertEqual(names(rows), "Stabbz@60,Adeline@60,Pom@20")
        assertEqual(rows[1].n .. rows[2].n .. rows[3].n, "421", "each player's matching sightings")
        for _, g in ipairs(HV.GROUPS) do
            local met = {}
            for _, it in ipairs(HV.Items(rows, with{ groupBy = g })) do
                if it.kind == "row" then
                    assertEqual(met[it.row.key], nil, g .. ": " .. it.row.name .. " twice")
                    met[it.row.key] = true
                end
            end
            assertEqual((met[rows[1].key] and met[rows[2].key] and met[rows[3].key]) == true, true, g)
        end
    end))

local function inspectOf(name, t, over)
    local data = { t = t, ilvl = 61.6, items = { [1] = "|cffa335ee|Hitem:16866::::::::60:::::|h[Helm]|h|r" } }
    for k, v in pairs(over or {}) do data[k] = v end
    assert(Store.SetInspect({ name = name, realm = "Realm" }, data), "inspected " .. name)
end

test("history_seen_and_info: both filter and sort, and an old saved view opens without them", fresh(function()
    inspectOf("Adeline", NOW - D)
    inspectOf("Pom", NOW - 2 * D)
    assertEqual(names(gather(with{ seen = "once" })), "Pom@20")
    assertEqual(names(gather(with{ seen = 2 })), "Stabbz@60,Adeline@60")
    assertEqual(names(gather(with{ seen = 5 })), "", "nobody five times")
    assertEqual(names(gather(with{ info = "yes" })), "Adeline@60,Pom@20")
    assertEqual(names(gather(with{ info = "no" })), "Stabbz@60")
    -- the lifetime count, not the sightings still kept or matched
    assertEqual(names(gather(with{ seen = 2, source = "target" })), "Stabbz@59", "one match, seen four times")

    assertTrue(HT.Set("sort", "seen"))
    assertTrue(HV.View("history").desc, "the first click puts the most seen first")
    assertEqual(names(gather(HV.View("history"))), "Stabbz@60,Adeline@60,Pom@20")
    HT.Set("sort", "seen")
    assertEqual(names(gather(HV.View("history"))), "Pom@20,Adeline@60,Stabbz@60", "turned round")
    HT.Set("sort", "info")
    assertEqual(names(gather(HV.View("history"))), "Adeline@60,Pom@20,Stabbz@60", "the newest inspect first")

    assertFalse(HV.Set("history", "seen", 3), "not a count the filter takes")
    assertFalse(HV.Set("history", "info", true))
    assertFalse(HV.Filtered("history"))
    assertTrue(HV.Set("history", "seen", 5))
    assertTrue(HV.Set("history", "info", "no"))
    assertTrue(HV.Filtered("history"))
    assertTrue(HT.Save())
    HT.Set("seen", nil)
    HT.Clear()
    assertEqual(HV.View("history").seen, 5, "saved and back")
    assertEqual(HV.View("history").info, "no")

    NS.db.profile.savedViews = { history = { groupBy = "zone", sort = "level", desc = true, date = "7d", search = "" } }
    HV.ForgetLive()
    assertEqual(HV.View("history").seen, nil, "a view saved before the two filters")
    assertEqual(HV.View("history").groupBy, "zone")
    NS.db.profile.savedViews = { history = { seen = "often", info = 7 } }
    HV.ForgetLive()
    assertEqual(HV.View("history").seen, nil, "a damaged one")
    assertEqual(HV.View("history").info, nil)
end))

-- Give the list pane `w` pixels and lay it again; the list draws `rows` rows.
local function sized(pane, w, rows)
    pane.header:__setGeom(w, HT.HEADER_H)
    pane.layoutW = nil
    pane.list.frame:__setGeom(w, (rows or 9) * HT.ROW_H)
    pane.list:Resize()
    NS.Window.Render()
end

-- Pom 5 stars, Adeline 2, Stabbz none.
local function rate()
    Store.SetRating(Store.Key("Pom", "Realm"), 5)
    Store.SetRating(Store.Key("Adeline", "Realm"), 2)
end

test("history_rating: filters by that many stars or more, sorts the most first and the unrated last either way", fresh(function()
    rate()
    assertEqual(names(gather(with{ rating = 5 })), "Pom@20")
    -- red under: a filter that keeps only the exact number
    assertEqual(names(gather(with{ rating = 1 })), "Adeline@60,Pom@20")
    assertEqual(names(gather(with{ rating = 3 })), "Pom@20")
    assertEqual(names(gather(with{ rating = "none" })), "Stabbz@60")
    HT.Set("sort", "rating")
    assertTrue(HV.View("history").desc, "the first click puts the most stars first")
    assertEqual(names(gather(HV.View("history"))), "Pom@20,Adeline@60,Stabbz@60")
    HT.Set("sort", "rating")
    -- red under: an unrated player read as no stars, and so the least
    assertEqual(names(gather(HV.View("history"))), "Adeline@60,Pom@20,Stabbz@60")

    for _, bad in ipairs({ 0, 6, 2.5, "5", "some", true }) do assertFalse(HV.Set("history", "rating", bad)) end
    assertFalse(HV.Filtered("history"))
    assertTrue(HV.Set("history", "rating", 4))
    assertTrue(HV.Filtered("history"))
    assertTrue(HT.Save())
    HT.Set("rating", "none")
    HT.Clear()
    assertEqual(HV.View("history").rating, 4, "saved and back")
    HT.Reset()
    assertEqual(HV.View("history").rating, nil)

    NS.db.profile.savedViews = { history = { groupBy = "zone", seen = 5 } }
    HV.ForgetLive()
    assertEqual(HV.View("history").rating, nil, "a view saved before the filter")
    assertEqual(HV.View("history").seen, 5)
    NS.db.profile.savedViews = { history = { rating = 9 } }
    HV.ForgetLive()
    -- red under: a damaged view that hides everyone, under a button with no words
    assertEqual(HV.View("history").rating, nil, "a damaged one")
    NS.db.profile.savedViews = nil
end))

test("history_rating_cell: the stars in their own column at the least window size, none left on a pooled row", fresh(function()
    rate()
    -- red under: a damaged rating compared as a number
    Store.Person(Store.Key("Stabbz", "Realm")).rating = "4"
    HT.Reload()
    NS.MainWindow.Open("history")
    local pane = NS.Window.Frame().panes.history
    sized(pane, 818)
    local rows = pane.list.rows
    assertTrue(pane.columns.rating:IsShown(), "in the narrowest list")
    assertEqual(rows[1].cells.rating:GetText(), "", "Stabbz")
    assertEqual(rows[2].cells.rating:GetText(), NS.Stars.Text(2, HT.STAR))
    assertEqual(rows[3].cells.rating:GetText(), NS.Stars.Text(5, HT.STAR))
    assertTrue(pane.layout.rating.w >= 5 * HT.STAR, "room for five")
    HT.Set("sort", "rating")
    assertEqual(rows[1].cells.rating:GetText(), NS.Stars.Text(5, HT.STAR))
    assertEqual(rows[3].cells.rating:GetText(), "", "the last one's stars are gone")
    HT.Set("groupBy", "guild")
    assertFalse(rows[1].cells.rating:IsShown(), "a group head has none")
end))

test("history_insights_every_sighting: Insights still counts every sighting, its seen and info filters too",
    fresh(function()
        inspectOf("Stabbz", NOW - D)
        local all = NS.Insights.Compute(HV.Stock(), NOW)
        assertEqual(all.shown, 7)
        assertEqual(all.players, 3)
        assertEqual(NS.Insights.Compute(with{ info = "yes" }, NOW).shown, 4, "all of the inspected player's")
        assertEqual(NS.Insights.Compute(with{ seen = "once" }, NOW).shown, 1)
        Store.SetRating(Store.Key("Stabbz", "Realm"), 4)
        assertEqual(NS.Insights.Compute(with{ rating = 4 }, NOW).shown, 4, "all of the rated player's")
        assertEqual(NS.Insights.Compute(with{ rating = "none" }, NOW).shown, 3)
    end))

test("history_group_headers: each grouping heads its groups with a summary, folded groups hide rows", fresh(function()
    local rows = gather(HV.Stock())
    local items = HV.Items(rows, with{ groupBy = "guild" })
    assertEqual(items[1].label, "RUNT · 2 players · 6 sightings", "players first, then their sightings")
    assertTrue(items[2].kind == "row" and items[2].row.name == "Stabbz", "rows under their head")
    local last
    for _, it in ipairs(items) do if it.kind == "group" then last = it.label end end
    assertEqual(last, "No guild · 1 player · 1 sighting", "the blank group last")

    items = HV.Items(rows, with{ groupBy = "day" })
    assertEqual(items[1].label:match("^[^ ]+"), os.date("%d-%b-%Y", NOW - H), "days newest first")
    items = HV.Items(rows, with{ groupBy = "source" })
    assertEqual(items[1].label, "/who · 2 players · 6 sightings")
    items = HV.Items(rows, with{ groupBy = "zone" })
    assertEqual(items[1].label, "Blackrock Mountain · 2 players · 6 sightings")

    local shut = HV.Items(rows, with{ groupBy = "guild" }, { RUNT = true })
    assertEqual(shut[1].collapsed, true)
    assertEqual(shut[2].kind, "group", "a folded group shows its head alone")

    -- through the tab: a head's click folds it
    HT.Set("groupBy", "guild")
    NS.MainWindow.Open("history")
    local n = #HT.Items()
    HT.ToggleGroup("RUNT")
    assertEqual(#HT.Items(), n - 2, "the folded group's rows left out")
    HT.ToggleGroup("RUNT")
    assertEqual(#HT.Items(), n)
end))

test("history_save_reset_clear: Loot History's semantics, only a saved view survives", fresh(function()
    local p = NS.db.profile
    HT.Set("class", "ROGUE")
    HT.Set("groupBy", "zone")
    HT.Set("sort", "player")
    assertTrue(HT.Save(), "saved")
    assertEqual(p.savedViews.history.class, "ROGUE")
    assertEqual(p.savedViews.history.groupBy, "zone")
    assertEqual(p.savedViews.insights, nil, "another tab's slot untouched")

    HT.Set("class", "MAGE")
    HT.Set("date", "today")
    HT.Clear()
    local v = HV.View("history")
    assertEqual(v.class, "ROGUE", "Clear goes back to the saved view")
    assertEqual(v.date, "all")
    assertEqual(v.sort, "player")
    assertEqual(p.savedViews.history.class, "ROGUE", "Clear keeps the slot")

    HT.Set("zone", "Winterspring")
    HV.ForgetLive()
    assertEqual(HV.View("history").zone, nil, "a new session opens on the saved view")
    assertEqual(HV.View("history").class, "ROGUE")

    HT.Reset()
    assertEqual(p.savedViews, nil, "Reset drops the slot, and savedViews with its last one")
    v = HV.View("history")
    assertEqual(v.class, nil)
    assertEqual(v.groupBy, "none")
    assertEqual(v.sort, "when")
    assertEqual(v.desc, true, "the stock view: newest first")

    HT.Set("source", "who")
    HT.Clear()
    assertEqual(HV.View("history").source, nil, "Clear with nothing saved is the stock view")
    HT.Set("source", "who")
    HV.ForgetLive()
    assertEqual(HV.View("history").source, nil, "an unsaved view does not survive")

    NS.ToggleTestMode()
    HT.Set("class", "DRUID")
    assertFalse(HT.Save(), "test mode refuses Save")
    assertEqual(p.savedViews, nil, "and writes nothing")
end))

test("history_export_csv: Current view and All data, the History columns", fresh(function()
    local X = M.LibStub("LibKa0s-Export-1.0")
    HT.Set("class", "DRUID")
    Store.SetInspect({ name = "Adeline", realm = "Realm" }, { t = NOW - 2 * D, ilvl = 60 })
    Store.SetRating(Store.Key("Adeline", "Realm"), 3)
    HT.Reload()
    local view = HT.ExportView()
    assertEqual(view.title, "Export History")
    assertEqual(table.concat(view.formats, ","), "csv,tsv")
    local _, current = view.datasets[2].prepare(nil, {})
    local text = X.Serialize(current, "csv")
    local lines = {}
    for line in text:gmatch("[^\r\n]+") do lines[#lines + 1] = line end
    local header
    for i, line in ipairs(lines) do if line:find("^Date,") then header = i end end
    assertTrue(header ~= nil, "a header line: " .. text)
    assertEqual(lines[header], "Date,Time,Player,Level,Level up,Race,Class,Guild,Zone,Sub-zone,Source,Seen by,Rating,Seen,Inspected")
    assertEqual(#lines - header, 1, "the row on show")
    assertEqual(lines[header + 1], os.date("%Y-%m-%d", NOW - H - 60) .. "," .. os.date("%H:%M", NOW - H - 60)
        .. ",Adeline,60,yes,Night Elf," .. NS.Compat.ClassName("DRUID") .. ",RUNT,Blackrock Mountain,,/who,Ka0sbank,3,2," .. os.date("%Y-%m-%d", NOW - 2 * D))

    local done, all = view.datasets[1].prepare(nil, {})
    assertTrue(done, "All data runs to its end without a budget")
    assertEqual(#all.rows, 3, "All data: every player once, whatever the filters")
    local up
    for _, r in ipairs(all.rows) do if r.up then up = r end end
    assertTrue(up ~= nil and up.level == 60 and up.name == "Adeline", "the level-up row")
    assertTrue(X.Serialize(all, "csv"):find(",60,yes,", 1, true) ~= nil, "Level up says yes")

    -- the modal itself, through the window
    NS.MainWindow.Open("history")
    assertTrue(HT.Export(), "the export modal opens")
    local win = NS.ExportWindow()
    local out = win:Export("currentView", "tsv")
    assertTrue(type(out) == "string" and out:find("Adeline", 1, true) ~= nil, "the modal exports the view")
    win:Hide()
end))

-- ── an export of samples says so (BW-171, LibKa0s#171) ───────────────────────────────────────────

-- Whether the export dialog shows the strip of a kind, and the dialog.
local function exportStrips()
    local f = NS.ExportWindow(true):GetFrame()
    return function(kind)
        local strip = f.__markers and f.__markers[kind]
        return strip ~= nil and strip:IsShown() == true
    end, f
end

-- Every height the dialog is given from here on.
local function keepHeight(f)
    if not rawget(f, "__heights") then
        local set = f.SetHeight
        rawset(f, "__heights", {})
        rawset(f, "SetHeight", function(self, h) table.insert(rawget(f, "__heights"), h) return set(self, h) end)
    end
    return rawget(f, "__heights")
end

test("export marker: refreshing the strips never builds an export dialog nobody opened", fresh(function()
    -- red under: RefreshStrips asking NS.ExportWindow() without its peek
    local real, asked = NS.ExportWindow, {}
    NS.ExportWindow = function(peek) asked[#asked + 1] = peek == true return nil end
    local ok, err = pcall(NS.Window.RefreshStrips)
    NS.ExportWindow = real
    assertTrue(ok, tostring(err))
    assertEqual(#asked, 1, "asked once")
    assertTrue(asked[1], "with the peek, which builds nothing")
end))

test("export marker: neither mode, no strip and today's height; the text never says it", fresh(function()
    NS.MainWindow.Open("history")
    assertEqual(NS.Window.Mode(), nil)
    assertTrue(HT.Export())
    local shown, f = exportStrips()
    assertFalse(shown("test"))
    assertFalse(shown("sim"))
    local heights = keepHeight(f)
    local plain = NS.ExportWindow():Export("currentView", "tsv")
    NS.ExportWindow():Refresh()
    local bare = heights[#heights]
    NS.ToggleTestMode()
    assertTrue(shown("test"), "test mode turned on with the dialog open")
    assertEqual(heights[#heights] - bare, 18, "taller by the strip")
    local tall = heights[#heights]
    local text = NS.ExportWindow():Export("currentView", "tsv")
    assertTrue(text:find("samples", 1, true) == nil, "no marker line in the text")
    assertEqual((text:match("^[^\n]*")), (plain:match("^[^\n]*")), "it still starts at the heading row")
    -- red under: no TEST_MODE_CHANGED route to the dialog
    NS.ToggleTestMode()
    assertFalse(shown("test"), "the strip goes at once")
    assertEqual(tall - heights[#heights], 18, "and the dialog shrinks back")
    NS.ExportWindow():Hide()
end))

test("export marker: test mode, then a simulation, each with its own strip", fresh(function()
    NS.ToggleTestMode()
    NS.MainWindow.Open("history")
    assertEqual(NS.Window.Mode(), "test")
    assertTrue(HT.Export())
    local shown = exportStrips()
    assertTrue(shown("test"))
    assertFalse(shown("sim"))
    -- a simulation wins, as on the window's own strips
    local real = NS.Sim.IsActive
    NS.Sim.IsActive = function() return true end
    local ok, err = pcall(function()
        assertEqual(NS.Window.Mode(), "sim")
        NS.Window.RefreshStrips()
        assertTrue(shown("sim"), "the sim strip")
        assertFalse(shown("test"), "in the test strip's place")
    end)
    NS.Sim.IsActive = real
    if not ok then error(err, 0) end
    NS.Window.RefreshStrips()
    assertTrue(shown("test"))
    -- W.Render paints nothing while the Better Who window is closed, yet the strip still follows
    local render = NS.Window.Render
    NS.Window.Render = function() end
    NS.ToggleTestMode()
    NS.Window.Render = render
    assertFalse(shown("test"))
    -- a dialog closed over a change reads the mode at its next open
    NS.ExportWindow():Hide()
    NS.ToggleTestMode()
    assertTrue(HT.Export())
    assertTrue(shown("test"), "reopened in test mode")
    NS.ToggleTestMode()
    NS.ExportWindow():Hide()
end))

-- What the open export dialog's Current view writes for `tab` ("history" or "insights").
local function currentView(tab)
    if tab == "insights" then
        assertTrue(NS.InsightsTab.Export())
    else
        assertTrue(HT.Export())
    end
    return NS.ExportWindow():Export("currentView", "tsv")
end

for _, tab in ipairs({ "history", "insights" }) do
    test("export marker: the rows are the ones the strip speaks of, though " .. tab .. " is not on show", fresh(function()
        -- red under: ExportView handing over the rows in hand of another world (state.world)
        local win = NS.ExportWindow()
        NS.MainWindow.Open(tab)
        local real = currentView(tab)
        local shown = exportStrips()
        -- both ways, with the window on another tab, so nothing repaints this one
        NS.MainWindow.Open("search")
        NS.ToggleTestMode()
        assertTrue(shown("test"), "the strip says samples")
        local sample = win:Export("currentView", "tsv")
        assertTrue(sample ~= real, "samples under the samples strip")
        NS.MainWindow.Open(tab)
        NS.MainWindow.Open("search")
        NS.ToggleTestMode()
        assertFalse(shown("test"), "no strip")
        assertEqual(win:Export("currentView", "tsv"), real, "the player's own rows with no strip")
        win:Hide()

        -- the same with the window closed under test mode, which opened it
        NS.Window.Hide()
        NS.ToggleTestMode()
        NS.MainWindow.Open(tab)
        currentView(tab)
        NS.ToggleTestMode()
        assertFalse(NS.Window.IsShown(), "precondition: test mode closed the window it opened")
        assertFalse(shown("test"), "no strip")
        assertEqual(win:Export("currentView", "tsv"), real, "the player's own rows, window closed")
        win:Hide()

        -- and after a simulation
        NS.MainWindow.Open("search")
        assertTrue(NS.Sim:Start({ scenario = "who" }), "a simulation runs")
        NS.MainWindow.Open(tab)
        currentView(tab)
        assertTrue(shown("sim"), "the sim strip")
        NS.MainWindow.Open("search")
        NS.Sim:Stop()
        NS.Sim:HidePanel()
        assertFalse(shown("sim"), "no strip")
        assertEqual(win:Export("currentView", "tsv"), real, "the player's own rows after a simulation")
        win:Hide()
    end))
end

test("export marker: a build that test mode or a simulation cuts across is refused, not mixed", fresh(function()
    -- red under: a stepped provider going on with the parts it read in the other world
    local saved = Store.CHUNK_PEOPLE
    Store.CHUNK_PEOPLE = 1
    local ok, err = pcall(function()
        for name, view in pairs({ history = HT.ExportView(), insights = NS.InsightsTab.ExportView() }) do
            for _, ds in ipairs(view.datasets) do
                NS.ToggleTestMode()   -- the figures in hand are the other world's, so the export reads its own
                local st = {}
                assertFalse(ds.prepare(1000, st), name .. " " .. ds.key .. ": a step at a time")
                NS.ToggleTestMode()
                local done, data, why = ds.prepare(1000, st)
                assertTrue(done, name .. " " .. ds.key .. ": it ends")
                assertEqual(data, false, name .. " " .. ds.key .. ": with no rows")
                assertEqual(why, "The rows changed while this export was being made. Export again.")
            end
        end
    end)
    Store.CHUNK_PEOPLE = saved
    if not ok then error(err, 0) end
end))

test("history: the level-up mark is read before the filters", fresh(function()
    local rows = gather(with{ source = "nameplate" })
    assertEqual(#rows, 1)
    assertTrue(rows[1].up == true, "the 59 to 60 step is marked though the 59 sighting is filtered out")
    local all = gather(HV.Stock())
    assertEqual(all[1].up, nil, "Stabbz's newest is no step: he was 60 before")
    assertEqual(all[2].up, true, "Adeline's 60 after 58")
end))

test("history: the sort turns round and keeps blanks last", fresh(function()
    HT.Set("sort", "level")
    NS.MainWindow.Open("history")
    assertEqual(HV.View("history").desc, false)
    local first = HT.Items()[1].row
    assertEqual(first.name, "Pom", "level ascending")
    HT.Set("sort", "level")
    assertEqual(HT.Items()[1].row.level, 60, "the same column turned round")
    record("Nomad", { t = NOW - 5, guild = "" })
    HT.Reload()
    HT.Set("sort", "guild", false)
    local items = HT.Items()
    assertEqual(items[#items].row.guild, "", "a blank guild sorts last")
    assertEqual(items[1].row.guild, "RUNT")
end))

-- ── the columns and the rows ─────────────────────────────────────────────────────────────────────

test("history_old_sort_opens: a saved view sorted by a column that is gone opens on the one that took it in",
    fresh(function()
        for old, want in pairs({ date = "when", time = "when", subzone = "zone", nonsense = "when" }) do
            NS.db.profile.savedViews = { history = { groupBy = "player", sort = old, desc = false, class = "ROGUE" } }
            HV.ForgetLive()
            NS.MainWindow.Open("history")
            local v = HV.View("history")
            assertEqual(v.sort, want, old)
            assertEqual(v.desc, old == "nonsense", old .. " keeps its direction")
            assertEqual(v.class, "ROGUE", "and its filters")
            assertEqual(v.groupBy, "none", "grouped by player opens ungrouped: a player is one row")
            assertTrue(#HT.Items() > 0, "the rows show")
            assertTrue(NS.Window.Frame().panes.history.columns[want].arrow:IsShown(), "the column wears the arrow")
        end
    end))

test("history_columns: one time column, the sub-zone is in Zone, every head says what it is", fresh(function()
    NS.MainWindow.Open("history")
    local pane, heads = NS.Window.Frame().panes.history, {}
    for i, c in ipairs(HT.COLUMNS) do
        heads[i] = c.label
        assertTrue(NS.Tip.Read(pane.columns[c.key]) ~= nil, c.key .. " has a tooltip")
    end
    assertEqual(table.concat(heads, ","), "Last seen,Player,Lvl,Race,Class,Guild,Zone,Rating,Seen,Info,Source,Seen by")
    assertEqual(HT.ROW_H, 22)
    pane.columns.when:__fire("OnClick", "LeftButton")
    assertEqual(HT.Items()[1].row.name, "Pom", "Last seen turned round: the longest ago first")
end))

test("history_wide_columns: Source and Seen by join when there is room, and the tooltip says them either way",
    fresh(function()
        HT.Set("source", "nameplate")
        NS.MainWindow.Open("history")
        local pane = NS.Window.Frame().panes.history
        sized(pane, 818)
        local row = pane.list.rows[1]
        assertFalse(pane.columns.source:IsShown())
        assertFalse(pane.columns.by:IsShown())
        assertFalse(row.cells.source:IsShown())
        assertTrue(row.cells.seen:IsShown())
        assertEqual(row.cells.seen:GetText(), "4×")
        local text = NS.Tip.Read(row)
        assertTrue(text:find("Source: Nameplate\nSeen by: Ka0smage", 1, true) ~= nil, text)
        sized(pane, 1300)
        assertTrue(pane.columns.source:IsShown())
        assertTrue(row.cells.source:IsShown() and row.cells.by:IsShown())
        assertEqual(row.cells.source:GetText(), "Nameplate")
        assertEqual(NS.Tip.Read(row), text, "the same tooltip")
    end))

test("history_column_layout: the columns fill any width with no gap larger than another", function()
    for _, w in ipairs({ 340, 500, 818, 1000, 1300, 2200 }) do
        local at = HT.ColumnLayout(w)
        local x, n = 4, 0
        for _, c in ipairs(HT.COLUMNS) do
            local a = at[c.key]
            if a then
                assertEqual(a.x, x, c.key .. " at " .. w)
                x, n = a.x + a.w + 4, n + 1
            end
        end
        assertTrue(x <= w and x > w - n - 1, ("%d px of %d used"):format(x, w))
    end
    -- red under: a wide list that still cuts the sub-zone Rating took the room of
    local least, more = HT.ColumnLayout(820), HT.ColumnLayout(890)
    assertTrue(more.zone.w >= 182 and more.zone.w > least.zone.w + 50, "Zone first: " .. more.zone.w)
    assertTrue(more.guild.w <= least.guild.w + 4, "before the others")
    local wide, wider = HT.ColumnLayout(1300), HT.ColumnLayout(2600)
    assertTrue(wide.by ~= nil and HT.ColumnLayout(818).by == nil)
    local r1, r2 = wide.zone.w / wide.race.w, wider.zone.w / wider.race.w
    assertTrue(math.abs(r1 - r2) < 0.1, "every column stretches alike")
end)

test("history_info: an eye for an inspected player, what is known in the tooltip, and none left on a pooled row",
    fresh(function()
        inspectOf("Pom", NOW - 2 * D, { trees = { { name = "Fire", points = 11 } }, pvp = { honor = 3 } })
        HT.Reload()
        NS.MainWindow.Open("history")
        local pane = NS.Window.Frame().panes.history
        sized(pane, 900)
        local rows = pane.list.rows
        assertEqual(rows[3].item.row.name, "Pom")
        assertTrue(rows[3].eye:IsShown(), "Pom was inspected")
        assertFalse(rows[1].eye:IsShown(), "Stabbz was not inspected")
        local want = "Inspected: " .. os.date("%d %b %Y", NOW - 2 * D) .. "\nGear, item level 62\nTalents, PvP"
        local text = NS.Tip.Read(rows[3])
        assertTrue(text:find(want .. "\n", 1, true) ~= nil, text)
        assertEqual(NS.Tip.Read(rows[1]):find("Inspected", 1, true), nil)
        Store.Person(Store.Key("Pom", "Realm")).stats = { t = NOW, p = "" }
        text = NS.Tip.Read(rows[3])
        assertTrue(text:find("Talents, PvP, statistics", 1, true) ~= nil, text)
        -- red under: what is known on the date's own line, or beside it with no mark
        assertEqual(tipLines.at(tipLines(M, rows[3]), "Gear, item level")[1], "    • Gear, item level 62")
        HT.Set("sort", "info")   -- Pom first: every row shows someone else
        assertTrue(rows[1].eye:IsShown(), "the eye went with Pom")
        assertFalse(rows[3].eye:IsShown())
        HT.Set("groupBy", "guild")
        assertEqual(rows[1].item.kind, "group")
        assertFalse(rows[1].eye:IsShown(), "a group head has none")
        assertFalse(rows[1].cells.seen:IsShown())
    end))

test("history_picked_row: the picked player's row is marked, a group head on the same pooled row is not", fresh(function()
    NS.MainWindow.Open("history")
    local pane = NS.Window.Frame().panes.history
    sized(pane, 900)
    local rows = pane.list.rows
    rows[1]:__fire("OnClick", "LeftButton")
    assertEqual(NS.MainWindow.CardKey(), Store.Key("Stabbz", "Realm"))
    NS.Window.Render()
    assertTrue(rows[1].pickMark ~= nil and rows[1].pickMark:IsShown(), "picked")
    assertTrue(rows[2].pickMark == nil or not rows[2].pickMark:IsShown())
    HT.Set("groupBy", "guild")
    assertEqual(rows[1].item.kind, "group")
    assertFalse(rows[1].pickMark:IsShown(), "the head")
    assertFalse(rows[1].pickGround:IsShown())
    assertTrue(rows[2].item.row.name == "Stabbz" and rows[2].pickMark:IsShown(), "the mark went with the player")
    rows[2].hot = true
    HT.Set("sort", "player")   -- Adeline takes that row
    assertEqual(rows[2].item.row.name, "Adeline")
    assertFalse(rows[2].pickMark:IsShown())
    NS.MainWindow.ClearCard()
end))

test("history_widths: at the default window size nothing common is cut", function()
    -- the list pane at that width (the redesign's opening and least width), less the scroll bar
    local K, V = NS.Constants.WINDOW, NS.Widgets.VIRTUAL_LIST
    local list = NS.SplitPane.Widths(K.WIDTH - 2 * K.INSET)
    local real = M.RegionalUniqueNamesEnabled
    M.RegionalUniqueNamesEnabled = function() return T.forever end   -- as each client answers
    local at = HT.ColumnLayout(list - V.BAR_W - V.BAR_GAP)
    M.RegionalUniqueNamesEnabled = real
    -- the longest words each column commonly holds, at 6 px a letter in the 10 px row font. Zone gave its room
    -- to Rating (BetterWho#6): it holds a zone's name, and the row's tooltip the place in it
    local common = { when = "26 Dec 03:22", player = "Abcdefghijkl", race = "Dark Iron Dwarf",
        class = "Demon Hunter", guild = "Copper Lanterns Guild", zone = "Redridge Mountains",
        seen = "123×" }
    if T.forever then   -- "First Surname" (forever-quirks-§4), and the classic races and classes
        common.player = "Samplehunter Mockstride"
        common.race, common.class = "Night Elf", "Warrior"
    end
    for key, words in pairs(common) do
        local letters = #words:gsub("[\128-\191]", "")   -- the dot is one letter, not two bytes
        local w = at[key].w - (key == "seen" and 12 or 0)   -- a number ends at the sort arrow's room
        assertTrue(w >= letters * 6, ("%s: %d px for %d letters"):format(key, w, letters))
    end
    assertTrue(at.rating.w >= 5 * HT.STAR, "five stars")
    for _, p in ipairs(NS.TestData.People()) do
        local name = T.forever and p.fullName or p.name
        assertTrue(at.player.w >= #name * 6, "test mode's " .. name)
    end
end)

test("history_row_paint: names in class colors, the sub-zone muted, every cell in full in the tooltip", fresh(function()
    local real = M.RAID_CLASS_COLORS
    M.RAID_CLASS_COLORS = { ROGUE = { r = 1, g = 0.96, b = 0.41 }, DRUID = { r = 1, g = 0.49, b = 0.04 } }
    local ok, err = pcall(function()
        Store.SetCharClass(MAGE, "DRUID")
        HT.Set("source", "nameplate")   -- one row: Stabbz at Flame Crest, a level up
        NS.MainWindow.Open("history")
        local pane = NS.Window.Frame().panes.history
        sized(pane, 1300)
        local function rgb(r, g, b) return ("%.2f %.2f %.2f"):format(r, g, b) end
        local row = pane.list.rows[1]
        local c = row.cells
        assertEqual(c.when:GetText(), os.date("%d %b %H:%M", NOW - 3 * D))
        assertEqual(rgb(c.player:GetTextColor()), "1.00 0.96 0.41", "the player in class color")
        assertEqual(rgb(c.by:GetTextColor()), "1.00 0.49 0.04", "Seen by in the character's class color")
        local mr, mg, mb = NS.Skin.Color("text.muted")
        assertEqual(c.zone:GetText(), "Burning Steppes" .. NS.FilterBar.Tint(" · Flame Crest", mr, mg, mb))
        assertEqual(c.subzone, nil, "no column of its own")

        local text, title = NS.Tip.Read(row)
        assertTrue(title:find("Stabbz", 1, true) ~= nil, title)
        assertTrue(text:find("Last seen: " .. os.date("%d %b %Y, %H:%M", NOW - 3 * D), 1, true) ~= nil, "the full date: " .. text)
        assertTrue(text:find("Leveled up", 1, true) ~= nil, "the up mark in words")
        local lines = tipLines(M, row)
        -- red under: the lines as one text in one color
        assertEqual(tipLines.at(lines, "Leveled up").token, "sem.good")
        assertEqual(tipLines.at(lines, "Last seen:")[1]:sub(1, 10), tipLines.code(NS, "gtip.title"), "a gold label")
        assertEqual(lines[#lines - 1], " ", "what a click does stands apart")
        assertEqual(lines[#lines].token, "gtip.muted")
        sized(pane, 818)
        lines = tipLines(M, pane.list.rows[1])
        assertEqual(tipLines.at(lines, "Source:").token, "sem.info")
        assertEqual(rgb(unpack(tipLines.at(lines, "Seen by:").color)), "1.00 0.49 0.04", "Seen by in the character's class color")
        sized(pane, 1300)
        assertTrue(text:find("Zone: Burning Steppes · Flame Crest", 1, true) ~= nil, text)

        Store.SetCharClass(MAGE, "WARLOCK")   -- a class with no color here
        NS.Window.Render()
        assertEqual(rgb(c.by:GetTextColor()), rgb(NS.Skin.Color("text.body")), "a pooled row drops the last color")

        HT.Set("groupBy", "zone")
        assertTrue(pane.list.rows[1].item.kind == "group")
        assertTrue(NS.Tip.Read(pane.list.rows[1]):find("fold", 1, true) ~= nil, "a group head says it folds")
    end)
    M.RAID_CLASS_COLORS = real
    if not ok then error(err, 0) end
end))

test("history: the row menu opens the card, whispers, deletes a sighting and forgets", fresh(function()
    NS.MainWindow.Open("history")
    local row = HT.Items()[1].row
    local menu = HT.RowMenu(row)
    local labels = {}
    for _, m in ipairs(menu) do labels[#labels + 1] = m.label or "-" end
    assertEqual(table.concat(labels, ","), "Open card,Whisper,-,Delete the sighting of "
        .. os.date("%d %b %H:%M", NOW - H) .. ",Always keep,Forget player")

    menu[1].onClick()
    assertEqual(NS.MainWindow.CardKey(), row.key, "Open card")

    local told
    local realTell = NS.Compat.SendTell
    NS.Compat.SendTell = function(name) told = name return true end
    menu[2].onClick()
    NS.Compat.SendTell = realTell
    assertEqual(told, NS.CardData.ChatName(row.key), "Whisper opens a whisper to the person")

    menu[4].onClick()
    assertEqual(HT.Result().total, 6, "Delete sighting removes one and reads the rows again")
    assertTrue(Store.Person(row.key) ~= nil, "the person stays")
    assertEqual(row.name, "Stabbz", "the newest row is Stabbz's")
    assertEqual(HT.Items()[2].row.t, NOW - 2 * D, "still listed, at his next newest")

    local before = #M.__popups
    menu[5].onClick()
    assertTrue(Store.IsKept(row.key), "Always keep marks them")
    assertTrue(HT.RowMenu(row)[5].label:find("|T", 1, true) ~= nil, "and the menu ticks it")
    HT.RowMenu(row)[5].onClick()
    assertFalse(Store.IsKept(row.key), "a second click takes it off")
    menu[6].onClick()
    assertEqual(M.__popups[before + 1], "BETTERWHO_FORGET", "Forget player asks first")
    NS.MainWindow.ClearCard()
end))

test("history: the footer says shown of total, players, the database size and the retention", fresh(function()
    NS.MainWindow.Open("history")
    local foot = NS.Window.Frame().foot
    assertEqual(foot.left:GetText(), "3 players · 7 sightings")
    local right = foot.right:GetText()
    assertTrue(right:find("^Database ~%d+ KB · kept 90 days$") ~= nil, right)
    HT.Set("source", "nameplate")
    assertEqual(foot.left:GetText(), "Showing 1 of 3 players · 1 sighting", "a filter on")
    assertEqual(HV.CountText(3683, 4441), "3,683 players · 4,441 sightings")
    assertEqual(HV.CountText(1, 1), "1 player · 1 sighting")
    assertEqual(HT.Thousands(48210), "48,210")
    assertEqual(HT.Thousands(150000), "150,000")
    assertEqual(HT.Thousands(999), "999")
    NS.MainWindow.Open("search")
    assertEqual(foot.right:GetText(), "", "another tab clears the right line")
end))

test("history: a store change is read again on show, at most once every RELOAD_S", fresh(function()
    NS.MainWindow.Open("history")
    assertEqual(HT.Result().total, 7)
    -- other suites' timers (the after-login prune among them) are not this case's to run, and the
    -- clock runs ahead of every re-read an earlier case timed
    for i = #M.__timers, 1, -1 do M.__timers[i] = nil end
    -- a clock that stands still: HT.Interval() is RELOAD_SCALE times as long as the last read took, so a
    -- second ticking over inside HT.Reload (a loaded machine) timed the re-read at 3 s, not RELOAD_S
    local realTime, started, offset = M.time, M.time(), 60
    M.time = function(t) if t then return realTime(t) end return started + offset end
    local function rereads()
        local n = 0
        for _, t in ipairs(M.__timers) do if t.delay == HT.RELOAD_S then n = n + 1 end end
        return n
    end
    local ok, err = pcall(function()
        HT.Reload()
        record("Newbie", { t = NOW - 5 })
        NS.Window.Render()
        assertEqual(HT.Result().total, 7, "not read again inside the interval")
        assertEqual(rereads(), 1, "one re-read is timed")
        record("Oldie", { t = NOW - 7 })
        assertEqual(rereads(), 1, "and only one")
        offset = offset + HT.RELOAD_S
        M.__fireTimers()
    end)
    M.time = realTime
    if not ok then error(err, 0) end
    assertEqual(HT.Result().total, 9, "read again once the interval passed")
end))

test("history_reread_interval_scales: a slow read waits longer before the next stale re-read", fresh(function()
    -- red under: a stale re-read RELOAD_S after a read that took far longer (BW-PERF: at 150,000
    -- sightings a read is seconds of 4 ms frames, re-run every 2 s in a busy city)
    NS.MainWindow.Open("history")
    for i = #M.__timers, 1, -1 do M.__timers[i] = nil end
    local realTime, started, offset = M.time, M.time(), 120
    M.time = function(t) if t then return realTime(t) end return started + offset end
    local realPeople = Store.CHUNK_PEOPLE
    Store.CHUNK_PEOPLE = 1
    local delays = {}
    local ok, err = pcall(function()
        HT.Reload()
        -- three people, a step each: the read takes 5 s of the mocked clock
        for _ = 1, 20 do
            if not HT.Loading() then break end
            offset = offset + 5
            M.__fireTimers()
        end
        assertTrue(not HT.Loading(), "the read landed")
        assertTrue(HT.Interval() >= HT.RELOAD_SCALE * 5, "the interval follows the read: " .. HT.Interval())
        for i = #M.__timers, 1, -1 do M.__timers[i] = nil end
        record("Newbie", { t = NOW - 5 })
        for _, t in ipairs(M.__timers) do delays[#delays + 1] = t.delay end
        NS.Window.Render()
        assertEqual(HT.Result().total, 7, "not read again inside the stretched interval")
    end)
    Store.CHUNK_PEOPLE = realPeople
    M.time = realTime
    if not ok then error(err, 0) end
    assertEqual(#delays, 1, "one re-read is timed")
    assertTrue(delays[1] >= HT.RELOAD_SCALE * 5, "timed at the stretched interval, got " .. tostring(delays[1]))
end))

test("history: a large store is gathered a step at a time", fresh(function()
    local realPeople = Store.CHUNK_PEOPLE
    Store.CHUNK_PEOPLE = 1
    local ok, err = pcall(function()
        HT.Reload()
        assertTrue(HT.Loading(), "three people take three steps")
        assertEqual(HT.Result().total, 7, "the rows on show stay until the gather lands")
        for _ = 1, 20 do if not HT.Loading() then break end M.__fireTimers() end
        assertFalse(HT.Loading())
    end)
    Store.CHUNK_PEOPLE = realPeople
    if not ok then error(err, 0) end
end))

test("store: Walker steps through every sighting; DeleteSighting drops one", fresh(function()
    local w, n, done = Store.Walker(nil), 0, false
    local realPeople = Store.CHUNK_PEOPLE
    Store.CHUNK_PEOPLE = 1
    for _ = 1, 10 do
        local chunk
        chunk, done = w.Step(1000)
        n = n + #chunk
        if done then break end
    end
    Store.CHUNK_PEOPLE = realPeople
    assertTrue(done)
    assertEqual(n, 7)
    local key = Store.Key("Pom", "Realm")
    assertFalse(Store.DeleteSighting(key, NOW), "no sighting at that time")
    assertTrue(Store.DeleteSighting(key, NOW - 40 * D))
    assertEqual(Store.Sightings(key)(), nil, "Pom has no sighting left")
    assertTrue(Store.Person(key) ~= nil, "and keeps the summary")
end))

-- ── the stepped order, groups and size (BW-VFY-M5) ───────────────────────────────────────────────

-- The order HV.Order promises, written out plainly: the column (lower case, a blank last either way),
-- ties newest first, then by key.
local function refBefore(col, desc)
    local function val(r)
        if col == "when" then return r.t end
        if col == "player" then return r.name and r.name:lower() end
        if col == "by" then return r.by and HV.CharName(r.by):lower() end
        if col == "source" then return r.source and HV.SOURCE_LABEL[r.source] end
        local v = r[col]
        if v == nil or v == "" then return nil end
        return type(v) == "string" and v:lower() or v
    end
    return function(a, b)
        local va, vb = val(a), val(b)
        if va ~= vb then
            if va == nil or vb == nil then return vb == nil end
            if desc then return va > vb end
            return va < vb
        end
        if a.t ~= b.t then return (a.t or 0) > (b.t or 0) end
        return (a.key or "") < (b.key or "")
    end
end

-- 300 made-up rows with repeats and blanks in every column.
local function madeRows()
    local rows, zones, guilds = {}, { "Orgrimmar", "Durotar", "", nil, "Barrens" }, { "RUNT", "", "Alpha", nil }
    for i = 1, 300 do
        rows[i] = { t = NOW - (i * 7919) % 50 * 60, key = ("P%03d-Realm"):format(i % 97), name = ("P%03d"):format(i % 97),
            level = (i % 5 == 0) and nil or (i * 13) % 60 + 1, zone = zones[i % 5 + 1], guild = guilds[i % 4 + 1],
            subzone = (i % 3 == 0) and "Valley" or nil, source = HV.SOURCES[i % 6 + 1], by = (i % 2 == 0) and MAGE or BANK,
            race = (i % 7 == 0) and "Orc" or "Troll", class = (i % 2 == 0) and "MAGE" or "ROGUE",
            seen = i % 23 + 1, info = (i % 4 == 0) and NOW - i % 9 or nil }
    end
    return rows
end

test("history: NewOrder sorts a step at a time, in the order HV.Order promises", function()
    -- red under: no stepped order (one table.sort in one frame)
    local realOps = HV.STEP_OPS
    HV.STEP_OPS = 40
    local ok, err = pcall(function()
        for _, col in ipairs(HV.SORTS) do
            for _, desc in ipairs({ false, true }) do
                local rows = madeRows()
                local want, held = {}, {}
                for i, r in ipairs(rows) do want[i], held[i] = r, r end
                table.sort(want, refBefore(col, desc))
                local job, steps = HV.NewOrder(rows, { sort = col, desc = desc }), 0
                repeat steps = steps + 1 until job.Step(1000) or steps > 10000
                local got = job.Result()
                assertTrue(steps > 10, col .. ": " .. steps .. " steps")
                assertEqual(#got, #want)
                for i = 1, #want do
                    if got[i] ~= want[i] then error(("%s %s: row %d out of order"):format(col, tostring(desc), i)) end
                end
                for i = 1, #held do
                    if rows[i] ~= held[i] then error(col .. ": the rows in hand were moved") end
                end
            end
        end
    end)
    HV.STEP_OPS = realOps
    if not ok then error(err, 0) end
end)

test("history: NewItems groups a step at a time, the same items HV.Items answers", function()
    local realOps = HV.STEP_OPS
    local ok, err = pcall(function()
        local rows = HV.Order(madeRows(), HV.Stock())
        for _, g in ipairs(HV.GROUPS) do
            local view = { groupBy = g, sort = "when", desc = true }
            local want = HV.Items(rows, view, { Orgrimmar = true, RUNT = true })
            HV.STEP_OPS = 40
            local job, steps = HV.NewItems(rows, view, { Orgrimmar = true, RUNT = true }), 0
            repeat steps = steps + 1 until job.Step(1000) or steps > 10000
            HV.STEP_OPS = realOps
            local got = job.Result()
            assertTrue(steps > 3, g .. ": " .. steps .. " steps")
            assertEqual(#got, #want, g)
            for i = 1, #want do
                local a, b = got[i], want[i]
                if a.kind ~= b.kind or a.row ~= b.row or a.label ~= b.label or a.collapsed ~= b.collapsed then
                    error(("%s: item %d differs"):format(g, i))
                end
            end
        end
    end)
    HV.STEP_OPS = realOps
    if not ok then error(err, 0) end
end)

test("store: StatsWalker sizes the store a step at a time, as Stats does", fresh(function()
    local realPeople = Store.CHUNK_PEOPLE
    Store.CHUNK_PEOPLE = 1
    local ok, err = pcall(function()
        local w, steps = Store.StatsWalker(), 0
        repeat steps = steps + 1 until w.Step(1000) or steps > 100
        assertTrue(steps >= 3, "three people take three steps or more: " .. steps)
        local got, want = w.Result(), Store.Stats()
        assertEqual(got.people, want.people)
        assertEqual(got.sightings, want.sightings)
        assertEqual(got.bytes, want.bytes)
        assertEqual(got.sightings, 7)
    end)
    Store.CHUNK_PEOPLE = realPeople
    if not ok then error(err, 0) end
end))

-- Run `fn` with the one-frame reads refused: HV.Order, HV.Items and Store.Stats each raise.
local function refusingOneFrameReads(fn)
    local realOrder, realItems, realStats, realOps, realPeople = HV.Order, HV.Items, Store.Stats, HV.STEP_OPS,
        Store.CHUNK_PEOPLE
    HV.Order = function() error("HV.Order sorts every row in one frame", 2) end
    HV.Items = function() error("HV.Items groups every row in one frame", 2) end
    Store.Stats = function() error("Store.Stats walks the whole store in one frame", 2) end
    HV.STEP_OPS, Store.CHUNK_PEOPLE = 2, 1
    local ok, err = pcall(fn)
    HV.Order, HV.Items, Store.Stats, HV.STEP_OPS, Store.CHUNK_PEOPLE = realOrder, realItems, realStats, realOps,
        realPeople
    if not ok then error(err, 0) end
end

local function settle()
    local n = 0
    while HT.Loading() and n < 1000 do M.__fireTimers() n = n + 1 end
    assertFalse(HT.Loading(), "settled")
    return n
end

test("history: a re-read lands in steps: no frame sorts, groups or sizes the whole store", fresh(function()
    HT.Set("groupBy", "guild")
    local want = HV.Items(gather(HV.Stock()), with{ groupBy = "guild" })
    -- red under: landed() calling HV.Order and Store.Stats in the frame the gather ends
    refusingOneFrameReads(function()
        HT.Reload()
        assertTrue(HT.Loading(), "in flight")
        assertTrue(settle() > 3, "the order, the groups and the size took steps of their own")
    end)
    local got = HT.Items()
    assertEqual(#got, #want)
    for i = 1, #want do
        assertEqual(got[i].label, want[i].label, "item " .. i)
        assertTrue(got[i].row == nil or got[i].row.t == want[i].row.t, "item " .. i)
    end
    local _, right = HT.FooterText()
    assertTrue(right:find("^Database ~%d+ KB") ~= nil, right)
end))

test("history: a sort or a fold re-orders in steps; the rows on show stay until it lands", fresh(function()
    NS.MainWindow.Open("history")
    local first = HT.Items()[1].row
    refusingOneFrameReads(function()
        HT.Set("sort", "level")   -- ascending: Pom (20) first
        assertTrue(HT.Loading(), "the re-order is in flight")
        assertTrue(HT.Items()[1].row == first, "the rows on show stay")
        settle()
        assertEqual(HT.Items()[1].row.name, "Pom", "landed: level ascending")
        HT.Set("groupBy", "guild")
        settle()
        local n = #HT.Items()
        HT.ToggleGroup("RUNT")
        settle()
        assertEqual(#HT.Items(), n - 2, "the fold landed")
    end)
end))

test("history: All data's export sorts a step at a time", fresh(function()
    refusingOneFrameReads(function()
        local view, st, calls = HT.ExportView(), {}, 0
        local done, all
        repeat
            calls = calls + 1
            done, all = view.datasets[1].prepare(1000, st)
        until done or calls > 1000
        assertTrue(done)
        assertTrue(calls > 3, "steps: " .. calls)
        assertEqual(#all.rows, 3)
        assertEqual(all.rows[1].name, "Stabbz", "newest first")
    end)
end))
