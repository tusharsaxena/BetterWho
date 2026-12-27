-- tests/test_modal.lua — modules/Modal.lua and the four windows made from it (BW-MODAL):
-- modules/Interactions.lua, modules/Whereabouts.lua, modules/TalentWindow.lua, modules/StatsWindow.lua. One at a time, over the
-- cards; Escape closes them alone; they follow their person and come down with the addon.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, CD = NS.Store, NS.CardData
local I, TW, SW, W = NS.Interactions, NS.TalentWindow, NS.StatsWindow, NS.Whereabouts
local DAY = 86400
local NOW = os.time({ year = 2026, month = 12, day = 24, hour = 12 })
local PLAYER = { name = "Dae'gun", realm = "Argent Dawn" }

local STATS = { t = NOW - 900, character = { { label = "Deaths", text = "12" } }, combat = {},
    instances = { { label = "Dungeons entered", text = "40", tip = "all of them" } },
    pvp = { { label = "Honorable kills", text = "289" } },
    primary = { { label = "Mining", text = "300", tip = "highest" } }, secondary = { { label = "Fishing", text = "150" } },
    bosses = { { name = "Sample boss", place = "Sample hall", n = 1203 }, { name = "Other boss", n = 1 } },
    bossSections = {
        { kind = "dungeon", label = "Dungeon bosses", bosses = { { name = "Sample boss", place = "Sample hall", n = 1203 },
            { name = "Other boss", n = 1 } } },
        { kind = "raid20", label = "Raid bosses", bosses = { { name = "Raid boss", place = "Sample lair", n = 2 } } },
        { kind = "raid40", label = "Bigger raid bosses", bosses = {} },
    },
    summary = { { label = "Deaths", text = "12" } } }

local function node(col, row, rank, max) return { col = col, row = row, rank = rank, max = max, spell = 100 + col, icon = 5 } end
local function talents()
    return { headline = "Warrior 6/2/0", t = NOW - 900, trees = {
        { name = "Arms", icon = 1, points = 6, nodes = { node(1, 1, 5, 5), node(2, 1, 0, 3), node(4, 7, 1, 2) } },
        { name = "Fury", icon = 2, points = 2, nodes = { node(1, 1, 2, 5) } },
        { name = "Protection", points = 0, nodes = { node(3, 2, 0, 1) } },
    } }
end

-- Each case: a fresh store with Dae'gun in it, a fixed clock, the readers' answers in `w.stats` and
-- `w.talents`, everything shut and put back after.
local function fresh(fn)
    return function()
        local before, realNow, realGroups = Store.Attach({}), CD.now, NS.Groups.now
        local realS, realT, realTip = NS.Statistics, NS.Talents, M.GameTooltip
        CD.now = function() return NOW end
        NS.Groups.now = CD.now
        Store.Record({ name = "Dae'gun", realm = "Argent Dawn", level = 60, class = "WARRIOR", zone = "Orgrimmar",
            source = "who", t = NOW - 90 * DAY })
        local w = { key = Store.Key("Dae'gun", "Argent Dawn"), stats = STATS, talents = talents(), ran = 0 }
        NS.Statistics = { For = function() return w.stats end, Number = realS.Number, NONE_TIP = realS.NONE_TIP,
            Rank = realS.Rank, RankEnds = realS.RankEnds }
        NS.Talents = { For = function() return w.talents end, }
        local ok, err = pcall(fn, w)
        if w.undo then w.undo() end
        for _, win in ipairs({ I, TW, SW, W }) do win.Close() end
        NS.Popup.Hide()
        NS.Window.Hide()
        NS.Statistics, NS.Talents, M.GameTooltip = realS, realT, realTip
        CD.now, NS.Groups.now = realNow, realGroups
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function group(key, start, secs, extra)
    Store.OpenGroup(PLAYER, start, { zone = "Blackrock Spire" })
    Store.CloseGroup(key, start + secs)
    local g = Store.Person(key).groups
    for k, v in pairs(extra or {}) do g[#g][k] = v end
end

local function specials() return table.concat(M.UISpecialFrames, ",") end

-- What Escape does (CloseSpecialWindows): every shown frame in the list is hidden, in one walk.
local function escape()
    local C, found = NS.Constants, false
    local frames = { [C.WINDOW.NAME] = NS.Window.Frame(), [C.POPUP.NAME] = NS.Popup.Frame(),
        BetterWhoInteractions = I.Frame(), BetterWhoStatistics = SW.Frame() }
    for _, name in ipairs(M.UISpecialFrames) do
        local f = frames[name]
        if f and f:IsShown() then
            f:Hide()
            f:__fire("OnHide")
            found = true
        end
    end
    return found
end

test("modal_open_close: they open for one person, one at a time, over both cards", fresh(function(w)
    assertTrue(I.Open(w.key))
    assertEqual(I.Key(), w.key)
    local f = I.Frame()
    assertEqual(f.title:GetText(), "Better Who · Interactions with Dae'gun")
    assertEqual(f:GetFrameStrata(), NS.Constants.LAYERS.STRATA.MODAL)
    assertTrue(SW.Open(w.key))
    assertFalse(I.IsShown(), "one at a time")
    assertEqual(SW.Frame().title:GetText(), "Better Who · Statistics of Dae'gun")
    assertTrue(TW.Open(w.key))
    assertEqual(TW.Frame().title:GetText(), "Better Who · Dae'gun · Warrior 6/2/0")
    TW.Frame().closeButton:__fire("OnClick", "LeftButton")
    assertFalse(TW.IsShown())
    for _, bad in ipairs({ "", 5 }) do assertFalse(I.Open(bad)) end
    assertFalse(I.Open(nil))
end))

test("modal_escape: Escape closes the window over the cards alone, and the next one what is under it", fresh(function(w)
    NS.MainWindow.ShowCard(w.key)
    NS.Popup.Show(w.key)
    local open = specials()
    local ways = { escape, function() I.Close() end }   -- not in the loop's own line: lizard misses a function there
    for _, close in ipairs(ways) do
        I.Open(w.key)
        SW.Open(w.key)
        I.Open(w.key)
        close()
        -- red under: the walk that hid it reaching the names it gave back
        assertFalse(I.IsShown())
        assertTrue(NS.Popup.IsShown() and NS.Window.IsShown(), "the cards stay")
        assertEqual(specials(), open, "each name back in its place")
    end
    assertTrue(escape())
    assertFalse(NS.Popup.IsShown(), "the next Escape is theirs")
    -- hidden with the whole interface and shown again, it still holds its place
    I.Open(w.key)
    I.Frame():__fire("OnHide")
    assertTrue(specials():find("BetterWhoInteractions", 1, true) ~= nil)
    I.Close()
    assertEqual(specials():find("BetterWhoUnder", 1, true), nil)
end))

test("modal_first_popup: a popup built while one is open closes it, so Escape never takes both", function()
    local own, m = T.enableAddon({})
    own.Store.Record({ name = "Dae'gun", realm = "Argent Dawn", zone = "Orgrimmar", source = "who", t = NOW })
    local key = own.Store.Key("Dae'gun", "Argent Dawn")
    assertTrue(own.Interactions.Open(key))
    assertTrue(own.Popup.Show(key))
    assertFalse(own.Interactions.IsShown())
    assertEqual(table.concat(m.UISpecialFrames, ","):find("BetterWhoInteractions", 1, true), nil)
end)

test("modal_first_window: the main window built while one is open closes it, so Escape never takes both", function()
    local own, m = T.enableAddon({})
    own.Store.Record({ name = "Dae'gun", realm = "Argent Dawn", zone = "Orgrimmar", source = "who", t = NOW })
    local key = own.Store.Key("Dae'gun", "Argent Dawn")
    assertTrue(own.Popup.Show(key))
    assertTrue(own.Interactions.Open(key, own.Popup))
    assertEqual(own.Window.Frame(), nil, "the window's first build is still to come")
    assertTrue(own.Window.Show())
    -- red under: both names in the list, and one Escape hides both frames
    assertFalse(own.Interactions.IsShown())
    assertTrue(own.Popup.IsShown())
    assertEqual(table.concat(m.UISpecialFrames, ","):find("BetterWhoInteractions", 1, true), nil)
end)

-- Press the link of the card part `id` on the window card, or on the popup.
local function pressLink(id, onPopup)
    local card = onPopup and NS.Popup.Frame() or NS.Window.Frame().cardHost.card
    card.sections[id].link:__fire("OnClick", "LeftButton")
end

test("modal_owner: each goes with the card it was opened from, and stays when the other one closes", fresh(function(w)
    for id, win in pairs({ interactions = I, talents = TW, statistics = SW, whereabouts = W }) do
        NS.MainWindow.ShowCard(w.key)
        NS.Popup.Show(w.key)
        pressLink(id)
        assertTrue(win.IsShown(), id)
        NS.Popup.Hide()
        assertTrue(win.IsShown(), id .. " is the window's, not the popup's")
        NS.Window.Hide()
        assertFalse(win.IsShown(), id .. " closes with the window")

        NS.MainWindow.ShowCard(w.key)
        NS.Popup.Show(w.key)
        pressLink(id, true)
        NS.Window.ToggleFold()
        NS.Window.ToggleFold()
        NS.Window.Hide()
        assertTrue(win.IsShown(), id .. " is the popup's, not the window's")
        NS.Popup.Hide()
        assertFalse(win.IsShown(), id .. " closes with the popup")
    end
end))

test("modal_owner_fold: folding the window closes the one its card opened; its filters keep the owner, another card's link moves it", fresh(function(w)
    NS.MainWindow.ShowCard(w.key)
    pressLink("interactions")
    I.Frame().filters.contact:__fire("OnClick", "LeftButton")
    NS.Window.ToggleFold()
    -- red under: a repaint from its own buttons that forgets who opened it
    assertFalse(I.IsShown())
    NS.Window.ToggleFold()
    pressLink("interactions")
    NS.Popup.Show(w.key)
    pressLink("interactions", true)
    I.Frame().filters.all:__fire("OnClick", "LeftButton")
    NS.Window.Hide()
    assertTrue(I.IsShown(), "opened again from the popup, it is the popup's")
    -- hidden with the whole interface, the popup is still open
    NS.Popup.Frame():__fire("OnHide")
    assertTrue(I.IsShown())
    NS.Popup.Frame():Hide()
    NS.Popup.Frame():__fire("OnHide")
    assertFalse(I.IsShown(), "hidden by anything but its own close")
end))

test("modal_follows: a change to its person repaints it, nobody else's does, and a forgotten person closes it", fresh(function(w)
    I.Open(w.key)
    local real, reads = CD.Interactions, 0
    CD.Interactions = function(k) reads = reads + 1 return real(k) end
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, Store.Key("Other", "Argent Dawn"))
    local others = reads
    group(w.key, NOW - DAY, 3600)
    CD.Interactions = real
    assertEqual(others, 0)
    assertEqual(#I.Frame().table.items, 1, "the new group is listed")
    assertEqual(I.Frame().count:GetText(), "1 group")
    Store.Forget(w.key)
    assertFalse(I.IsShown())
end))

test("modal_stand_down: it comes down with the addon, and does not open while it is down", fresh(function(w)
    I.Open(w.key)
    for _, step in ipairs(NS.STAND_DOWN) do step() end
    assertFalse(I.IsShown())
    local real, said = NS.StoodDownRefusal, NS.Print
    NS.StoodDownRefusal, NS.Print = function() return "off" end, function() end
    local ok = I.Open(w.key)
    NS.StoodDownRefusal, NS.Print = real, said
    assertFalse(ok)
end))

-- The tooltip a hover over `frame` calls: { hyperlink, spell, lines }.
local function hover(frame)
    local got = { lines = {} }
    M.GameTooltip = setmetatable({
        SetHyperlink = function(_, v) got.hyperlink = v end,
        SetSpellByID = function(_, v) got.spell = v end,
        AddLine = function(_, v) got.lines[#got.lines + 1] = v end,
    }, { __index = function() return function() end end })
    frame:__fire("OnEnter")
    frame:__fire("OnLeave")
    return got
end

-- Run `fn` with every one of `frames` keeping where it is put, `at` = { x, y }, and its `size` = { w, h }.
local function placed(frames, fn)
    for _, f in pairs(frames) do
        rawset(f, "SetPoint", function(self, _, _, _, x, y) self.at = { x, y } end)
        rawset(f, "SetSize", function(self, width, height) self.size = { width, height } end)
    end
    fn()
    for _, f in pairs(frames) do rawset(f, "SetPoint", nil) rawset(f, "SetSize", nil) end
end

-- The lines a window's list draws, the `n` cells (4) of each joined by "|".
local function drawn(f, n)
    local out = {}
    for i, row in ipairs(f.list.rows) do
        if row:IsShown() then
            local cells = {}
            for c = 1, n or 4 do cells[c] = row.cells[c]:GetText() end
            out[i] = table.concat(cells, "|")
        end
    end
    return out
end

-- Two groups, a talk, a duel and a trade; the list measures its viewport for its pool of rows.
local function history(w)
    group(w.key, NOW - 400 * DAY, 1800)
    group(w.key, NOW - 2 * DAY, 3840)
    local g = Store.Person(w.key).groups
    g[1].zone, g[2].sub = nil, "The Rookery"
    local rook = { zone = "Blackrock Spire", sub = "The Rookery" }
    for i, c in ipairs({ { 600, "whisper", true }, { 660, "whisper", false }, { 700, "whisper", false },
        { 900, "duel", false }, { 1000, "trade", true } }) do
        Store.AddContact(PLAYER, { t = NOW - 2 * DAY + c[1], kind = c[2], out = c[3], zone = i < 5 and rook.zone, sub = rook.sub })
    end
    I.Open(w.key)
    I.Frame().list.frame:__setGeom(690, 200)
    I.Frame().list:Resize()
end

test("interactions_rows: newest first with date, place and details, an older entry with a dash", fresh(function(w)
    history(w)
    local f = I.Frame()
    assertEqual(f.count:GetText(), "2 groups · 3 contacts")
    local lines = drawn(f)
    assertEqual(#lines, 5)
    assertEqual(lines[1], "22 Dec 12:16|Trade|Trade opened|-")
    assertEqual(lines[2], "22 Dec 12:15|Duel|They asked you to a duel|Blackrock Spire · The Rookery")
    assertEqual(lines[3], "22 Dec 12:10|Whisper|1 sent, 2 received|Blackrock Spire · The Rookery")
    assertEqual(lines[4], "22 Dec 12:00|Grouped|Blackrock Spire · 1 h 4 min|Blackrock Spire · The Rookery")
    assertEqual(lines[5], os.date("%d %b %Y %H:%M", NOW - 400 * DAY) .. "|Grouped|Unknown zone · 30 min|-", "no place kept")
    assertTrue(NS.Tip.Read(f.list.rows[4]):find("The Rookery", 1, true) ~= nil, "a cut line reads whole on hover")
end))

test("interactions_filter: each choice lists its own with its count, Seen is never under All, another person starts at All", fresh(function(w)
    history(w)
    local f = I.Frame()
    local function pick(id)
        f.filters[id]:__fire("OnClick", "LeftButton")
        return drawn(f)
    end
    assertEqual(#pick("group"), 2)
    assertEqual(f.count:GetText(), "2 groups")
    assertEqual(#pick("contact"), 3)
    assertEqual(f.count:GetText(), "3 contacts")
    Store.Record({ name = "Dae'gun", realm = "Argent Dawn", level = 61, guild = "Hush", zone = "Durotar", subzone = "Razor Hill",
        source = "nameplate", t = NOW - 3 * DAY })
    local seen = pick("seen")
    assertEqual(#seen, 2)
    assertEqual(f.count:GetText(), "2 sightings")
    assertEqual(seen[1], "21 Dec 12:00|Nameplate|Level 61 · Hush|Durotar · Razor Hill")
    assertEqual(seen[2]:match("|(.*)$"), "/who|Level 60|Orgrimmar")
    assertEqual(#pick("all"), 5)
    pick("seen")
    Store.Record({ name = "Zul", realm = "Argent Dawn", zone = "Durotar", source = "who", t = NOW })
    I.Open(Store.Key("Zul", "Argent Dawn"))
    assertEqual(f.empty:GetText(), "No groups or contact with this player yet")
    assertEqual(f.count:GetText(), "")
    pick("contact")
    assertEqual(f.empty:GetText(), "No contact with this player yet")
    I.Open(w.key)
    assertEqual(#drawn(f), 5)
end))

test("whereabouts_rows: every kept sighting newest first, its level where it changed, and since when", fresh(function(w)
    local function see(days, level, zone, sub, source)
        Store.Record({ name = "Dae'gun", realm = "Argent Dawn", level = level, zone = zone, subzone = sub, source = source,
            t = NOW - days * DAY })
    end
    see(9, 60, "Durotar", "Razor Hill", "target")
    see(5, 61, "Durotar", nil, "mouseover")
    see(4, nil, "Ashenvale", "Astranaar", "group")
    see(3, 61, "Westfall", nil, "inspect")
    assertTrue(W.Open(w.key))
    local f = W.Frame()
    assertEqual(f.title:GetText(), "Better Who · Whereabouts of Dae'gun")
    f.list.frame:__setGeom(690, 200)
    f.list:Resize()
    local lines = drawn(f, 5)
    assertEqual(#lines, 5)
    assertEqual(lines[1], "21 Dec 12:00|Westfall|-|Inspect|")
    assertEqual(lines[2], "20 Dec 12:00|Ashenvale|Astranaar|Group|")
    -- red under: a level the source could not read taken for a change
    assertEqual(lines[3], "19 Dec 12:00|Durotar|-|Mouseover|61")
    assertEqual(lines[4], "15 Dec 12:00|Durotar|Razor Hill|Target|")
    assertEqual(f.kept:GetText(), "5 sightings kept, since " .. os.date("%d %b %Y", NOW - 90 * DAY))
    see(1, 61, "Felwood", nil, "who")
    assertEqual(#drawn(f, 5), 6, "it follows")
    -- nothing kept: nothing to open
    local bare = Store.OpenGroup({ name = "Zul", realm = "Argent Dawn" }, NOW, {})
    assertFalse(W.Open(bare))
end))

test("talentwindow_grid: the trees side by side, each talent in its place with its rank and tooltip", fresh(function(w)
    TW.Open(w.key)
    local f = TW.Frame()
    assertEqual(f.note:GetText(), "")
    assertEqual(f.age:GetText(), "inspected 15 min ago")
    placed(f.trees, function() TW.Open(w.key) end)
    assertTrue(f.trees[1].at[1] < f.trees[2].at[1] and f.trees[2].at[1] < f.trees[3].at[1])
    assertEqual(f.trees[1].name:GetText() .. f.trees[1].points:GetText(), "Arms6")
    local c = f.cells
    assertEqual(#c, 5)
    assertEqual(c[1].rank:GetText() .. " " .. c[2].rank:GetText() .. " " .. c[3].rank:GetText(), "5/5 0/3 1/2")
    assertTrue(c[2].icon:GetAlpha() < 1 and c[1].icon:GetAlpha() == 1, "dimmed at none")
    placed(c, function() TW.Open(w.key) end)
    local x1, y1, x2, y2, x3, y3 = c[1].at[1], c[1].at[2], c[2].at[1], c[2].at[2], c[3].at[1], c[3].at[2]
    assertTrue(x1 < x2 and x2 < x3 and y1 == y2 and y3 < y1)
    assertTrue(-y3 + c[3].size[2] <= f.trees[1].size[2], "the last row is inside the tree")
    assertTrue(x3 + c[3].size[1] <= f.trees[1].size[1])
    local tip = hover(c[1])
    assertEqual(tip.spell, 101)
    assertEqual(tip.lines[1], "Rank 5 of 5")
    -- fewer trees and talents: what is left over is hidden
    w.talents.trees = { w.talents.trees[2] }
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, w.key)
    assertFalse(f.trees[2]:IsShown() or f.cells[2]:IsShown())
end))

test("talentwindow_fit: Retail's wide trees keep a readable cell and every talent inside its tree", function()
    -- half columns: a row's talents stand two apart, the rows between shifted by one
    local wide, hero = {}, {}
    for row = 1, 10 do
        for col = 1 + row % 2, 17, 2 do wide[#wide + 1] = node(col + 3, row, 1, 1) end
    end
    for row = 1, 5 do hero[row] = node(row % 3 + 1, row, 1, 1) end
    local grids = { TW.Grid(wide), TW.Grid(wide), TW.Grid(hero) }
    assertEqual(grids[1].col, 4)
    assertEqual(grids[1].apart, 2)
    local widths, size, steps = TW.Fit(grids, 736, 340)
    local sum = 0
    for i, g in ipairs(grids) do
        sum = sum + widths[i]
        assertTrue((g.cols - 1) * steps[i] + size <= widths[i] - 16, "tree " .. i)
        assertTrue(steps[i] * g.apart >= size + 6.9, "no two touch in tree " .. i)
        assertTrue(g.rows * (size + 7) - 7 <= 340)
    end
    -- red under: every half column given a whole cell
    assertTrue(sum + 16 <= 736 and size >= 20, tostring(size))
end)

test("talentwindow_no_layout: the split alone says the talents are read at the next inspect; nothing read, no window", fresh(function(w)
    for _, t in ipairs(w.talents.trees) do t.nodes = {} end
    assertTrue(TW.Open(w.key))
    local f = TW.Frame()
    assertEqual(f.note:GetText(), "The individual talents are read at the next inspect.")
    assertTrue(f.trees[3]:IsShown())
    w.talents = nil
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, w.key)
    assertFalse(TW.IsShown())
    assertFalse(TW.Open(w.key))
end))

test("statswindow_sections: two columns of the sections there are, dungeon and raid bosses with their place and count", fresh(function(w)
    SW.Open(w.key)
    local f = SW.Frame()
    local s = f.sections
    assertTrue(s.character:IsShown() and s.pvp:IsShown() and s.instances:IsShown() and s.professions:IsShown())
    assertEqual(s.dungeon.title:GetText() .. "/" .. s.raid20.title:GetText(), "Dungeon bosses/Raid bosses")
    assertTrue(s.combat == nil, "nothing in it")
    assertEqual(s.dungeon.aside:GetText(), "2 bosses")
    assertEqual(s.raid20.aside:GetText(), "1 boss")
    -- red under: a heading over nothing
    assertTrue(s.raid40:IsShown())
    assertEqual(s.raid40.pairs[1].k:GetText(), "No kills known")
    assertEqual(NS.Tip.Read(s.raid40.pairs[1]), NS.Statistics.NONE_TIP)
    assertEqual(s.raid40.aside:GetText() or "", "")
    local row = s.dungeon.pairs[1]
    assertTrue(row.k:GetText():find("Sample boss", 1, true) ~= nil and row.k:GetText():find("· Sample hall", 1, true) ~= nil)
    assertEqual(row.v:GetText(), "1,203")
    assertEqual(NS.Tip.Read(row), "Sample boss · Sample hall")
    -- the professions under their two headings
    local lines = {}
    for i, r in ipairs(s.professions.pairs) do lines[i] = r.k:GetText():gsub("|c%x%x%x%x%x%x%x%x(.-)|r", "%1") .. "=" .. r.v:GetText() end
    assertEqual(table.concat(lines, ","), "Primary=,Mining=300,Secondary=,Fishing=150")
    assertEqual(NS.Tip.Read(s.professions.pairs[2]), "highest")
    placed(s, function() SW.Open(w.key) end)
    assertTrue(s.professions.at[1] > s.character.at[1])
    assertTrue(s.dungeon.at[2] < s.professions.at[2] and s.raid20.at[2] < s.dungeon.at[2], "one under the other")
    assertTrue(s.pvp.at[2] < s.character.at[2] and s.instances.at[2] < s.pvp.at[2])
    assertEqual(f.age:GetText(), "inspected 15 min ago")
    -- one side empty: the other takes the width
    local half = s.character.size[1]
    w.stats = { t = NOW, character = STATS.character }
    placed(s, function() NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, w.key) end)
    assertTrue(s.character.size[1] > 1.5 * half)
    assertFalse(s.dungeon:IsShown())
    -- a long list scrolls, by the wheel, to its end
    local skills = {}
    for i = 1, 60 do skills[i] = { label = "Skill " .. i, text = tostring(i) } end
    w.stats = { t = NOW, secondary = skills }
    f.scroller.scroll:__setGeom(716, 380)
    SW.Open(w.key)
    for _ = 1, 40 do f.scroller.scroll:__fire("OnMouseWheel", -1) end
    assertEqual(f.scroller.scroll:GetVerticalScroll(), f.scroller.contentH - 380)
    assertTrue(f.scroller.thumb:IsShown())
    w.stats = { character = {}, secondary = {} }
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, w.key)
    assertFalse(SW.IsShown(), "not one line")
end))
