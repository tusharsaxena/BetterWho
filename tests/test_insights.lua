-- tests/test_insights.lua — modules/Insights.lua, modules/Heatmap.lua and modules/InsightsTab.lua (BW-INS,
-- spec §7): the tiles, the sections (players by class and by level band, top zones, top guilds, by
-- source), the weekday by hour heatmap's buckets, and every figure following the tab's filter bar.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, HV, I, HM, IT = NS.Store, NS.HistoryView, NS.Insights, NS.Heatmap, NS.InsightsTab
local H, D = 3600, 86400
-- A fixed evening, a Thursday: 24-Dec-2026 21:30 local time. Every figure is computed at it.
local BASE = os.time({ year = 2026, month = 12, day = 24, hour = 21, min = 30, sec = 0 })

local MAGE, BANK = "Ka0smage-Realm", "Ka0sbank-Realm"

local function record(name, over)
    local s = { name = name, realm = "Realm", level = 60, guild = "RUNT", race = "Human", class = "ROGUE", sex = 2,
        zone = "Blackrock Mountain", source = "who", t = BASE - H, by = BANK }
    for k, v in pairs(over or {}) do s[k] = v end
    assert(Store.Record(s) == "new", "recorded " .. name)
end

-- Seven sightings of three people. Stabbz dings 59 to 60 on Monday evening, Adeline 58 to 60 over
-- ten days (and joins RUNT), Pom is a low gnome seen 40 days ago on a Saturday.
local function seed()
    record("Pom", { t = BASE - 40 * D, level = 20, guild = "", race = "Gnome", class = "MAGE", zone = "Elwynn Forest",
        source = "target", by = MAGE })
    record("Adeline", { t = BASE - 10 * D, level = 58, guild = "", race = "Night Elf", class = "DRUID",
        zone = "Winterspring", subzone = "Everlook", source = "mouseover", by = MAGE })
    record("Stabbz", { t = BASE - 3 * D - 2 * H, level = 59, zone = "Burning Steppes", subzone = "Dreadmaul Rock",
        source = "target", by = MAGE })
    record("Stabbz", { t = BASE - 3 * D, zone = "Burning Steppes", subzone = "Flame Crest", source = "nameplate",
        by = MAGE })
    record("Stabbz", { t = BASE - 2 * D, zone = "Blackrock Spire", subzone = "Hordemar City", source = "group",
        by = MAGE })
    record("Adeline", { t = BASE - H - 60, race = "Night Elf", class = "DRUID" })
    record("Stabbz", { t = BASE - H })
end

-- Each case: a fresh store with the seed, the Insights and History views back to stock with nothing
-- saved, the window shut.
local function fresh(fn)
    return function()
        local before = Store.Attach({})
        HV.Reset("history")
        HV.Reset("insights")
        seed()
        IT.Cancel()
        local ok, err = pcall(fn)
        NS.Window.Hide()
        if NS.IsTestMode() then NS.ToggleTestMode() end
        IT.Cancel()
        HV.Reset("history")
        HV.Reset("insights")
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function with(over)
    local v = HV.Stock()
    for k, x in pairs(over) do v[k] = x end
    return v
end

-- A section's rows as "label=value" in order.
local function rowsText(rows)
    local out = {}
    for _, r in ipairs(rows) do out[#out + 1] = r.label .. "=" .. r.value end
    return table.concat(out, ",")
end

-- ── the cases ───────────────────────────────────────────────────────────────────────────────────

test("insights_tiles: sightings, players, guilds, new this week, busiest zone and hour, most seen, dinged",
    fresh(function()
        local r = I.Compute(HV.Stock(), BASE)
        local t = r.tiles
        assertEqual(t.sightings, 7)
        assertEqual(t.players, 3)
        assertEqual(t.guilds, 1, "RUNT; a blank guild is no guild")
        assertEqual(t.newThisWeek, 1, "only Stabbz was first seen in the last 7 days")
        assertEqual(t.zone.name, "Blackrock Mountain", "a tie goes to the name first in order")
        assertEqual(t.zone.n, 2)
        assertEqual(t.hour.hour, 21)
        assertEqual(t.hour.n, 4)
        assertEqual(t.mostSeen.name, "Stabbz")
        assertEqual(t.mostSeen.n, 4)
        assertEqual(t.dinged, 2, "Stabbz and Adeline leveled under your eyes")

        -- the tiles' words, in the mockup's order
        local words = {}
        for _, tile in ipairs(I.Tiles(r)) do words[#words + 1] = tile.value .. " " .. tile.caption end
        assertEqual(table.concat(words, " | "), "7 sightings | 3 players | 1 guilds | 1 new this week"
            .. " | Blackrock Mountain busiest zone | 21:00 to 22:00 busiest hour | Stabbz (4) most seen"
            .. " | 2 dinged while you watched")

        -- nothing stored: every tile still says something
        Store.Attach({})
        local none = I.Compute(HV.Stock(), BASE)
        assertEqual(none.tiles.sightings, 0)
        assertEqual(none.tiles.zone, nil)
        local empty = {}
        for _, tile in ipairs(I.Tiles(none)) do empty[#empty + 1] = tile.value end
        assertEqual(table.concat(empty, ","), "0,0,0,0,-,-,-,0")
    end))

test("insights_by_class_level_zone_guild_source: each section's rows, largest first", fresh(function()
    local r = I.Compute(HV.Stock(), BASE)
    local CN = NS.Compat.ClassName
    assertEqual(rowsText(I.Rows(r, "class")), CN("DRUID") .. "=1," .. CN("MAGE") .. "=1," .. CN("ROGUE") .. "=1",
        "players by class, a tie in name order")
    local lo60, hi60 = HV.Band(60)
    local top = lo60 == hi60 and "60" or (lo60 .. "-" .. hi60)
    assertEqual(rowsText(I.Rows(r, "level")), top .. "=2,20-29=1", "players by their newest level's band")
    assertEqual(rowsText(I.Rows(r, "zone")),
        "Blackrock Mountain=2,Burning Steppes=2,Blackrock Spire=1,Elwynn Forest=1,Winterspring=1", "top zones")
    assertEqual(rowsText(I.Rows(r, "guild")), "RUNT=2", "top guilds count players")
    assertEqual(rowsText(I.Rows(r, "source")), "/who=29%,Target=29%,Group=14%,Mouseover=14%,Nameplate=14%",
        "by source, a share of the sightings")

    -- the bars: the largest fills the track, and a class bar wears the class color
    M.RAID_CLASS_COLORS = { DRUID = { r = 1, g = 0.49, b = 0.04 } }
    local class = I.Rows(r, "class")
    M.RAID_CLASS_COLORS = nil
    assertEqual(class[1].frac, 1)
    assertEqual(table.concat(class[1].color, ","), "1,0.49,0.04", "a class bar wears the class color")
    assertEqual(class[2].color, nil, "an unknown class color leaves the bar's own")
    local zones = I.Rows(r, "zone")
    assertEqual(zones[3].frac, 0.5)
    assertTrue(zones[1].tip ~= nil, "every bar's hover states its number")

    -- a long list stops at TOP_N
    Store.Attach({})
    for i = 1, I.TOP_N + 3 do record("Z" .. i, { zone = "Zone " .. i }) end
    assertEqual(#I.Rows(I.Compute(HV.Stock(), BASE), "zone"), I.TOP_N)
end))

test("insights_heatmap_buckets: weekday by hour, Monday first, and the shades", fresh(function()
    local wd, hour = I.HourOf(BASE)
    assertEqual(wd, 4, "24-Dec-2026 is a Thursday")
    assertEqual(hour, 21)
    wd, hour = I.HourOf(BASE - 3 * D - 2 * H)
    assertEqual(wd, 1, "Monday is the first row")
    assertEqual(hour, 19)
    assertEqual((I.HourOf(BASE + 3 * D)), 7, "Sunday is the last row")

    local heat = I.Compute(HV.Stock(), BASE).heat
    assertEqual(heat.cells[1][21], 2, "Monday 21:00: Stabbz and Adeline ten days earlier")
    assertEqual(heat.cells[1][19], 1)
    assertEqual(heat.cells[2][21], 1, "Tuesday")
    assertEqual(heat.cells[4][20], 2, "Thursday 20:00, both /who sightings")
    assertEqual(heat.cells[6][21], 1, "Saturday, Pom")
    assertEqual(heat.cells[3][12], 0, "an empty hour is zero")
    assertEqual(heat.max, 2)

    -- the shade: zero alone is 0, anything else at least 1, the busiest cell the top step
    assertEqual(HM.Shade(0, 10, 5), 0)
    assertEqual(HM.Shade(1, 10, 5), 1)
    assertEqual(HM.Shade(2, 10, 5), 1)
    assertEqual(HM.Shade(3, 10, 5), 2)
    assertEqual(HM.Shade(10, 10, 5), 5)
    assertEqual(HM.Shade(5, 0, 5), 0, "no data, no shade")
    assertTrue(HM.Alpha(0, 5) < HM.Alpha(1, 5) and HM.Alpha(4, 5) < HM.Alpha(5, 5), "alpha climbs with the shade")

    -- drawn: one cell per weekday and hour, each hover naming its slot and count
    IT.Set("date", "all")
    NS.MainWindow.Open("insights")
    for _ = 1, 20 do if not IT.Loading() then break end M.__fireTimers() end
    NS.Window.Render()
    local drawn = IT.Drawn()
    assertEqual(#drawn.heatCells, 7 * 24, "168 cells")
    local tip = drawn.heatCells[21 + 1]._tip   -- Monday, 21:00
    assertTrue(type(tip) == "table" and tip[1]:find("Monday") ~= nil, "the hover names the day")
    assertTrue(tip[2]:find("2 sightings") ~= nil, tostring(tip[2]))
end))

-- Make a texture behave as the client's does: SetAlpha and SetVertexColor's fourth value are ONE number
-- (the last write wins), and a color texture's own alpha multiplies it. `__seen()` answers what is drawn.
local function clientAlpha(tex)
    if rawget(tex, "__seen") then return end
    local setTexture, setFlat, setVertex = tex.SetTexture, tex.SetColorTexture, tex.SetVertexColor
    local shared, flat = 1, 1
    rawset(tex, "SetTexture", function(self, ...) flat = 1 return setTexture(self, ...) end)
    rawset(tex, "SetColorTexture", function(self, r, g, b, a) flat = a or 1 return setFlat(self, r, g, b, a) end)
    rawset(tex, "SetVertexColor", function(self, r, g, b, a) shared = a or 1 return setVertex(self, r, g, b, a) end)
    rawset(tex, "GetVertexColor", function(self)
        local v = rawget(self, "__vertex") or { 1, 1, 1, 1 }
        return v[1], v[2], v[3], shared
    end)
    rawset(tex, "SetAlpha", function(_, a) shared = a end)
    rawset(tex, "GetAlpha", function() return shared end)
    rawset(tex, "__seen", function() return flat * shared end)
end

local function settle()
    for _ = 1, 20 do if not IT.Loading() then break end M.__fireTimers() end
    NS.Window.Render()
end

test("insights_heatmap_shade_drawn: each cell is as strong as its count, on the first paint and a skin switch",
    fresh(function()
        -- red under: SetAlpha before the bar fill, whose SetVertexColor(r, g, b, 1) writes over it, so
        -- every cell drew at full strength
        local source, skin = NS.SkinChoice()
        NS.MainWindow.Open("insights")
        settle()
        local function check(when)
            local r, steps = IT.Result(), {}
            for i, cell in ipairs(IT.Drawn().heatCells) do
                local n = r.heat.cells[math.floor((i - 1) / 24) + 1][(i - 1) % 24]
                local want = HM.Alpha(HM.Shade(n, r.heat.max))
                local got = cell.fill.__seen()
                assertTrue(math.abs(got - want) < 0.001,
                    ("%s: cell %d of %d sightings drawn at %.2f, not %.2f"):format(when, i, n, got, want))
                steps[want] = true
            end
            local kinds = 0
            for _ in pairs(steps) do kinds = kinds + 1 end
            assertTrue(kinds >= 3, when .. ": an empty hour, a quiet one and the busiest all differ")
        end
        local ok, err = pcall(function()
            for _, cell in ipairs(IT.Drawn().heatCells) do clientAlpha(cell.fill) end
            IT.MarkLayout()   -- drawn again on the same pool of cells
            check("the paint")
            NS.ApplySkinChoice("ka0s", skin == "obsidian" and "azeroth" or "obsidian")
            check("a skin switch")
            for _, cell in ipairs(IT.Drawn().heatCells) do cell._reskin(IT.Drawn().ctx, cell) end
            check("a reskin")
            assertTrue(HM.Alpha(0) > 0 and HM.Alpha(0) <= 0.1, "an empty hour is a faint stub")
        end)
        NS.ApplySkinChoice(source, skin)
        if not ok then error(err, 0) end
    end))

-- The left and top of a frame or a heading laid in the tab's content: its x and y offsets.
local function at(region)
    local p = rawget(region, "__pt")
    if p then return p[4], p[5] end
    local _, _, _, x, y = region:GetPoint(1)
    return x, y
end

-- The kit's frames keep no points and no size: `f` remembers the last it is given.
local function keepPoint(f)
    rawset(f, "SetSize", function(self, w, h) rawset(self, "__size", { w, h }) return self end)
    rawset(f, "SetPoint", function(self, ...) rawset(self, "__pt", { ... }) return self end)
end

-- `fn(drawn)` with the tab's pane `w` wide.
local function atWidth(w, fn)
    NS.MainWindow.Open("insights")
    settle()
    local pane = NS.Window.Frame().panes.insights
    pane:__setGeom(w, 600)
    for _, card in ipairs(IT.Drawn().cards) do keepPoint(card.frame) end
    for _, cell in ipairs(IT.Drawn().heatCells) do keepPoint(cell) end
    IT.MarkLayout()
    local ok, err = pcall(fn, IT.Drawn())
    pane.__geomLive = nil
    if not ok then error(err, 0) end
end

test("insights_wide: no right pane; tiles in one row, the charts in two columns, the heatmap across", fresh(function()
    atWidth(1268, function(d)
        assertFalse(NS.Window.Frame().split.right:IsShown(), "no right pane")
        local _, top = at(d.cards[1].frame)
        for i = 2, 8 do
            local x, y = at(d.cards[i].frame)
            assertEqual(y, top, "tile " .. i .. " in the one row")
            assertTrue(x > (at(d.cards[i - 1].frame)), "left to right")
        end
        local h = d.headers
        local cx, cy = at(h.class)
        local lx, ly = at(h.level)
        assertEqual(cy, ly, "class and level side by side")
        assertTrue(lx > 1268 / 2 and cx < 20)
        local _, zy = at(h.zone)
        local gx, gy = at(h.guild)
        assertEqual(zy, gy, "zones and guilds side by side")
        assertEqual(gx, lx)
        local hx, hy = at(h.heat)
        local _, sy = at(h.source)
        assertEqual(hx, cx)
        assertTrue(hy < cy and hy > zy and zy > sy, "the heatmap under class and level, over the rest")
        assertTrue((at(d.heatCells[24])) > 1100, "across the width")
        for i, card in ipairs(d.cards) do assertTrue(card.frame._tip ~= nil, "tile " .. i .. " has a tooltip") end
    end)
end))

test("insights_heatmap_on_screen: with every list full, the heatmap still fits the stock window unscrolled", fresh(function()
    local WIN, classes = NS.Constants.WINDOW, NS.Compat.Classes()
    for i = 1, 60 do
        NS.Store.Record({ name = "Crowd" .. string.char(97 + i % 26, 97 + math.floor(i / 26)), realm = "Argent Dawn", level = i,
            guild = "Guild " .. i % 20, class = classes[i % #classes + 1], zone = "Zone " .. i % 20, source = "who",
            t = os.time() - i * 60 })
    end
    atWidth(WIN.WIDTH - 2 * WIN.INSET, function(d)
        local _, y = at(d.heatCells[7 * 24])
        -- title bar, tabs, the bar's two rows, the footer and the gaps between them: 140 at most
        assertTrue(NS.Heatmap.CELL_H - y < WIN.HEIGHT - 140, "the last row ends at " .. NS.Heatmap.CELL_H - y)
    end)
end))

test("insights_captions_fit: a caption wider than its tile wraps, and the row of tiles grows for it", fresh(function()
    local realWidth = IT.CaptionWidth
    IT.CaptionWidth = function(card) return 5.5 * #card.label:GetText() end
    local ok, err = pcall(function()
        for _, w in ipairs({ IT.WIDE_W + IT.SCROLL_W, 640 }) do
            atWidth(w, function(d)
                local plain = NS.Charts.K.CARD_H
                local each, dinged = d.cards[1].frame.__size[1], nil
                for _, card in ipairs(d.cards) do
                    assertTrue(card.label:CanWordWrap(), "a caption may wrap")
                    if card.key == "dinged" then dinged = card end
                end
                -- red under: one line of a caption about 130 wide in a tile that has 97 for it
                local wraps = IT.CaptionWidth(dinged) > each - 8
                assertEqual(wraps, w > IT.WIDE_W, "the tile at " .. w)
                for _, card in ipairs(d.cards) do
                    assertEqual(card.frame.__size[2] > plain, wraps, "every tile of the row the same height")
                    assertTrue(IT.CaptionWidth(card) <= 2 * (each - 8), "two lines are enough: " .. card.key)
                end
            end)
        end
    end)
    IT.CaptionWidth = realWidth
    if not ok then error(err, 0) end
end))

test("insights_narrow: the tiles wrap to two rows and the charts stack", fresh(function()
    atWidth(640, function(d)
        local _, top = at(d.cards[1].frame)
        assertEqual(select(2, at(d.cards[4].frame)), top)
        local _, second = at(d.cards[5].frame)
        assertTrue(second < top)
        assertEqual(select(2, at(d.cards[8].frame)), second, "two rows of four")
        local last
        for _, key in ipairs({ "class", "level", "zone", "guild", "source", "heat" }) do
            local x, y = at(d.headers[key])
            assertTrue(x < 20, key .. " in the one column")
            assertTrue(last == nil or y < last, key .. " under the one before")
            last = y
        end
    end)
end))

test("insights_scroll_clamp: content that got shorter never leaves the scroll past its end", fresh(function()
    atWidth(640, function(d)
        local scroll, content = d.pane.scroll, d.pane.content
        local height
        local getHeight = content.GetHeight
        rawset(content, "SetSize", function(_, _, h) height = h end)   -- the kit's frames keep no size
        rawset(content, "GetHeight", function() return height end)
        IT.MarkLayout()
        -- the client's range lags the layout by a frame: here it always answers the first one
        local tall = content:GetHeight()
        rawset(scroll, "GetVerticalScrollRange", function() return tall - 200 end)
        scroll:__setGeom(640, 200)
        for _ = 1, 100 do scroll:__fire("OnMouseWheel", -1) end
        assertEqual(scroll:GetVerticalScroll(), tall - 200, "the wheel stops at the bottom")

        d.pane:__setGeom(1268, 600)
        IT.MarkLayout()
        local short = content:GetHeight()
        assertTrue(short < tall, "two columns are shorter")
        assertEqual(scroll:GetVerticalScroll(), short - 200, "the offset comes back with the content")

        scroll:__setGeom(1268, short + 50)   -- a window tall enough for all of it
        scroll:__fire("OnSizeChanged", 1268, short + 50)
        assertEqual(scroll:GetVerticalScroll(), 0, "nothing left to scroll")
        content.SetSize, content.GetHeight = nil, getHeight
        scroll.GetVerticalScrollRange, scroll.__geomLive = nil, nil
    end)
end))

test("insights_mostseen_card: the most seen tile says a click opens the card, on the History tab", fresh(function()
    atWidth(1268, function(d)
        local tile
        for _, card in ipairs(d.cards) do if card.key == "mostSeen" then tile = card end end
        local tip = tile.frame._tip
        assertTrue(type(tip) == "table" and tip[2]:find("card", 1, true) ~= nil, "it says so")
        tile.frame:__fire("OnMouseUp", "LeftButton")
        assertEqual(NS.MainWindow.ActiveTab(), "history", "a tab with room for a card")
        assertEqual(NS.MainWindow.CardKey(), Store.Key("Stabbz", "Realm"))
        NS.MainWindow.ClearCard()
    end)
end))

test("insights_follows_filter: every figure follows the tab's own filter bar", fresh(function()
    local druid = I.Compute(with{ class = "DRUID" }, BASE)
    assertEqual(druid.tiles.sightings, 2)
    assertEqual(druid.tiles.players, 1)
    assertEqual(rowsText(I.Rows(druid, "class")), NS.Compat.ClassName("DRUID") .. "=1")
    local week = I.Compute(with{ date = "7d" }, BASE)
    assertEqual(week.tiles.sightings, 5, "the last 7 days drop Pom and Adeline's first")
    assertEqual(week.tiles.dinged, 2, "Adeline's ding is read before the filters, so her 58 outside them still counts")
    local who = I.Compute(with{ source = "who", search = "stab" }, BASE)
    assertEqual(who.tiles.sightings, 1)
    assertEqual(who.total, 7, "the walk still counts everything")
    assertTrue(who.options.zone["Elwynn Forest"] ~= nil, "every menu offers what the store holds")

    -- through the tab: its view is its own, apart from the History tab's
    NS.MainWindow.Open("insights")
    for _ = 1, 20 do if not IT.Loading() then break end M.__fireTimers() end
    assertEqual(IT.Result().tiles.sightings, 7)
    IT.Set("source", "who")
    NS.Window.Render()
    for _ = 1, 20 do if not IT.Loading() then break end M.__fireTimers() end
    assertEqual(IT.Result().tiles.sightings, 2, "a filter pick is a new tally")
    assertEqual(HV.View("history").source, nil, "the History tab's view is untouched")
    local foot = NS.Window.Frame().foot
    assertEqual(foot.left:GetText(), "Showing 2 of 7 sightings · 2 players")
    -- Save / Reset / Clear are the History tab's semantics, on the insights slot
    assertTrue(IT.Save(), "saved")
    assertEqual(NS.db.profile.savedViews.insights.source, "who")
    IT.Set("source", "group")
    IT.Clear()
    assertEqual(HV.View("insights").source, "who", "Clear goes back to the saved view")
    IT.Reset()
    assertEqual(HV.View("insights").source, nil, "Reset puts the stock view live")
    assertEqual(NS.db.profile.savedViews, nil, "and deletes the saved one")
end))

test("insights: the tally runs a step at a time through Store.AllSightings and lands once", fresh(function()
    local realPeople = Store.CHUNK_PEOPLE
    Store.CHUNK_PEOPLE = 1
    local ok, err = pcall(function()
        local landed
        local handle = I.Run(HV.Stock(), BASE, function(r) landed = r end)
        assertEqual(landed, nil, "three people take three steps")
        for _ = 1, 10 do if landed then break end M.__fireTimers() end
        assertTrue(landed ~= nil, "landed")
        assertEqual(landed.tiles.sightings, 7)
        assertTrue(type(handle.Cancel) == "function")
        -- a canceled run never lands
        local again
        I.Run(HV.Stock(), BASE, function(r) again = r end).Cancel()
        for _ = 1, 10 do M.__fireTimers() end
        assertEqual(again, nil)
    end)
    Store.CHUNK_PEOPLE = realPeople
    if not ok then error(err, 0) end
end))

test("insights_reread_interval_scales: a slow tally waits longer before the next stale re-read", fresh(function()
    -- red under: a stale re-read RELOAD_S after a tally that took far longer (BW-PERF)
    NS.MainWindow.Open("insights")
    for _ = 1, 20 do if not IT.Loading() then break end M.__fireTimers() end
    for i = #M.__timers, 1, -1 do M.__timers[i] = nil end
    local realTime, started, offset = M.time, M.time(), 300
    M.time = function(t) if t then return realTime(t) end return started + offset end
    local realPeople = Store.CHUNK_PEOPLE
    Store.CHUNK_PEOPLE = 1
    local ok, err = pcall(function()
        IT.Reload()
        for _ = 1, 20 do
            if not IT.Loading() then break end
            offset = offset + 5
            M.__fireTimers()
        end
        assertTrue(not IT.Loading(), "the tally landed")
        assertTrue(IT.Interval() >= IT.RELOAD_SCALE * 5, "the interval follows the tally: " .. IT.Interval())
    end)
    Store.CHUNK_PEOPLE = realPeople
    M.time = realTime
    if not ok then error(err, 0) end
end))

test("insights: the footer, the empty line and the export of the figures", fresh(function()
    NS.MainWindow.Open("insights")
    for _ = 1, 20 do if not IT.Loading() then break end M.__fireTimers() end
    NS.Window.Render()
    local foot = NS.Window.Frame().foot
    assertEqual(foot.left:GetText(), "Showing 7 of 7 sightings · 3 players")
    assertTrue(foot.right:GetText():find("^Database ~%d+ KB$") ~= nil, foot.right:GetText())
    assertFalse(IT.Drawn().empty:IsShown(), "figures to show")

    local tbl = I.ExportTable(IT.Result(), "Export Insights")
    assertEqual(#tbl.columns, 3)
    local first = tbl.rows[1]
    assertEqual(tbl.columns[1].export(first), "Tiles")
    assertEqual(tbl.columns[2].export(first), "sightings")
    assertEqual(tbl.columns[3].export(first), "7")
    local sections = {}
    for _, row in ipairs(tbl.rows) do sections[tbl.columns[1].export(row)] = true end
    for _, s in ipairs({ "Players by class", "Players by level", "Top zones", "Top guilds (players seen)",
        "By source" }) do
        assertTrue(sections[s], s .. " exported")
    end
    local done, shown = IT.ExportView().datasets[1].prepare(1000, {})
    assertTrue(done, "the figures on show export at once")
    assertEqual(#shown.rows, #tbl.rows)
    -- with no figures yet, the export tallies its own a step at a time (BW-PERF), never in one call
    local realCompute, realPeople = I.Compute, Store.CHUNK_PEOPLE
    I.Compute = function() error("Insights.Compute tallies every sighting in one frame", 2) end
    Store.CHUNK_PEOPLE = 1
    local okStep, errStep = pcall(function()
        local st, steps = { tally = I.NewTally(HV.View("insights"), BASE) }, 0
        local d, own
        repeat
            steps = steps + 1
            d, own = IT.ExportView().datasets[1].prepare(1000, st)
        until d or steps > 20
        assertTrue(d and steps >= 3, "three people, a step each: " .. steps)
        assertEqual(#own.rows, #tbl.rows, "the same figures")
    end)
    I.Compute, Store.CHUNK_PEOPLE = realCompute, realPeople
    if not okStep then error(errStep, 0) end

    IT.Set("class", "WARLOCK")
    NS.Window.Render()
    for _ = 1, 20 do if not IT.Loading() then break end M.__fireTimers() end
    NS.Window.Render()
    assertTrue(IT.Drawn().empty:IsShown(), "no sighting matches")
    assertEqual(IT.Drawn().empty:GetText(), "No sighting matches the filters.")
end))

test("insights: a re-read sizes the store in steps, never in the frame the tally lands", fresh(function()
    -- red under: the landing calling Store.Stats (every packed sighting walked in one frame)
    local realStats, realPeople = Store.Stats, Store.CHUNK_PEOPLE
    Store.Stats = function() error("Store.Stats walks the whole store in one frame", 2) end
    Store.CHUNK_PEOPLE = 1
    local ok, err = pcall(function()
        IT.Reload()
        local n = 0
        while IT.Loading() and n < 1000 do M.__fireTimers() n = n + 1 end
        assertFalse(IT.Loading(), "settled")
        assertEqual(IT.Result().tiles.sightings, 7)
    end)
    Store.Stats, Store.CHUNK_PEOPLE = realStats, realPeople
    if not ok then error(err, 0) end
    NS.MainWindow.Open("insights")
    local right = select(2, IT.FooterText())
    assertTrue(right ~= nil and right:find("%d+ KB") ~= nil, tostring(right))
end))
