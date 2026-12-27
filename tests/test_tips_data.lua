-- tests/test_tips_data.lua: whatever a view shows says what it is when it is pointed at, cut off or not (feedback round 6):
-- each value, column head, footer line and menu row. A case a view, over test mode's people in an instance of its own.
-- tests/test_tips.lua walks the controls; this suite reads what the tooltips say.
local T = _G.BW_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

-- An addon in test mode whose frames have a size, so its lists draw rows.
local function world()
    local NS, m = T.enableAddon({ mock = function(m)
        local create = m.CreateFrame
        m.CreateFrame = function(...)
            local f = create(...)
            f:__setGeom(900, 400)
            return f
        end
    end })
    NS.ToggleTestMode()
    return NS, m
end

local function has(text, words, what)
    assertTrue(type(text) == "string" and text:find(words, 1, true) ~= nil,
        what .. " does not say \"" .. words .. "\": " .. tostring(text))
end

-- `rows` = { name, frame, words to find ..., title = words|nil }: each hover has every one of its words.
local function says(NS, rows)
    for _, r in ipairs(rows) do
        local text, title = NS.Tip.Read(r[2])
        for i = 3, #r do has(text, r[i], r[1]) end
        if r.title then has(title, r.title, r[1] .. "'s title") end
    end
end

-- What the menu's own hover over the row `opt` shows.
local function menuWords(m, opt)
    if type(opt.tooltip) ~= "function" then return opt.tooltip end
    local tip, row = { lines = {} }, m.CreateFrame("Button")
    function tip:SetOwner(o) self.owner = o end
    function tip:IsOwned(o) return self.owner == o end
    function tip:AddLine(s) self.lines[#self.lines + 1] = s end
    function tip.IsShown() return true end
    m.GameTooltip = setmetatable(tip, { __index = function() return function() end end })
    m.LibStub("LibKa0s-Widgets-1.0").__rowTip(row, opt, { text = { 1, 1, 1 } })
    return table.concat(tip.lines, "\n")
end

-- The words of every row of `rows` a click acts on, by label, those of its submenus as "menu/label"; `bare` gets
-- the ones with none.
local function menuTips(m, rows, bare, out, under)
    out, under = out or {}, under or ""
    for _, r in ipairs(rows) do
        if r.submenu then
            menuTips(m, r.submenu, bare, out, under .. r.label .. "/")
        elseif not r.divider then
            local words = menuWords(m, r)
            if not (words and words:find("%S")) then bare[#bare + 1] = under .. r.label end
            out[under .. r.label] = words
        end
    end
    return out
end

local function openMenu(NS, button)
    local rows
    NS.ContextMenu = function(_, r) rows = r end
    button:__fire("OnClick", "LeftButton")
    return rows
end

test("tips_menus: every menu row a click acts on says what it does", function()
    local NS, m = world()
    local mage, bare, tips = NS.Compat.ClassName("MAGE"), {}, {}
    local function take(name, rows) tips[name] = menuTips(m, rows, bare) end
    NS.MainWindow.Open("search")
    local panes = NS.Window.Frame().panes
    NS.Saved.SetOption(NS.Saved.Create("Pinned one", "c-Mage").id, "pin", true)
    take("group", openMenu(NS, panes.search.groupButton))
    NS.SearchTab.SetFilter("class", "MAGE")
    take("filter", openMenu(NS, panes.search.filterButton))
    NS.MainWindow.Open("history")
    local hist = panes.history
    take("history group", openMenu(NS, hist.groupButton))
    take("date", openMenu(NS, hist.dateButton))
    for _, dim in ipairs(NS.FilterBar.DIMS) do take(dim, openMenu(NS, hist.dims[dim])) end
    take("row", NS.HistoryTab.RowMenu(hist.items[1].row))
    NS.MainWindow.Open("guilds")
    take("seen in guilds", openMenu(NS, panes.guilds.listView.seenButton))
    NS.GuildsTab.Select("")
    local r = panes.guilds.recruitView
    for _, key in ipairs({ "level", "class", "seen", "contacted" }) do take("recruit " .. key, openMenu(NS, r[key])) end
    take("builder class", NS.SearchBuilder.ClassRows())
    take("builder race", NS.SearchBuilder.RaceRows())
    -- red under: a menu row with no tooltip, or one only while it is grayed out
    assertEqual(table.concat(bare, ", "), "", "menu rows with no tooltip")
    for _, want in ipairs({
        { "group", "Guild", "Put people of the same guild under one heading." },
        { "group", "None", "List the people with no headings." },
        { "filter", "Pinned one", "Runs this search now." },
        { "filter", "Save this search", "Keep this search to run again." },
        { "filter", "Clear filters", "Take every filter off and show all the results again." },
        { "filter", "Class/" .. mage, "Show only " .. mage .. " players." },
        { "filter", "Class/Any", "Take this filter off." },
        { "filter", "Guild/No guild", "Show only players without a guild." },
        { "filter", "Times seen/New to you", "Show only players you had not seen before." },
        { "filter", "Inspected/Not inspected", "Show only players you have not inspected." },
        { "history group", "Day", "Put people last seen on the same day under one heading." },
        { "date", "Last 7 days", "Show only what you saw in the last 7 days." },
        { "source", "Nameplate", "Show only players whose nameplate you saw." },
        { "class", mage, "Show only " .. mage .. " players." },
        { "seen", "5+", "Show only players you have seen 5 times or more." },
        { "rating", "3 and up", "Show only players you gave 3 stars or more." },
        { "rating", "Not rated", "Show only players you have not rated." },
        { "row", "Open card", "Show their card on the right." },
        { "row", "Forget player", "Delete everything kept about them, after asking." },
        { "seen in guilds", "Last 7 days", "Count only members you saw in the last 7 days." },
        { "recruit class", mage, "List " .. mage .. " players. Pick it again to leave them out." },
        { "recruit contacted", "Hide", "Leave out players you already whispered or invited from here." },
        { "builder class", mage, "Search only for " .. mage .. " players." },
    }) do assertEqual(tips[want[1]][want[2]], want[3], want[1] .. ", " .. want[2]) end
end)

test("tips_search_data: a result says all its row shows, and so do the bar, a group's heading and the footer", function()
    local NS = world()
    NS.MainWindow.Open("search")
    local f = NS.Window.Frame()
    local pane, row = f.panes.search, nil
    for _, r in ipairs(pane.list.rows) do
        local p = r.item and r.item.row
        if not row and p and p.guild and p.guild ~= "" and p.zone and p.race then row = r end
    end
    local p = row.item.row
    -- red under: a cell read whole only by widening the window
    says(NS, { { "a result", row, "Level: " .. p.level, "Race: " .. p.race, "Class: " .. p.class, "Guild: " .. p.guild,
        "Zone: " .. p.zone, "Seen: ", "Click to see their card.", title = p.name } })
    pane.track.share = 0.4
    says(NS, {
        { "the progress bar", pane.track, "Done: 40%" },
        { "the line over it", pane.progressLine, pane.progress:GetText(), "Done: 40%" },
        { "the footer", f.foot.left.hover, "The people this search found." },
        { "the footer's right", f.foot.right.hover, "People shown here you had not seen before this search." },
    })
    NS.SearchTab.SetGroupBy("class")
    NS.Window.Render()
    local head = pane.list.rows[1]
    assertEqual(head.item.kind, "group")
    -- red under: a heading with no tooltip, or the click hint of a person's row on it
    says(NS, { { "a heading", head, "People shown: ", title = head.item.name } })
    assertEqual(NS.Tip.Read(head):find("Click", 1, true), nil)
end)

test("tips_start_data: the saved and recent searches say all their rows show, and what the counts count", function()
    local NS = world()
    NS.MainWindow.Open("search")
    NS.SearchTab.ToStart()
    NS.Window.Render()
    local f = NS.Window.Frame()
    local start = f.panes.search.start
    local saved, recent = start.saved.list.rows[1], start.recent.list.rows[1]
    -- red under: a cut What it finds read nowhere, and a count that says nothing
    says(NS, {
        { "a saved search", saved, "What it finds: " .. NS.Saved.WhatText(saved.item), "Last run: ", "Saved as: ",
            title = saved.item.name },
        { "a recent search", recent, "Sends: " .. recent.item.text, "What it finds: ", "Last run: " },
        { "the saved count", start.saved.countText.hover, "How many searches you have saved." },
        { "the recent count", start.recent.countText.hover, "The last 10 are kept." },
        { "the footer", f.foot.left.hover, "How many searches you have saved." },
    })
    assertEqual(NS.Tip.Read(f.foot.right.hover), nil, "an empty line says nothing")
end)

test("tips_saved_data: a saved search's name, what it finds and its new players say what they are", function()
    local NS = world()
    NS.MainWindow.Open("search")
    NS.SearchTab.ToStart()
    local host, id
    for _, e in ipairs(NS.Saved.List()) do
        local d = NS.Saved.DeltaOf(e)
        if d and #d.new > 0 then id = e.id end
    end
    NS.SavedDetail.Select(id)
    host = NS.Window.Frame().details.search
    local e, row = NS.Saved.Get(id), host.list.rows[1]
    local p = NS.Store.Person(row.key)
    -- red under: a new player's row that says only what a click does
    says(NS, {
        { "the name", host.title.hover, "Edit changes it.", title = e.name },
        { "what it finds", host.sub.hover, NS.Saved.WhatText(e) },
        { "a new player", row, "Class: " .. NS.Compat.ClassName(p.class), "Click to see their card.", title = p.name },
    })
    NS.SearchBuilder.Open({ spec = "c-Mage 40-45" })
    local sends = NS.SearchBuilder.Frame().sends
    says(NS, { { "This sends", sends.hover, "as /who gets it", sends:GetText() } })
    NS.SearchBuilder.Close()
    NS.SearchBuilder.Open({ spec = "" })
    assertEqual(NS.Tip.Read(sends.hover), nil, "a form with nothing in it")
    NS.SearchBuilder.Close()
end)

test("tips_history_data: a sighting says every cell of its row, whatever the list has room for", function()
    local NS = world()
    NS.MainWindow.Open("history")
    NS.HistoryTab.Set("guild", NS.TestData.GUILDS[1])
    local f = NS.Window.Frame()
    local row
    for _, r in ipairs(f.panes.history.list.rows) do
        local s = r.item and r.item.row
        if not row and s and s.guild and s.guild ~= "" and s.zone and s.race and s.level then row = r end
    end
    local s, CELL = row.item.row, NS.HistoryView.CELL
    -- red under: only the cells that are cut or left out
    says(NS, { { "a sighting", row, "Last seen: ", "Level: " .. s.level, "Race: " .. CELL.race(s), "Class: " .. CELL.class(s),
        "Guild: " .. CELL.guild(s), "Zone: " .. s.zone, "Seen: " .. CELL.seen(s), "Source: " .. CELL.source(s),
        "Seen by: " .. CELL.by(s) },
        { "the footer", f.foot.left.hover, "The players the filters keep" },
        { "the footer's right", f.foot.right.hover, "About how much memory your history takes" } })
end)

test("tips_guilds_data: a guild, a recruit and a member say every cell, and the detail what its lines are", function()
    local NS, m = world()
    NS.MainWindow.Open("guilds")
    local f = NS.Window.Frame()
    local pane, row = f.panes.guilds, nil
    for _, r in ipairs(pane.listView.list.rows) do if r.item and not r.item.noGuild and r.item.zone then row = row or r end end
    local g = row.item
    says(NS, { { "a guild", row, "Players seen: " .. g.seen, "At the level cap: " .. g.max, "Seen in the last 7 days: " .. g.active,
        "Grouped with you: " .. g.grouped, "Usual zone: " .. g.zone, "Last seen: ", title = g.name },
        { "the footer", f.foot.left.hover, "The guilds listed" } })
    NS.GuildsTab.Select(g.guild)
    for _ = 1, 20 do if not NS.GuildsTab.Loading() then break end m.__fireTimers() end
    NS.Window.Render()
    local d = f.details.guilds
    local member, class = d.list.rows[1], d.detail.classes[1]
    says(NS, {
        { "a member", member, "Level: " .. member.item.level, "Class: ", "Last seen: ", title = member.item.name },
        { "the guild's name", d.title.hover, "The guild you picked", title = g.name },
        { "its line", d.sub.hover, "Members seen: " .. d.detail.seen, "First seen: " },
        { "the classes", d.mixText.hover, NS.Compat.ClassName(class.token) .. ": " .. class.n .. " of " .. d.detail.seen,
            title = "Class mix" },
        { "a line under it", d.kvRows.levels, d.kv.levels:GetText() },
    })
    NS.GuildsTab.Select("")
    for _ = 1, 20 do if not NS.GuildsTab.Loading() then break end m.__fireTimers() end
    NS.Window.Render()
    local recruit = pane.recruitView.list.rows[1]
    says(NS, { { "a recruit", recruit, "Level: " .. recruit.item.level, "Class: ", "Seen: ", "Last seen: ", "Where: " },
        { "the recruits' footer", f.foot.left.hover, "The players without a guild" } })
end)

test("tips_insights_data: each tile says what it counts, and so do the map's hours, days and colors", function()
    local NS = world()
    NS.MainWindow.Open("insights")
    local d = NS.InsightsTab.Drawn()
    local tips = {}
    for _, card in ipairs(d.cards) do tips[card.key] = NS.Tip.Plain(card.frame._tip) end
    for key, words in pairs({
        sightings = "Every time you saw someone",
        players = "How many different players you saw.",
        guilds = "How many different guilds",
        newThisWeek = "first saw in the last 7 days",
        inspected = "you have inspected",
        grouped = "in a group with",
        hour = "Sightings: ",
        mostSeen = "Seen: ",
    }) do has(tips[key], words, key) end   -- red under: "sightings: 239" under the tile that says so
    local none = NS.Insights.Tiles({ tiles = {} })
    has(NS.Tip.Plain(none[7].tip), "hour of the day", "the busiest hour of nothing")
    has(NS.Tip.Plain(none[8].tip), "seen the most", "the most seen of nobody")

    local said, bare = {}, {}
    for _, f in ipairs(d.ctx:Pool("heatLabels").active) do
        local shown
        d.ctx.showTip = function(_, _, tip) shown = tip end
        f:__fire("OnEnter")
        d.ctx.showTip = nil
        if shown then said[f.text:GetText()] = NS.Tip.Plain(shown) else bare[#bare + 1] = f.text:GetText() end
    end
    assertEqual(table.concat(bare, ","), "", "labels with no tooltip")
    local monday, six = 0, 0
    local cells = NS.InsightsTab.Result().heat.cells
    for h = 0, 23 do monday = monday + cells[1][h] end
    for wd = 1, 7 do six = six + cells[wd][6] end
    has(said.Mon, "Monday\nSightings: " .. monday, "a day")
    has(said["06"], "06:00 to 07:00\nSightings: " .. six, "an hour")
    has(said.Fewer, "Red is the busiest", "Fewer")
    has(said.More, "Red is the busiest", "More")
    local foot = NS.Window.Frame().foot
    says(NS, { { "the footer", foot.left.hover, "The sightings the filters keep" },
        { "the footer's right", foot.right.hover, "About how much memory your history takes" } })
end)

test("tips_windows_data: the windows over the cards say what their columns and counts are", function()
    local NS = world()
    local key
    for k in pairs(NS.TestData.Root().people) do
        if #NS.CardData.Seen(k) > 1 and #NS.CardData.Interactions(k).rows > 0 then key = key or k end
    end
    for name, heads in pairs({ Whereabouts = 5, Interactions = 4 }) do
        assertTrue(NS[name].Open(key), name)
        local f = NS[name].Frame()
        assertEqual(#f.table.head.texts, heads)
        for _, fs in ipairs(f.table.head.texts) do
            -- red under: a column head that is only its word
            local text, title = NS.Tip.Read(fs.hover)
            assertTrue(type(text) == "string", name .. ": " .. fs:GetText())
            assertEqual(title, fs:GetText())
        end
    end
    says(NS, { { "the sightings kept", NS.Whereabouts.Frame().kept.hover, "Older ones" },
        { "the count", NS.Interactions.Frame().count.hover, "listed here" } })
    NS.Whereabouts.Close()
    NS.Interactions.Close()
end)

test("tips_party_data: the party summary's figures and its people's lines say what they are", function()
    local NS = world()
    local run = NS.TestData.PartyRun()
    NS.PartySummary.Open(run)
    local f = NS.PartySummary.Frame()
    local row, F = f.list.rows[1], f.figures
    local p = NS.Store.Person(row.item.key)
    says(NS, {
        { "the place", F[1].hover, "Where your group was.", title = run.place },
        { "started", F[2].hover, "Started: ", "Ended: " },
        { "together", F[3].hover, "How long the group lasted." },
        { "players", F[4].hover, "listed below" },
        { "not rated yet", F[5].hover, "have no stars from you" },
        { "the class line", row.who.hover, "Class: " .. NS.Compat.ClassName(p.class) },
        { "the past", row.past.hover, "group with them" },
    })
    -- red under: a hint of a click on a line that takes none
    assertEqual(NS.Tip.Read(row.who.hover):find("Click", 1, true), nil)
    NS.PartySummary.Hide()
end)

test("tips_hover_text: a hover over words lets a click through and says nothing over none", function()
    local NS, m = T.NS, T.mocks
    local host = m.CreateFrame("Frame", nil, m.UIParent)
    local fs, clicks = host:CreateFontString(), nil
    local create = m.CreateFrame
    m.CreateFrame = function(...)
        local f = create(...)
        rawset(f, "SetMouseClickEnabled", function(_, on) clicks = on end)
        return f
    end
    local hover = NS.UI.HoverText(host, fs, "What it is.", "Title")
    m.CreateFrame = create
    -- red under: a row or a window that no longer takes a click on its words
    assertEqual(clicks, false)
    assertEqual(fs.hover, hover)
    fs:SetText("")
    assertEqual(NS.Tip.Read(hover), nil)
    fs:SetText("12")
    assertEqual((NS.Tip.Read(hover)), "What it is.")
end)
