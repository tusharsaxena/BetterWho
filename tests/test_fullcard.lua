-- tests/test_fullcard.lua: the full card (modules/Popup.lua) in two columns, its button to History, and the
-- profession rows both cards draw: the icon, the rank and the bar out of the client's highest skill.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, CD, Popup, Statistics = NS.Store, NS.CardData, NS.Popup, NS.Statistics
local C = NS.Constants
local NOW = os.time({ year = 2026, month = 12, day = 24, hour = 12 })
local ME = { name = "Dae'gun", realm = "Argent Dawn" }
local SWORD = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r"

local function seen()
    Store.Record({ name = ME.name, realm = ME.realm, level = 60, race = "Orc", class = "WARRIOR", zone = "Orgrimmar",
        source = "who", t = NOW - 86400 })
    return Store.Key(ME.name, ME.realm)
end

local function inspect(over)
    local got = { t = NOW, ilvl = 61, items = { [16] = SWORD } }
    for k, v in pairs(over or {}) do got[k] = v end
    Store.SetInspect(ME, got)
end

local TREES = { trees = { { name = "Arms", points = 31 }, { name = "Fury", points = 20 }, { name = "Protection", points = 0 } } }
-- Engineering, Enchanting, First Aid, Cooking, Fishing and a craft never learned
local SKILLS = { [1544] = 135, [1535] = 60, [281] = 300, [1524] = 225, [1519] = 150, [1532] = 0, [1197] = 12 }

local watched   -- the card's frame, while `watch` keeps what it is sized to and placed at

local function fresh(fn)
    return function()
        local before, realNow = Store.Attach({}), CD.now
        CD.now = function() return NOW end
        NS.db.profile.popup = nil
        local ok, err = pcall(fn)
        Popup.Hide()
        if watched then
            for _, k in ipairs({ "SetWidth", "SetPoint", "w", "x" }) do rawset(watched, k, nil) end
            watched = nil
        end
        NS.Window.Hide()
        NS.MainWindow.ClearCard()
        NS.db.profile.popup = nil
        CD.now = realNow
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

-- Every section on show at a repaint: { [id] = { x, y, w, h } }, `w` nil for one that spans its parent.
local function places(card, key)
    local at = {}
    for id, sec in pairs(card.sections) do
        at[id] = {}
        rawset(sec, "SetPoint", function(_, point, _, _, x, y)
            if point == "TOPLEFT" then at[id].x, at[id].y = x, -y else at[id].spans = true end
        end)
        rawset(sec, "SetWidth", function(_, w) at[id].w = w end)
        rawset(sec, "SetHeight", function(_, h) at[id].h = h end)
    end
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, key)
    for id, sec in pairs(card.sections) do
        rawset(sec, "SetPoint", nil)
        rawset(sec, "SetWidth", nil)
        rawset(sec, "SetHeight", nil)
        if not sec:IsShown() then at[id] = nil end
    end
    return at
end

-- The card's frame with what it was last sized to and placed at kept: `f.w` and `f.x` (the mock's frames answer
-- neither); taken off again by `fresh`.
local function watch()
    local f = Popup.Frame()
    watched = f
    rawset(f, "SetWidth", function(self, w) rawset(self, "w", w) end)
    rawset(f, "SetPoint", function(self, _, _, _, x) rawset(self, "x", x) end)
    return f
end

test("fullcard_two_columns: gear across, two columns under it, the note and the buttons across", fresh(function()
    local key = seen()
    inspect(TREES)
    Store.SetStatistics(ME, { t = NOW, values = SKILLS })
    Popup.Show(key)
    local f = watch()
    local at, half = places(f, key), (C.POPUP.WIDE - 2) / 2
    assertEqual(f.w, C.POPUP.WIDE)
    for _, id in ipairs({ "gear", "note", "actions" }) do assertTrue(at[id].spans and at[id].x == 0, id .. " spans") end
    for _, id in ipairs({ "talents", "professions", "whereabouts" }) do
        assertEqual(("%s %s %s"):format(id, at[id].x, tostring(at[id].w)), ("%s 0 %s"):format(id, half))
    end
    for _, id in ipairs({ "statistics", "interactions" }) do
        assertEqual(("%s %s %s"):format(id, at[id].x, tostring(at[id].w)), ("%s %s %s"):format(id, half, half))
    end
    -- red under: the right column started under the left one, or the note over the longer column's end
    assertEqual(at.talents.y, at.statistics.y, "both start together")
    assertTrue(at.talents.y < at.professions.y and at.professions.y < at.whereabouts.y)
    for _, id in ipairs({ "whereabouts", "interactions" }) do
        assertTrue(at.note.y >= at[id].y + at[id].h, "the note is under " .. id)
    end
    -- the gear on one line
    local xs, ys, across, down = {}, {}, 0, 0
    for _, b in ipairs(f.sections.gear.cells) do
        rawset(b, "SetPoint", function(_, _, _, _, x, y)
            if not xs[x] then xs[x], across = true, across + 1 end
            if not ys[y] then ys[y], down = true, down + 1 end
        end)
    end
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, key)
    for _, b in ipairs(f.sections.gear.cells) do rawset(b, "SetPoint", nil) end
    assertEqual(down, 1, "one line of gear")
    assertEqual(across, #NS.Inspect.GEAR_SLOTS, "each slot in its own place")
end))

test("fullcard_narrow: with one column's worth to show it is one column, and widens as the inspect lands", fresh(function()
    local key = seen()
    Popup.Show(key)
    local f = watch()
    assertTrue(places(f, key).whereabouts.spans)
    assertEqual(f.w, C.POPUP.WIDTH, "not inspected")
    -- red under: half a card left empty for a player with talents alone
    inspect(TREES)
    assertEqual(f.w, C.POPUP.WIDTH, "talents and nothing to stand beside them")
    Store.SetStatistics(ME, { t = NOW, values = SKILLS })
    assertEqual(f.w, C.POPUP.WIDE, "open, and read in full")
    Popup.Show(Store.Key("Nobody", ME.realm))
    assertEqual(f.w, C.POPUP.WIDTH, "a stranger")
    assertTrue(places(f, Popup.Key()).note.spans)
end))

test("fullcard_widens_on_screen: one that grows wide at the screen's right edge is moved back onto it", fresh(function()
    local key = seen()
    NS.db.profile.popup = { point = { "TOPLEFT", "BOTTOMLEFT", 1500, 700 } }
    local w, h = rawget(M.UIParent, "GetWidth"), rawget(M.UIParent, "GetHeight")
    rawset(M.UIParent, "GetWidth", function() return 1920 end)
    rawset(M.UIParent, "GetHeight", function() return 1080 end)
    local ok, err = pcall(function()
        Popup.Show(key)
        Popup.Hide()
        local f = watch()
        rawset(f, "GetScale", function() return 1 end)
        Popup.Show(key)
        assertEqual(f.x, 1500)
        inspect(TREES)
        Store.SetStatistics(ME, { t = NOW, values = SKILLS })
        -- red under: a wide card hanging off the screen
        assertEqual(f.x, 1920 - C.POPUP.WIDE)
        assertEqual(NS.db.profile.popup.point[3], 1500, "where it was dropped is kept")
        rawset(f, "GetScale", nil)
    end)
    rawset(M.UIParent, "GetWidth", w)
    rawset(M.UIParent, "GetHeight", h)
    if not ok then error(err, 0) end
end))

test("fullcard_drag: one that widens while it is dragged is left under the cursor", fresh(function()
    local key = seen()
    Popup.Show(key)
    local f = watch()
    f.titleBar:__fire("OnDragStart")
    rawset(f, "x", nil)
    inspect(TREES)
    Store.SetStatistics(ME, { t = NOW, values = SKILLS })
    assertEqual(f.w, C.POPUP.WIDE)
    -- red under: the card put back at its old place in the middle of a drag
    assertEqual(f.x, nil)
    f.titleBar:__fire("OnDragStop")
    assertFalse(f.dragging)
end))

test("fullcard_history_pane: the card in the window stays one column", fresh(function()
    local key = seen()
    inspect(TREES)
    Store.SetStatistics(ME, { t = NOW, values = SKILLS })
    NS.MainWindow.ShowCard(key)
    for id, at in pairs(places(NS.Window.Frame().cardHost.card, key)) do
        assertTrue(at.spans and at.x == 0, id)
    end
end))

test("fullcard_open_history: Open in History shows the player on the History tab from any tab", fresh(function()
    local key = seen()
    for _, tab in ipairs({ "search", "guilds", "insights", "history" }) do
        NS.MainWindow.Open(tab)
        Popup.Show(key)
        local open = Popup.Frame().actions.buttons.open
        assertEqual(open.text:GetText(), "Open in History")
        open:__fire("OnClick", "LeftButton")
        -- red under: the card on the tab that was open last
        assertEqual(NS.MainWindow.ActiveTab(), "history", tab)
        assertEqual(NS.MainWindow.CardKey(), key, tab)
        assertFalse(Popup.IsShown())
    end
end))

-- ── the profession rows ─────────────────────────────────────────────────────────────────────

test("profession_ranks: a skill's rank by its number, at and past every step, on WoW Forever alone", function()
    local got = {}
    for _, n in ipairs({ 1, 75, 76, 150, 151, 225, 226, 300, 310 }) do got[#got + 1] = tostring((Statistics.Rank(n))) end
    assertEqual(table.concat(got, " "), T.forever
        and "Apprentice Apprentice Journeyman Journeyman Expert Expert Artisan Artisan Artisan"
        or ("nil "):rep(9):sub(1, -2))
    assertEqual(select(2, Statistics.Rank(10)), T.forever and 300 or nil)
end)

test("profession_icons: every profession the client has draws the client's own icon", function()
    for _, row in ipairs(Statistics.Config().rows) do
        if row.section == "primary" or row.section == "secondary" then
            -- WoW Forever has no Inscription
            if not (T.forever and row.id == 1539) then assertEqual(type(row.icon), "number", row.label) end
        end
    end
end)

test("profession_rows: icon, name, rank and skill on both cards, the learned ones alone", fresh(function()
    local key = seen()
    inspect()
    Store.SetStatistics(ME, { t = NOW, values = SKILLS })
    NS.MainWindow.ShowCard(key)
    Popup.Show(key)
    for name, card in pairs({ pane = NS.Window.Frame().cardHost.card, full = Popup.Frame() }) do
        local sec, got = card.sections.professions, {}
        assertTrue(sec:IsShown(), name)
        for _, r in ipairs(sec.rows) do
            if r:IsShown() then
                got[#got + 1] = r.name:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. "=" .. r.points:GetText()
                assertTrue(r.icon:IsShown(), name)
                assertEqual(r.track:IsShown(), T.forever == true, "a bar only where the highest skill is known")
            end
        end
        -- red under: a row for Blacksmithing, which was never learned (0)
        assertEqual(table.concat(got, ", "), T.forever
            and "Engineering Journeyman=135 / 300, Enchanting Apprentice=60 / 300, First Aid Artisan=300 / 300, "
                .. "Cooking Expert=225 / 300, Fishing Journeyman=150 / 300"
            or "Engineering=135, Enchanting=60, First Aid=300, Cooking=225, Fishing=150", name)
        assertEqual(#(sec.rows[1].marks or {}), T.forever and 3 or 0, "a mark at each rank's end")
        local tip = NS.Tip.Read(sec.rows[1])
        assertTrue(tip:find("Engineering", 1, true) and tip:find("may still be listed", 1, true) ~= nil, tip)
    end
end))

test("profession_none: with no profession learned the section is left out", fresh(function()
    local key = seen()
    inspect()
    Store.SetStatistics(ME, { t = NOW, values = { [1532] = 0, [1519] = 0, [1197] = 12 } })
    Popup.Show(key)
    assertFalse(Popup.Frame().sections.professions:IsShown())
    assertTrue(Popup.Frame().sections.statistics:IsShown())
end))
