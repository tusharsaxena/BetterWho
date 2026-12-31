-- tests/test_insights.lua — modules/Insights.lua and modules/InsightsTab.lua (BW-INS,
-- spec §7): the tiles, the sections (players by class, level band and race, sources, your groups, top zones
-- and guilds, talent trees, new players a day, your characters) and their colors, the weekday by hour heatmap's buckets, and every figure following the tab's filter bar.
local T = _G.BW_TEST
local tipLines = dofile("tests/tip_lines.lua")
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, HV, I, IT = NS.Store, NS.HistoryView, NS.Insights, NS.InsightsTab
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
-- saved, the window shut. The clock stands at BASE: the tab reads it, and the seed is dated from it.
local function fresh(fn)
    return function()
        local before, clock = Store.Attach({}), M.time
        M.time = function(t) if t then return os.time(t) end return BASE end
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
        M.time = clock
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

-- `name` as an inspect or a group reads them, and `n` groups with them, each an hour long.
local function who(name, over)
    local w = { name = name, realm = "Realm", class = "ROGUE", race = "Human" }
    for k, v in pairs(over or {}) do w[k] = v end
    return w
end

local function grouped(name, n, over)
    for i = n, 1, -1 do
        local key = Store.OpenGroup(who(name, over), BASE - i * D, { zone = "Stratholme" })
        Store.CloseGroup(key, BASE - i * D + H)
    end
end

test("insights_tiles: sightings, players, guilds, new this week, inspected, grouped with, busiest hour, most seen",
    fresh(function()
        local r = I.Compute(HV.Stock(), BASE)
        local t = r.tiles
        assertEqual(t.sightings, 7)
        assertEqual(t.players, 3)
        assertEqual(t.guilds, 1, "RUNT; a blank guild is no guild")
        assertEqual(t.newThisWeek, 1, "only Stabbz was first seen in the last 7 days")
        assertEqual(t.hour.hour, 21)
        assertEqual(t.hour.n, 4)
        assertEqual(t.mostSeen.name, "Stabbz")
        assertEqual(t.mostSeen.n, 4)
        assertEqual(t.inspected, 0)
        assertEqual(t.grouped, 0)

        -- the tiles' words, in the mockup's order
        local words = {}
        for _, tile in ipairs(I.Tiles(r)) do words[#words + 1] = tile.value .. " " .. tile.caption end
        assertEqual(table.concat(words, " | "), "7 sightings | 3 players | 1 guilds | 1 new this week"
            .. " | 0 inspected | 0 grouped with | 21:00 busiest hour | Stabbz most seen, 4×")
        local hour = I.Tiles(r)[7].tip
        assertEqual(hour[1] .. "/" .. NS.Tip.Plain({ hour[2] }), "21:00 to 22:00/Sightings: 4", "the hover says the whole hour and its count")
        Store.SetInspect(who("Pom", { class = "MAGE" }), { t = BASE, ilvl = 50 })
        grouped("Pom", 1, { class = "MAGE" })
        grouped("Adeline", 2, { class = "DRUID" })
        local more = I.Compute(HV.Stock(), BASE).tiles
        assertEqual(more.inspected, 1)
        assertEqual(more.grouped, 2, "people, not groups")

        -- nothing stored: every tile still says something
        Store.Attach({})
        local none = I.Compute(HV.Stock(), BASE)
        assertEqual(none.tiles.sightings, 0)
        assertEqual(none.tiles.hour, nil)
        local empty = {}
        for _, tile in ipairs(I.Tiles(none)) do empty[#empty + 1] = tile.value end
        assertEqual(table.concat(empty, ","), "0,0,0,0,0,0,-,-")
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
    -- red under: a number with no word for what it counts
    assertEqual(NS.Tip.Plain(zones[1].tip), zones[1].label .. "\nSightings: " .. zones[1].value, "a zone counts sightings")
    assertTrue(NS.Tip.Plain(class[2].tip):find("\nPlayers: " .. class[2].value, 1, true) ~= nil, "a class counts players")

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
    assertEqual(NS.Charts.HeatShade(0, 10, 5), 0)
    assertEqual(NS.Charts.HeatShade(1, 10, 5), 1)
    assertEqual(NS.Charts.HeatShade(2, 10, 5), 1)
    assertEqual(NS.Charts.HeatShade(3, 10, 5), 2)
    assertEqual(NS.Charts.HeatShade(10, 10, 5), 5)
    assertEqual(NS.Charts.HeatShade(5, 0, 5), 0, "no data, no shade")
    -- the color: the low one at the first step, the middle one halfway, the high one at the top
    local ramp = { { 0, 1, 0 }, { 1, 1, 0 }, { 1, 0, 0 } }
    local function shade(level) return table.concat(NS.Charts.HeatColor(level, ramp, 5), ",") end
    assertEqual(NS.Charts.HeatColor(0, ramp, 5), nil, "an empty hour has no color")
    assertEqual(shade(1), "0,1,0", "the least is green")
    assertEqual(shade(2), "0.5,1,0")
    assertEqual(shade(3), "1,1,0", "yellow halfway")
    assertEqual(shade(5), "1,0,0", "the most is red")

    -- drawn: one cell per weekday and hour, each hover naming its slot and count
    IT.Set("date", "all")
    NS.MainWindow.Open("insights")
    for _ = 1, 20 do if not IT.Loading() then break end M.__fireTimers() end
    NS.Window.Render()
    local drawn = IT.Drawn()
    assertEqual(#drawn.heatCells, 7 * 24, "168 cells")
    local tip = drawn.heatCells[21 + 1]._tip   -- Monday, 21:00
    assertTrue(type(tip) == "table" and tip[1]:find("Monday") ~= nil, "the hover names the day")
    assertTrue(NS.Tip.Plain({ tip[2] }) == "Sightings: 2", "and the count")
    -- red under: the library's own hover, which knows no fact and draws a table's address
    local lines, title = tipLines(M, drawn.heatCells[21 + 1])
    assertTrue(title:find("Monday", 1, true) ~= nil)
    assertTrue(tipLines.at(lines, "• Sightings:")[1]:find(" 2$") ~= nil)
end))

local function settle()
    for _ = 1, 20 do if not IT.Loading() then break end M.__fireTimers() end
    NS.Window.Render()
end

-- `fn(fills)` with each fill of a bar or a cell kept: `fills[texture]` = "r,g,b" as it was last painted.
local function spyFills(fn)
    local ctx, fills = IT.Drawn().ctx, {}
    local real = ctx.barFill
    ctx.barFill = function(tex, c, a)
        fills[tex] = ("%.2f,%.2f,%.2f"):format(c[1], c[2], c[3])
        return real(tex, c, a)
    end
    local ok, err = pcall(fn, fills)
    ctx.barFill = real
    if not ok then error(err, 0) end
end

local function rgb(c) return ("%.2f,%.2f,%.2f"):format(c[1], c[2], c[3]) end

-- The color last given to a label (the kit's strings answer no color).
local function textColor(fs)
    if not rawget(fs, "__spied") then
        rawset(fs, "__spied", true)
        local set = fs.SetTextColor
        rawset(fs, "SetTextColor", function(self, ...) rawset(self, "__rgb", { ... }) return set(self, ...) end)
    end
    local c = rawget(fs, "__rgb")
    return c and rgb(c)
end

test("insights_heatmap_colors_drawn: green for the least, red for the most, an empty hour neutral, a skin switch too",
    fresh(function()
        -- red under: one color at more or less strength, or a ramp read once and kept over a skin switch
        local source, skin = NS.SkinChoice()
        for i = 1, NS.Charts.K.HEAT_STEPS * 2 do record("Busy" .. string.char(96 + i), { t = BASE - 5 * H }) end
        NS.MainWindow.Open("insights")
        settle()
        local function check(when, fills)
            local r, ctx = IT.Result(), IT.Drawn().ctx
            local low, high, empty = 0, 0, 0
            for i, cell in ipairs(IT.Drawn().heatCells) do
                local n = r.heat.cells[math.floor((i - 1) / 24) + 1][(i - 1) % 24]
                local got = fills[cell.fill]
                if n == 0 then
                    empty = empty + 1
                    assertEqual(got, rgb(ctx.colors.track), when .. ": an empty hour")
                elseif n == r.heat.max then
                    high = high + 1
                    assertEqual(got, rgb(ctx:paletteColor(1)), when .. ": the busiest is red")
                elseif n == 1 then
                    low = low + 1
                    assertEqual(got, rgb(ctx:paletteColor(4)), when .. ": the quietest is green")
                end
            end
            assertTrue(empty > 0 and low > 0 and high > 0, when)
        end
        local ok, err = pcall(spyFills, function(fills)
            IT.MarkLayout()   -- drawn again on the same pool of cells
            check("the paint", fills)
            NS.ApplySkinChoice("ka0s", skin == "obsidian" and "azeroth" or "obsidian")
            check("a skin switch", fills)
            local ctx = IT.Drawn().ctx
            for _, cell in ipairs(IT.Drawn().heatCells) do
                fills[cell.fill] = nil
                cell._reskin(ctx, cell)
            end
            check("a reskin", fills)
            local legend = ctx:Pool("heatLegend").active
            assertEqual(#legend, NS.Charts.K.HEAT_STEPS, "the legend shows every step")
            assertEqual(fills[legend[1].fill], rgb(ctx:paletteColor(4)), "from green")
            assertEqual(fills[legend[NS.Charts.K.HEAT_STEPS].fill], rgb(ctx:paletteColor(1)), "to red")
            local words = {}
            for _, f in ipairs(ctx:Pool("heatLabels").active) do
                textColor(f.text)
                f._reskin(ctx, f)
                words[f.text:GetText()] = textColor(f.text)
            end
            assertTrue(words.Fewer ~= nil and words.More ~= nil, "Fewer and More beside it")
            assertEqual(words.Mon, rgb({ NS.SkinColor("text.highlight") }), "the days are white")
        end)
        NS.ApplySkinChoice(source, skin)
        if not ok then error(err, 0) end
    end))

-- The bars of a section as drawn: { text, fill } (their colors) by the bar's label.
local function bars(sec, fills)
    local out = {}
    for _, bar in ipairs(IT.Drawn().ctx:Pool(sec).active) do
        out[bar.label:GetText()] = { text = textColor(bar.label), fill = fills[bar.fill] }
    end
    return out
end

test("insights_bar_colors: white labels; a level band and a source keep their color whatever their rank", fresh(function()
    -- red under: labels in the bar's color; a color picked by rank
    M.RAID_CLASS_COLORS = { ROGUE = { r = 1, g = 0.95, b = 0.4 }, DRUID = { r = 1, g = 0.49, b = 0.04 },
        MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
    local realClass, realSpec = Store.CharClass, NS.Compat.SpecName
    Store.CharClass = function(by) return by == MAGE and "MAGE" or nil end
    NS.Compat.SpecName = function() return "Combat" end
    Store.SetInspect(who("Stabbz"), { t = BASE, ilvl = 60, spec = 261, trees = { { name = "Combat", points = 51 } } })
    local ok, err = pcall(function()
        NS.MainWindow.Open("insights")
        settle()
        spyFills(function(fills)
            for _, sec in ipairs({ "class", "level", "source", "zone", "guild", "race", "tree", "by" }) do bars(sec, fills) end
            IT.MarkLayout()
            local white = rgb({ NS.SkinColor("text.highlight") })
            assertEqual(white, "1.00,1.00,1.00", "the token is white")
            for _, sec in ipairs({ "class", "level", "source", "zone", "guild", "race", "tree" }) do
                for label, b in pairs(bars(sec, fills)) do assertEqual(b.text, white, sec .. " " .. label) end
            end
            local rogue = bars("class", fills)[NS.Compat.ClassName("ROGUE")]
            assertEqual(rogue.fill, "1.00,0.95,0.40", "a class bar wears its class")
            local _, tree = next(bars("tree", fills))
            assertEqual(tree.fill, rogue.fill, "a talent tree's bar wears its class")
            local mage = bars("by", fills).Ka0smage
            assertEqual(mage.fill, "0.25,0.78,0.92", "your character wears its class")
            assertEqual(mage.text, mage.fill, "and so does its name")
            assertEqual(bars("by", fills).Ka0sbank.text, white, "one whose class is not known is white")
            local zone
            for _, b in pairs(bars("zone", fills)) do
                assertEqual(b.fill, zone or b.fill, "zones share one color")
                zone = b.fill
            end
            for _, sec in ipairs({ "level", "source" }) do
                local seen = {}
                for label, b in pairs(bars(sec, fills)) do
                    assertEqual(seen[b.fill], nil, sec .. " " .. label .. " has a color of its own")
                    seen[b.fill] = label
                end
            end
            local before, order = bars("source", fills), I.Rows(IT.Result(), "source")
            IT.Set("zone", "Burning Steppes")   -- /who goes, and with it the first rank
            settle()
            assertTrue(I.Rows(IT.Result(), "source")[1].key ~= order[1].key, "the ranks moved")
            for label, b in pairs(bars("source", fills)) do assertEqual(b.fill, before[label].fill, label) end
        end)
    end)
    Store.CharClass, NS.Compat.SpecName, M.RAID_CLASS_COLORS = realClass, realSpec, nil
    if not ok then error(err, 0) end
end))

test("insights_level_slots: every band of the level cap has a palette place of its own", fresh(function()
    Store.Attach({})
    for lv = NS.Compat.MaxLevel(), 1, -1 do
        record("Lv" .. string.char(97 + lv % 26, 97 + math.floor(lv / 26)), { level = lv })
    end
    local slots, n, top = {}, 0, I.TOP_N
    local r = I.Compute(HV.Stock(), BASE)
    I.TOP_N = 50
    local rows = I.Rows(r, "level")
    I.TOP_N = top
    for _, row in ipairs(rows) do
        assertTrue(row.slot >= 1 and row.slot <= 21 and not slots[row.slot], row.label .. " at " .. row.slot)
        slots[row.slot], n = true, n + 1
    end
    assertEqual(rows[1].slot, 1, "the cap first")
    assertTrue(slots[2] and n >= 7, "every band")
end))

test("insights_groups: the most grouped players and guilds, ten at most, following the filters", fresh(function()
    for i = 1, 12 do
        local name, class = "Mate" .. string.char(96 + i), i == 12 and "MAGE" or "ROGUE"
        record(name, { guild = i % 2 == 0 and "Even" or "Odd", class = class })
        grouped(name, i, { class = class })
    end
    local r = I.Compute(HV.Stock(), BASE)
    local rows = I.Rows(r, "groupPlayers")
    assertEqual(#rows, 10, "ten at most")
    assertEqual(rows[1].label .. "=" .. rows[1].value, "Matel=12")
    assertEqual(rows[10].label, "Matec", "the fewest groups drop out")
    assertEqual(rows[1].openKey, Store.Key("Matel", "Realm"))
    assertEqual(NS.Tip.Plain(rows[1].tip), NS.Tip.Person("Matel", "MAGE") .. "\nGrouped with you: 12 times\nClick to open their card on the History tab.")
    assertEqual(rowsText(I.Rows(r, "groupGuilds")), "Even=42,Odd=36", "a guild's players' groups, added up")
    assertEqual(NS.Tip.Plain({ I.Rows(r, "groupGuilds")[1].tip[2] }), "Players you grouped with: 6")
    local mages = I.Compute(with{ class = "MAGE" }, BASE)
    assertEqual(rowsText(I.Rows(mages, "groupPlayers")), "Matel=12", "a filter keeps the people who match")
    assertEqual(mages.tiles.grouped, 1)

    -- drawn: a click on a bar opens that person's card
    NS.MainWindow.Open("insights")
    settle()
    local bar = IT.Drawn().ctx:Pool("groupPlayers").active[1]
    assertEqual(bar.label:GetText(), "Matel")
    bar:__fire("OnMouseUp", "LeftButton")
    assertEqual(NS.MainWindow.CardKey(), rows[1].openKey)
    assertEqual(NS.MainWindow.ActiveTab(), "history")
    NS.MainWindow.ClearCard()
end))

test("insights_race_days_by: races, new players a day over two weeks, and sightings by your character", fresh(function()
    local r = I.Compute(HV.Stock(), BASE)
    assertEqual(rowsText(I.Rows(r, "race")), "Gnome=1,Human=1,Night Elf=1")
    assertEqual(rowsText(I.Rows(r, "by")), "Ka0smage=5,Ka0sbank=2")
    local days = I.Rows(r, "days")
    assertEqual(#days, 14, "a row a day, the empty ones too")
    assertEqual(days[14].label, os.date("%d-%b", BASE), "today last")
    assertEqual(days[11].n, 1, "Stabbz, three days ago")
    assertEqual(NS.Tip.Plain({ days[11].tip[2] }), "New players: 1")
    assertEqual(days[4].n, 1, "Adeline, ten days ago")
    assertEqual(days[1].label, os.date("%d-%b", BASE - 13 * D))
    -- midnight is the day's own; a second before it is the day before
    local midnight = os.time({ year = 2026, month = 12, day = 24, hour = 0 })
    record("Late", { t = midnight - 1 })
    record("Early", { t = midnight })
    days = I.Rows(I.Compute(HV.Stock(), BASE), "days")
    assertEqual(days[13].n, 1)
    assertEqual(days[14].n, 1)
    assertEqual(#I.Rows(I.Compute(with{ class = "MAGE" }, BASE), "days"), 0, "Pom was first seen 40 days ago")
end))

test("insights_trees: what the inspected play, the most spent tree on WoW Forever and the spec on Retail", fresh(function()
    local real = NS.Compat.SpecName
    NS.Compat.SpecName = function(id) return id == 64 and "Frost" or "Subtlety" end
    local ok, err = pcall(function()
        local function inspect(name, class, spec, points)
            local trees = {}
            for i, x in ipairs({ "Arcane", "Fire", "Frost" }) do trees[i] = { name = x, points = points[i] } end
            Store.SetInspect(who(name, { class = class }), { t = BASE, ilvl = 60, spec = spec, trees = trees })
        end
        record("Icy", { class = "MAGE" })
        inspect("Pom", "MAGE", 64, { 10, 0, 41 })
        inspect("Icy", "MAGE", 64, { 5, 5, 6 })
        inspect("Stabbz", "ROGUE", 261, { 0, 31, 31 })
        local rows = I.Rows(I.Compute(HV.Stock(), BASE), "tree")
        local mage, rogue = NS.Compat.ClassName("MAGE"), NS.Compat.ClassName("ROGUE")
        local forever = NS.Compat.ForClient({ "forever" })
        assertEqual(rowsText(rows), ("Frost (%s)=2,%s (%s)=1"):format(mage, forever and "Fire" or "Subtlety", rogue))
        assertEqual(I.SectionTitle("tree"), forever and "Most played talent trees (inspected)"
            or "Most played specs (inspected)")
    end)
    NS.Compat.SpecName = real
    if not ok then error(err, 0) end
end))

test("insights_empty_sections: a section with no data keeps its heading over a muted line", fresh(function()
    record("Newcomer", { t = BASE - H })
    NS.MainWindow.Open("insights")
    settle()
    local d = IT.Drawn()
    local lines = {}
    for _, f in ipairs(d.ctx:Pool("empty").active) do lines[f.text:GetText()] = true end
    assertTrue(lines[I.SectionEmpty("groupPlayers")] and lines[I.SectionEmpty("groupGuilds")]
        and lines[I.SectionEmpty("tree")], "no group and no inspect yet")
    assertTrue(d.headers.groupPlayers:IsShown() and d.headers.tree:IsShown())
    assertTrue(d.strip:IsShown(), "a new player in the last two weeks")
    IT.Set("class", "MAGE")
    settle()
    assertFalse(d.strip:IsShown(), "none among the mages")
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

test("insights_wide: no right pane; tiles in one row, the heatmap across, the charts side by side", fresh(function()
    atWidth(1268, function(d)
        assertFalse(NS.Window.Frame().split.right:IsShown(), "no right pane")
        local _, top = at(d.cards[1].frame)
        for i = 2, 8 do
            local x, y = at(d.cards[i].frame)
            assertEqual(y, top, "tile " .. i .. " in the one row")
            assertTrue(x > (at(d.cards[i - 1].frame)), "left to right")
        end
        local h = d.headers
        local hx, last = at(h.heat)
        assertTrue(last < top and hx < 20, "the heatmap under the tiles")
        assertTrue((at(d.heatCells[24])) > 1100, "across the width")
        -- the mockup's order, each row's headings on one line and in from the left
        for _, row in ipairs({ { "class", "level", "source" }, { "groupPlayers", "groupGuilds" }, { "zone", "guild" },
            { "race", "tree" }, { "days", "by" } }) do
            local x0, y0 = at(h[row[1]])
            assertTrue(x0 < 20 and y0 < last, row[1] .. " under the row before")
            for i = 2, #row do
                local x, y = at(h[row[i]])
                assertEqual(y, y0, row[i] .. " beside " .. row[1])
                assertTrue(x > (at(h[row[i - 1]])) + 300, row[i] .. " in a column of its own")
            end
            last = y0
        end
        for i, card in ipairs(d.cards) do assertTrue(card.frame._tip ~= nil, "tile " .. i .. " has a tooltip") end
    end)
end))

test("insights_heatmap_on_screen: with every list full, the heatmap still fits the stock window unscrolled", fresh(function()
    local WIN, classes = NS.Constants.WINDOW, NS.Compat.Classes()
    for i = 1, 60 do
        NS.Store.Record({ name = "Crowd" .. string.char(97 + i % 26, 97 + math.floor(i / 26)), realm = "Argent Dawn", level = i,
            guild = "Guild " .. i % 20, class = classes[i % #classes + 1], zone = "Zone " .. i % 20, source = "who",
            t = BASE - i * 60 })
    end
    atWidth(WIN.WIDTH - 2 * WIN.INSET, function(d)
        local _, y = at(d.heatCells[7 * 24])
        -- title bar, tabs, the bar's two rows, the footer and the gaps between them: 140 at most
        assertTrue(NS.Charts.K.HEAT_CELL_H - y < WIN.HEIGHT - 140, "the last row ends at " .. NS.Charts.K.HEAT_CELL_H - y)
    end)
end))

-- The heatmap's look, recorded from this addon's own code before the library drew it (BW-169, LibKa0s#169):
-- { x, y, width, height } of the first, 24th, 25th and last cell and of the legend's two ends, the "Mon"
-- and "06" labels, and where the section under it starts.
local HEATMAP_PIN = {
    [1268] = "42 -94 48 15 | 1192 -94 48 15 | 42 -111 48 15 | 1192 -196 48 15"
        .. " | 1058 -78 14 10 | 1170 -78 14 10 | 8 -94 30 15 | 342 -215 150 12 | -243",
    [640] = "42 -152 21 15 | 571 -152 21 15 | 42 -169 21 15 | 571 -254 21 15"
        .. " | 430 -136 14 10 | 542 -136 14 10 | 8 -152 30 15 | 180 -273 69 12 | -301",
}
local HEATMAP_COLORS = "1.00,1.00,1.00 | 0.35,0.75,0.38 | 0.90,0.25,0.25"

test("insights_heatmap_pin: the map's cells, legend, labels, cursor and colors, wide and narrow", fresh(function()
    -- red under: any number of the map's geometry or a color of its ramp moved
    for i = 1, 18 do record("Busy" .. string.char(96 + i), { t = BASE - 5 * H }) end
    local function box(f) return table.concat({ f.__pt[4], f.__pt[5], f.__size[1], f.__size[2] }, " ") end
    for w, want in pairs(HEATMAP_PIN) do
        atWidth(w, function(d)
            for _, pool in ipairs({ "heatLegend", "heatLabels" }) do
                for _, f in ipairs(d.ctx:Pool(pool).active) do keepPoint(f) end
            end
            for _, h in pairs(d.headers) do keepPoint(h) end
            spyFills(function(fills)
                IT.MarkLayout()
                d = IT.Drawn()
                local got, legend = {}, d.ctx:Pool("heatLegend").active
                for i, f in ipairs({ d.heatCells[1], d.heatCells[24], d.heatCells[25], d.heatCells[7 * 24], legend[1], legend[#legend] }) do
                    got[i] = box(f)
                end
                for _, f in ipairs(d.ctx:Pool("heatLabels").active) do
                    if f.text:GetText() == "Mon" then got[7] = box(f) elseif f.text:GetText() == "06" then got[8] = box(f) end
                end
                got[9] = tostring(select(2, at(d.headers[I.SECTIONS[1]])))
                assertEqual(table.concat(got, " | "), want, "at " .. w)
                local colors, r = {}, IT.Result()
                for i, cell in ipairs(d.heatCells) do
                    local n = r.heat.cells[math.floor((i - 1) / 24) + 1][(i - 1) % 24]
                    if n == 0 then colors[1] = fills[cell.fill] elseif n == 1 then colors[2] = fills[cell.fill]
                    elseif n == r.heat.max then colors[3] = fills[cell.fill] end
                end
                assertEqual(table.concat(colors, " | "), HEATMAP_COLORS, "empty, quietest, busiest at " .. w)
            end)
        end)
    end
end))

test("insights_captions_fit: a caption wider than its tile wraps, and the row of tiles grows for it", fresh(function()
    local realWidth = IT.CaptionWidth
    IT.CaptionWidth = function(card) return 8 * #card.label:GetText() end
    local ok, err = pcall(function()
        for _, w in ipairs({ IT.WIDE_W + IT.SCROLL_W, 640 }) do
            atWidth(w, function(d)
                local plain = NS.Charts.K.CARD_H
                local each, week = d.cards[1].frame.__size[1], nil
                for _, card in ipairs(d.cards) do
                    assertTrue(card.label:CanWordWrap(), "a caption may wrap")
                    if card.key == "newThisWeek" then week = card end
                end
                -- red under: one line of a caption 104 wide in a tile that has 97 for it
                local wraps = IT.CaptionWidth(week) > each - 8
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
        for _, key in ipairs({ "heat", "class", "level", "source", "groupPlayers", "groupGuilds", "zone", "guild",
            "race", "tree", "days", "by" }) do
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
        assertEqual(NS.Tip.Plain(tip), "Stabbz\nSeen: 4×\nClick to open their card on the History tab.")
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
    local seenWho = I.Compute(with{ source = "who", search = "stab" }, BASE)
    assertEqual(seenWho.tiles.sightings, 1)
    assertEqual(seenWho.total, 7, "the walk still counts everything")
    assertTrue(seenWho.options.zone["Elwynn Forest"] ~= nil, "every menu offers what the store holds")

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
    -- the Rating filter, on this tab's bar too
    assertTrue(NS.Window.Frame().panes.insights.dims.rating ~= nil)
    Store.SetRating(Store.Key("Pom", "Realm"), 5)
    IT.Set("rating", 5)
    NS.Window.Render()
    for _ = 1, 20 do if not IT.Loading() then break end M.__fireTimers() end
    -- red under: a bar whose Rating menu the tally does not read
    assertEqual(IT.Result().tiles.players, 1)
    IT.Reset()
    assertEqual(NS.db.profile.savedViews, nil, "and deletes the saved one")
end))

test("insights: the tally runs a step at a time through the library's stepper and lands once", fresh(function()
    local realPeople = Store.CHUNK_PEOPLE
    Store.CHUNK_PEOPLE = 1
    local ok, err = pcall(function()
        local landed
        local job = I.NewFigures(HV.Stock(), BASE)
        local read = NS.Reads.New({ name = "test", step = job.Step, done = function() landed = job.Result() end })
        read.Start()
        assertEqual(landed, nil, "three people take three steps")
        for _ = 1, 10 do if landed then break end M.__fireTimers() end
        assertTrue(landed ~= nil, "landed")
        assertEqual(landed.tiles.sightings, 7)
        assertTrue(type(read.Cancel) == "function")
        -- a canceled run never lands
        local again
        read = NS.Reads.New({ name = "test", step = I.NewFigures(HV.Stock(), BASE).Step,
            done = function() again = true end })
        read.Start()
        read.Cancel()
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
        "By source", "Players by race", "Sightings by your character" }) do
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
