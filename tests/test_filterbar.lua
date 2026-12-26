-- tests/test_filterbar.lua — modules/FilterBar.lua (NS.FilterBar), the bar the History and Insights tabs
-- share: the letter menus, the class colors, the outline of a filter in force and every control's tooltip.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local FB, HV = NS.FilterBar, NS.HistoryView
local COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 }, DRUID = { r = 1, g = 0.49, b = 0.04 } }
local ME, ALT = "Orla-Realm", "Hale-Realm"

-- A bar on the History tab's view over made-up options, in a frame of its own; `fn(spec, pane)`.
local function withBar(options, fn)
    local before = NS.Store.Attach({})
    local real = M.RAID_CLASS_COLORS
    M.RAID_CLASS_COLORS = COLORS
    HV.Reset("history")
    local spec
    spec = { tab = "history", group = true, options = function() return options end,
        set = function(field, value) return HV.Set("history", field, value) end,
        save = function() end, reset = function() end, clear = function() end, export = function() end }
    local ok, err = pcall(function()
        local pane = M.CreateFrame("Frame", nil, M.UIParent)
        FB.Build(pane, spec)
        FB.Paint(pane, spec)
        fn(spec, pane)
    end)
    HV.Reset("history")
    M.RAID_CLASS_COLORS = real
    NS.Store.Attach(before)
    if not ok then error(err, 0) end
end

local function set(dim, value, label)
    local o = HV.NewOptions()
    o[dim][value] = label or value
    return o
end

local function labels(rows)
    local out = {}
    for i, r in ipairs(rows) do out[i] = r.label .. (r.submenu and " >" or "") end
    return table.concat(out, ",")
end

local function rgb(r, g, b) return ("%.2f %.2f %.2f"):format(r or -1, g or -1, b or -1) end

test("filterbar_letters: guild and zone open by letter once long; Any and No guild stay on top", function()
    local options = HV.NewOptions()
    for i = 1, 26 do
        local name = string.char(64 + i) .. "guild"
        options.guild[name], options.zone[name] = name, name
    end
    withBar(options, function(spec)
        HV.Set("history", "guild", "Mguild")
        local rows = FB.DimRows(spec, "guild")
        assertEqual(labels(rows), "Any,No guild,A–L >,M–X >,Y–Z >")
        assertTrue(rows[4].selected and not rows[3].selected, "the picked guild's group is ticked")
        assertEqual(labels(FB.DimRows(spec, "zone")), "Any,A–L >,M–X >,Y–Z >")
        rows[4].submenu[2].onClick()
        assertEqual(HV.View("history").guild, "Nguild", "a name in a group sets the filter")
        options.guild = { RUNT = "RUNT", Alpha = "Alpha" }
        assertEqual(labels(FB.DimRows(spec, "guild")), "Any,No guild,Alpha,RUNT", "a short list stays flat")
    end)
end)

test("filterbar_class_colors: class rows, and Seen by rows where the character's class is known", function()
    local options = HV.NewOptions()
    options.class = { MAGE = "Mage", DRUID = "Druid", ROGUE = "Rogue" }
    options.by = { [ME] = "Orla", [ALT] = "Hale" }
    withBar(options, function(spec)
        NS.Store.SetCharClass(ME, "DRUID")
        local rows = FB.DimRows(spec, "class")
        assertEqual(rows[1].color, nil, "Any has none")
        assertEqual(rgb(unpack(rows[2].color)), "1.00 0.49 0.04", rows[2].label)
        assertEqual(rgb(unpack(rows[3].color)), "0.25 0.78 0.92", rows[3].label)
        assertEqual(rows[4].color, nil, "a class with no color known")
        local by = FB.DimRows(spec, "by")
        assertEqual(by[2].label, "Hale")
        assertEqual(by[2].color, nil, "a character whose class is not known yet")
        assertEqual(rgb(unpack(by[3].color)), "1.00 0.49 0.04", by[3].label)
    end)
end)

test("filterbar_in_force: a dimension or date in force is outlined in the accent, its value in class color", function()
    local options = set("by", ME, "Orla")
    options.class.MAGE = "Mage"
    local source, skin = NS.SkinChoice()
    withBar(options, function(spec, pane)
        NS.ApplySkinChoice("ka0s", "ka0s")
        NS.Store.SetCharClass(ME, "DRUID")
        local function edge(b) return rgb(b:GetBackdropBorderColor()) end
        local rest, accent = rgb(NS.Skin.Color("btn.border")), rgb(NS.Skin.Color("text.accent"))
        assertTrue(rest ~= accent, "two colors to tell apart")
        assertEqual(edge(pane.dims.by), rest, "nothing in force")
        HV.Set("history", "by", ME)
        HV.Set("history", "class", "MAGE")
        HV.Set("history", "date", "7d")
        FB.Paint(pane, spec)
        assertEqual(edge(pane.dims.by), accent)
        assertEqual(edge(pane.dateButton), accent)
        assertEqual(edge(pane.dims.zone), rest, "the others keep the plain edge")
        assertEqual(pane.dims.by.text:GetText(), "Seen by: |cffff7d0aOrla|r")
        assertEqual(pane.dims.class.text:GetText(), "Class: |cff40c7ebMage|r")
        assertEqual(pane.dims.zone.text:GetText(), "Zone: Any")
        NS.ApplySkinChoice("ka0s", "obsidian")
        assertEqual(edge(pane.dims.by), rgb(NS.Skin.Color("text.accent")), "the outline follows a skin switch")
        HV.Clear("history")
        FB.Paint(pane, spec)
        assertEqual(edge(pane.dims.by), rgb(NS.Skin.Color("btn.border")), "and goes with the filter")
        HV.Set("history", "guild", "x")
        HV.Set("history", "noGuild", true)
        FB.Paint(pane, spec)
        assertEqual(edge(pane.dims.guild), rgb(NS.Skin.Color("text.accent")), "No guild is a filter too")
    end)
    NS.ApplySkinChoice(source, skin)
end)

test("filterbar_seen_info: fixed menus, whatever is stored; outlined in force and gone with Clear", function()
    withBar(nil, function(spec, pane)   -- before the first read lands
        assertEqual(labels(FB.DimRows(spec, "seen")), "Any,Once,2+,5+,10+,20+")
        local rows = FB.DimRows(spec, "info")
        assertEqual(labels(rows), "Any,Inspected,Not inspected")
        assertTrue(rows[1].selected, "Any at rest")
        assertEqual(pane.dims.seen.text:GetText(), "Seen: Any")
        rows[3].onClick()
        FB.DimRows(spec, "seen")[4].onClick()
        assertEqual(HV.View("history").seen, 5)
        FB.Paint(pane, spec)
        assertEqual(pane.dims.seen.text:GetText(), "Seen: 5+")
        assertEqual(pane.dims.info.text:GetText(), "Info: Not inspected")
        assertTrue(pane.dims.seen.inForce and pane.dims.info.inForce)
        assertTrue(FB.DimRows(spec, "info")[3].selected)
        FB.DimRows(spec, "info")[1].onClick()
        assertEqual(HV.View("history").info, nil, "Any takes it off")
        HV.Clear("history")
        FB.Paint(pane, spec)
        assertEqual(pane.dims.seen.inForce, false)
        assertEqual(pane.dims.info.inForce, false)
    end)
end)

test("filterbar_tips: every control says what it does, a filter with its whole value as the title", function()
    withBar(set("guild", "The Longest Guild Name", "The Longest Guild Name"), function(spec, pane)
        HV.Set("history", "guild", "The Longest Guild Name")
        FB.Paint(pane, spec)
        local all = { pane.groupButton, pane.dateButton, pane.box, pane.saveButton, pane.resetButton,
            pane.clearButton, pane.exportButton }
        for _, dim in ipairs(FB.DIMS) do all[#all + 1] = pane.dims[dim] end
        for i, b in ipairs(all) do assertTrue(NS.Tip.Read(b) ~= nil, "control " .. i .. " has a tooltip") end
        assertEqual(select(2, NS.Tip.Read(pane.dims.guild)), "Guild: The Longest Guild Name")
    end)
end)

test("filterbar_rating: any, five stars, four to one and up, not rated; the words on the button", function()
    withBar(nil, function(spec, pane)
        -- red under: a menu made from the ratings stored, empty before the first read lands
        assertEqual(labels(FB.DimRows(spec, "rating")), "Any,5 stars,4 and up,3 and up,2 and up,1 and up,Not rated")
        assertEqual(pane.dims.rating.text:GetText(), "Rating: Any")
        FB.DimRows(spec, "rating")[3].onClick()
        assertEqual(HV.View("history").rating, 4)
        FB.Paint(pane, spec)
        assertEqual(pane.dims.rating.text:GetText(), "Rating: 4 and up")
        assertTrue(pane.dims.rating.inForce and FB.DimRows(spec, "rating")[3].selected)
        FB.DimRows(spec, "rating")[7].onClick()
        FB.Paint(pane, spec)
        assertEqual(pane.dims.rating.text:GetText(), "Rating: Not rated")
    end)
end)
