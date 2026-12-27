-- tests/test_gearwindow.lua — modules/GearWindow.lua, the window behind See gear, with core/CompatModel.lua: every slot in its
-- place with its item's name and level, whose picture stands in the middle, an item that loads late, and what is
-- never asked of the client.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, CD, GW, Compat = NS.Store, NS.CardData, NS.GearWindow, NS.Compat
local NOW = os.time({ year = 2026, month = 12, day = 24, hour = 12 })
local PLAYER = { name = "Dae'gun", realm = "Argent Dawn", level = 60 }
local CV = NS.CardView
local OWN = "Shown on your character"

-- The words of `fs` without their colors.
local function plain(fs) return (fs:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

local function link(id, name, hex) return ("|c%s|Hitem:%d::::::::60:::::|h[%s]|h|r"):format(hex or "ffa335ee", id, name) end
local HELM, SWORD, RING = link(12640, "Sample Helm"), link(19019, "Sample Blade"), link(13965, "Sample Ring", "ff0070dd")

local function inspect(items, over)
    local slots = {}
    for _, slot in ipairs(NS.Inspect.GEAR_SLOTS) do slots[slot] = items[slot] and "item" or "empty" end
    local d = { t = NOW - 120, ilvl = 61.4, items = items, slots = slots }
    for k, v in pairs(over or {}) do d[k] = v end
    Store.SetInspect(PLAYER, d)
end

-- What the picture was asked for, in order: "unit player", "undress", "wear 12640", "wear 19019 MAINHANDSLOT".
local function spy(model, log, refuses)
    local over = {
        SetUnit = function(_, unit) log[#log + 1] = "unit " .. unit; return not refuses[unit] end,
        Undress = function() log[#log + 1] = "undress" end,
        TryOn = function(_, l, hand) log[#log + 1] = "wear " .. l:match("item:(%d+)") .. (hand and " " .. hand or "") end,
    }
    for k, v in pairs(over) do rawset(model, k, v) end
    return function() for k in pairs(over) do rawset(model, k, nil) end end
end

-- Each case: a fresh store with Dae'gun in it, a fixed clock and an item cache of its own (`w.cold`, the ids not
-- held yet; `w.asked`, the ids asked for); everything shut and put back after.
local function fresh(fn)
    return function()
        local before, realNow, realGroups, item = Store.Attach({}), CD.now, NS.Groups.now, M.C_Item
        CD.now = function() return NOW end
        NS.Groups.now = CD.now
        Store.Record({ name = "Dae'gun", realm = "Argent Dawn", level = 60, class = "WARRIOR", source = "who", t = NOW - 86400 })
        local w = { key = Store.Key("Dae'gun", "Argent Dawn"), cold = {}, asked = {}, log = {}, refuses = {} }
        M.C_Item = setmetatable({
            IsItemDataCachedByID = function(id) return not w.cold[id] end,
            RequestLoadItemDataByID = function(id) w.asked[#w.asked + 1] = id end,
            GetDetailedItemLevelInfo = function(l)
                local id = tonumber(l:match("item:(%d+)"))
                return not w.cold[id] and id % 100 or nil
            end,
        }, { __index = item })
        inspect({ [1] = HELM })
        GW.Open(w.key)   -- built, so its model can be listened to
        GW.Close()
        GW.Frame().posed = nil
        local undo = spy(GW.Frame().model, w.log, w.refuses)
        local ok, err = pcall(fn, w)
        undo()
        for u in pairs(M.__units) do M.__units[u] = nil end
        GW.Close()
        NS.Popup.Hide()
        NS.Window.Hide()
        NS.MainWindow.ClearCard()
        M.C_Item, CD.now, NS.Groups.now = item, realNow, realGroups
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function near(over)
    local u = { name = "Dae'gun", realm = "Argent Dawn", guid = "Player-1-0A", level = 60, class = "Warrior",
        classToken = "WARRIOR", player = true, visible = true }
    for k, v in pairs(over or {}) do u[k] = v end
    return u
end

local function said(w)
    local s = table.concat(w.log, ", ")
    for i = #w.log, 1, -1 do w.log[i] = nil end
    return s
end

test("gearwindow_slots: every slot in the place the game's window gives it, with its item's name, slot and level", fresh(function(w)
    inspect({ [1] = HELM, [16] = SWORD, [11] = RING }, { slots = { [1] = "item", [16] = "item", [11] = "item", [2] = "empty", [3] = "pending" } })
    assertTrue(GW.Open(w.key))
    local f = GW.Frame()
    -- red under: the gear grid's cells alone, with the names only on hover
    assertEqual(f.rows[1].name:GetText() .. "/" .. plain(f.rows[1].info), "Sample Helm/Head · 40")
    assertEqual(f.rows[16].name:GetText() .. "/" .. plain(f.rows[16].info), "Sample Blade/Main hand · 19")
    assertEqual(plain(f.rows[2].info), "Neck: empty")
    assertEqual(plain(f.rows[3].info), "Shoulders: not loaded yet")
    assertEqual(plain(f.rows[5].info), "Chest: not known")
    assertEqual(f.rows[2].name:GetText() or "", "")
    assertEqual(f.level:GetText() .. "/" .. f.age:GetText(), "Item level 61/inspected 2 min ago")
    -- places: head down to wrists on the left, hands down to the trinkets on the right, the weapons under both
    local at, shown = {}, 0
    for slot, r in pairs(f.rows) do
        rawset(r, "SetPoint", function(_, _, _, _, x, y) at[slot] = { x, y } end)
        if r:IsShown() then shown = shown + 1 end
    end
    GW.Open(w.key)
    for _, r in pairs(f.rows) do rawset(r, "SetPoint", nil) end
    assertEqual(shown, #NS.Inspect.GEAR_SLOTS)
    assertTrue(at[1][1] == 0 and at[9][1] == 0 and at[9][2] < at[5][2] and at[5][2] < at[15][2])
    assertTrue(at[10][1] == at[14][1] and at[10][1] > at[1][1] + 300 and at[14][2] < at[13][2])
    assertTrue(at[16][2] < at[14][2] and at[17][2] == at[16][2] and at[16][1] < at[17][1])
    assertEqual(at[18] ~= nil, T.forever == true, "the ranged slot is WoW Forever's")
    -- the item's own tooltip, on its words as on its icon
    local real, asked = M.GameTooltip.SetHyperlink, nil
    M.GameTooltip.SetHyperlink = function(_, l) asked = l end
    f.rows[1]:__fire("OnEnter")
    M.GameTooltip.SetHyperlink = real
    assertEqual(asked, HELM)
    assertTrue(NS.Tip.Read(f.rows[2]):find("Neck: empty", 1, true) ~= nil)
    -- an item taken off: nothing of it stays
    inspect({ [16] = SWORD })
    assertEqual(f.rows[1].name:GetText() .. "/" .. plain(f.rows[1].info), "/Head: empty")
    assertEqual(f.rows[1].link, nil)
end))

test("gearwindow_header: who it is, as the card's header has them, and the figures with a tooltip each", fresh(function(w)
    GW.Open(w.key)
    local f = GW.Frame()
    assertEqual(f.title:GetText(), "Better Who · Gear")
    -- red under: a window that says who it is about in its title bar alone
    assertTrue(f.header.name:GetText():find("Dae'gun", 1, true) ~= nil and f.header.line:GetText():find("60", 1, true) ~= nil)
    assertFalse(f.header.stars:IsShown() or f.header.lock:IsShown())
    -- red under: figures in the header with nothing on hover
    for _, id in ipairs({ "level", "age" }) do assertTrue(NS.Tip.Read(f[id].over) ~= nil, id) end
    assertTrue(NS.Tip.Read(f.middle) ~= nil and NS.Tip.Read(f.header) ~= nil)
end))

test("gearwindow_words: a slot's three lines stand apart, on the right as on the left", fresh(function(w)
    inspect({ [1] = HELM, [10] = RING })
    GW.Open(w.key)
    for _, slot in ipairs({ 1, 10 }) do
        local r, ys = GW.Frame().rows[slot], {}
        for i, fs in ipairs({ r.name, r.info, r.enchant }) do
            local mine
            for n = 1, fs:GetNumPoints() do
                local _, _, _, _, y = fs:GetPoint(n)
                -- red under: a line's two ends at two heights, which the client draws over the line above it
                assertEqual(y, mine or y, slot .. " line " .. i)
                mine = y
            end
            ys[i] = mine
        end
        assertTrue(ys[1] - ys[2] >= CV.LINE and ys[2] - ys[3] >= CV.LINE, slot)
    end
end))

-- An item with the enchant `id`.
local function enchanted(item, id, name) return ("|cffa335ee|Hitem:%d:%d:::::::60:::::|h[%s]|h|r"):format(item, id, name) end

test("gearwindow_enchant: the enchant by name, and Not enchanted where one is missing", fresh(function(w)
    local real, enum, line = M.C_TooltipInfo, M.Enum.TooltipDataLineType, M.ENCHANTED_TOOLTIP_LINE
    M.Enum.TooltipDataLineType = { ItemEnchantmentPermanent = 15 }
    M.ENCHANTED_TOOLTIP_LINE = "Enchanted: %s"
    M.C_TooltipInfo = { GetHyperlink = function(l)
        local id = l:match("item:%d+:(%d+)")
        local words = ({ ["9000001"] = "Enchanted: Sample Fire", ["9000002"] = "Sample Stats +4" })[id]
        return { lines = { { leftText = "An item", type = 0 }, words and { leftText = words, type = 15 } or nil } }
    end }
    local ok, err = pcall(function()
        inspect({ [16] = enchanted(19019, 9000001, "Sample Blade"), [5] = enchanted(14637, 9000002, "Sample Chest"),
            [9] = enchanted(14638, 9000003, "Sample Bracers"), [15] = link(14639, "Sample Cloak"), [11] = RING })
        GW.Open(w.key)
        local rows = GW.Frame().rows
        assertEqual(rows[16].enchant:GetText(), "Sample Fire", "without the client's word before it")
        assertEqual(rows[5].enchant:GetText(), "Sample Stats +4")
        assertEqual(rows[9].enchant:GetText(), "Enchanted", "one the client does not name")
        -- red under: a missing enchant told by a dot on the card alone
        local bare = NS.PersonFacts.Gaps(w.key).at[15] == "bare"
        assertEqual(rows[15].enchant:GetText(), bare and "Not enchanted" or "")
        assertEqual(rows[11].enchant:GetText(), "", "a ring takes none")
        local gaps = NS.PersonFacts.Gaps(w.key)
        assertTrue(GW.Frame().gaps:GetText():find(gaps.empty .. " empty", 1, true) ~= nil)
        assertTrue(NS.Tip.Read(GW.Frame().gaps.over):find("Head", 1, true) ~= nil, "which slots")
    end)
    M.C_TooltipInfo, M.Enum.TooltipDataLineType, M.ENCHANTED_TOOLTIP_LINE = real, enum, line
    if not ok then error(err, 0) end
end))

local function settle() for _ = 1, 60 do M.__fireTimers() end end

test("gearwindow_ranks: a slot's level in the color of its rank among that slot of the players inspected at the level", fresh(function(w)
    for i = 1, 24 do
        Store.SetInspect({ name = "Extra" .. i, realm = "Argent Dawn", guid = "Player-9-" .. i, level = i <= 21 and 60 or 30 },
            { t = NOW, ilvl = 50, items = { [1] = link(12600 + i, "Hat"), [12] = link(12700 + i, "Ring"), [16] = link(12700 + i, "Axe") } })
    end
    inspect({ [1] = HELM, [11] = link(13905, "Sample Ring"), [5] = link(12650, "Chest") })
    NS.SlotRanks.Forget()
    GW.Open(w.key)
    settle()
    local SR, PF = NS.SlotRanks, NS.PersonFacts
    local helm, ring = SR.Rank(w.key, 1), SR.Rank(w.key, 11)
    -- red under: the level 30 players counted in, or a ring compared with the rings of one finger alone
    assertEqual(helm.of .. helm.band .. helm.level, "22red40")
    assertEqual(ring.of .. ring.band, "22white", "four of 22 are lower")
    assertEqual(SR.Rank(w.key, 5).band .. tostring(SR.Rank(w.key, 5).share), "whitenil", "nobody to compare a chest with")
    assertEqual(SR.Rank(w.key, 2), nil, "an empty slot")
    assertEqual(plain(GW.Frame().rows[1].info), "Head · 40")
    -- red under: every level in one color
    assertTrue(GW.Frame().rows[1].info:GetText():find(CV.Tinted(PF.RankToken("red"), "40"), 1, true) ~= nil)
    assertTrue(GW.Frame().rows[1].linkLine:find("of the 22 you inspected at level 60", 1, true) ~= nil, GW.Frame().rows[1].linkLine)
end))

test("gearwindow_ranks_late: items the client does not hold are asked for, and the colors come when they are there", fresh(function(w)
    for i = 1, 24 do
        Store.SetInspect({ name = "Extra" .. i, realm = "Argent Dawn", guid = "Player-9-" .. i, level = 60 },
            { t = NOW, ilvl = 50, items = { [1] = link(12600 + i, "Hat") } })
        w.cold[12600 + i] = true
    end
    inspect({ [1] = HELM })
    NS.SlotRanks.Forget()
    GW.Open(w.key)
    settle()
    assertEqual(NS.SlotRanks.Rank(w.key, 1).band, "white", "not among the few that are held")
    local n = #w.asked
    assertTrue(n >= 24, "asked for: " .. n)
    w.cold = {}
    GW.Close()
    GW.Open(w.key)
    settle()
    -- red under: a rank worked out once, of the items held at the first look
    assertEqual(NS.SlotRanks.Rank(w.key, 1).band, "red")
    assertEqual(#w.asked, n, "each is asked for once")
end))

test("gearwindow_ranks_many: more items than one look asks for: the looks go on until each was, and the last ones count", fresh(function(w)
    for i = 1, 600 do
        Store.SetInspect({ name = "Extra" .. i, realm = "Argent Dawn", guid = "Player-9-" .. i, level = 60 },
            { t = NOW, ilvl = 50, items = { [1] = link(20000 + i, "Hat") } })
        w.cold[20000 + i] = true
    end
    inspect({ [1] = HELM })
    NS.SlotRanks.Forget()
    GW.Open(w.key)
    settle()
    local asked = 0
    for _, id in ipairs(w.asked) do if (tonumber(id) or 0) > 20000 then asked = asked + 1 end end
    -- red under: five looks and no more, the rank of whichever were first
    assertEqual(asked, 600)
end))

test("gearwindow_reused: a row's rank line is never the last person's, and a stand-down forgets a look under way", fresh(function(w)
    GW.Open(w.key)
    local f = GW.Frame()
    f.rows[1].linkLine, f.rows[1].cell.linkLine = "theirs", "theirs"
    w.cold[12640] = true
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, w.key)
    -- red under: an item still loading with another's rank in its tooltip
    assertEqual(f.rows[1].linkLine, nil)
    assertEqual(f.rows[1].cell.linkLine, nil)
    f.look = true
    for _, fn in ipairs(NS.STAND_DOWN) do fn() end
    -- red under: a timer canceled with the addon that every later look waits for
    assertEqual(f.look, nil)
end))

test("gearwindow_shown_late: a client that draws nothing on a hidden frame gets the picture as the window shows", fresh(function(w)
    local f = GW.Frame()
    local up = false
    rawset(f.model, "SetUnit", function(_, unit) w.log[#w.log + 1] = "unit " .. unit return up end)
    GW.Open(w.key)
    -- red under: the model hidden at the first refusal, which is never asked again
    assertTrue(f.model:IsShown())
    assertEqual(f.caption:GetText(), "", "nothing drawn, nothing said of it")
    said(w)
    up = true
    f.model:__fire("OnShow")
    assertTrue(said(w):find("^unit player, undress, wear 12640") ~= nil)
    assertEqual(f.caption:GetText(), OWN)
    -- and once more a little later, for a client that is not ready as it shows
    GW.Close()
    up, f.posed = false, nil
    GW.Open(w.key)
    said(w)
    up = true
    settle()
    assertTrue(said(w):find("^unit player, undress") ~= nil)
end))

test("gearwindow_own: someone who is not there: the player's own character in their items, and it says so", fresh(function(w)
    inspect({ [1] = HELM, [16] = SWORD, [11] = RING })
    GW.Open(w.key)
    local f = GW.Frame()
    -- red under: the player's own gear left on under theirs, or a ring tried on
    assertEqual(said(w), "unit player, undress, wear 12640, wear 19019 MAINHANDSLOT")
    assertEqual(f.caption:GetText(), OWN)
    -- a repaint with the same items leaves the picture alone, another sword does not
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, w.key)
    assertEqual(said(w), "")
    inspect({ [1] = HELM, [16] = link(12784, "Sample Mace") })
    assertEqual(said(w), "unit player, undress, wear 12640, wear 12784 MAINHANDSLOT")
    -- the model loads after it was dressed: once more, and once only
    f.model:__fire("OnModelLoaded")
    assertEqual(said(w), "undress, wear 12640, wear 12784 MAINHANDSLOT")
    f.model:__fire("OnModelLoaded")
    assertEqual(said(w), "", "never round and round")
    -- hidden with the whole interface and back
    f.model:__fire("OnShow")
    assertEqual(said(w), "unit player, undress, wear 12640, wear 12784 MAINHANDSLOT")
end))

test("gearwindow_near: while the client draws them the picture is them, and it follows the target", fresh(function(w)
    GW.Open(w.key)
    local f = GW.Frame()
    said(w)
    M.__units.target = near()
    NS.addon:OnGearTarget()
    -- red under: their stored items on the player's character while they stand there
    assertEqual(said(w), "unit target")
    assertEqual(f.caption:GetText(), "", "it is them")
    -- they left: the picture stays theirs. red under: someone inspected and gone, on your own character
    M.__units.target = nil
    NS.addon:OnGearTarget()
    assertEqual(said(w), "")
    assertEqual(f.caption:GetText(), "")
    f.posed = nil
    -- another is the target: never the other one under their name
    M.__units.target = near({ name = "Zul", guid = "Player-1-0B" })
    NS.addon:OnGearTarget()
    assertEqual(said(w), "unit player, undress, wear 12640")
    assertEqual(f.caption:GetText(), OWN)
    -- a group member on the other side of the world
    M.__units.target = near({ visible = false })
    NS.addon:OnGearTarget()
    assertEqual(said(w), "", "too far to be drawn")
    -- the mouse's unit is gone as the mouse moves
    M.__units.target, M.__units.mouseover = nil, near()
    NS.addon:OnGearTarget()
    assertEqual(said(w), "")
    assertEqual(NS.Card.UnitFor(w.key), "mouseover")
    -- there, and the client will not draw them (a hidden identity)
    M.__units.mouseover, M.__units.target, w.refuses.target = nil, near(), true
    NS.addon:OnGearTarget()
    assertEqual(said(w), "unit target, unit player, undress, wear 12640")
    assertEqual(f.caption:GetText(), OWN)
    GW.Close()
    M.__units.target = nil
    NS.addon:OnGearTarget()
    assertEqual(said(w), "", "shut: nothing to do")
end))

test("gearwindow_kept: a picture of them outlives the window, where the client keeps it, and no other person gets it", fresh(function(w)
    local f = GW.Frame()
    M.__units.target = near()
    GW.Open(w.key)
    GW.Close()
    M.__units.target = nil
    said(w)
    for _, kept in ipairs({ true, false }) do
        f.kept = kept
        GW.Open(w.key)
        f.model:__fire("OnShow")
        -- red under: someone inspected a moment ago, drawn as your own character once they walk off
        assertEqual(f.caption:GetText(), kept and "" or OWN)
        assertEqual(said(w):find("unit player", 1, true) == nil, kept)
        GW.Close()
    end
end))

test("gearwindow_away: another race is drawn on the player's character, never by a bare race body", fresh(function(w)
    local f, p, asked = GW.Frame(), Store.Person(w.key), 0
    rawset(f.model, "SetDisplayInfo", function() asked = asked + 1 end)
    p.race, p.sex = "High Order Skyborne", 3
    GW.Open(w.key)
    rawset(f.model, "SetDisplayInfo", nil)
    -- red under: a race's own display, which has no skin of its own and comes out white (seen in game 2026-12-27)
    assertEqual(asked, 0)
    assertEqual(f.caption:GetText(), OWN)
end))

test("gearwindow_view: the picture turns, moves and zooms by the mouse and by buttons, and goes back", fresh(function(w)
    local f, got = GW.Frame(), {}
    local over = { SetFacing = function(_, v) got.turn = v end, SetCamDistanceScale = function(_, v) got.near = v end,
        SetPosition = function(_, _, x, y) got.x, got.y = x, y end, GetEffectiveScale = function() return 2 end }
    for k, v in pairs(over) do rawset(f.model, k, v) end
    local cursor, held, at, down = M.GetCursorPosition, Compat.MouseHeld, { 200, 200 }, true
    M.GetCursorPosition = function() return at[1], at[2] end
    Compat.MouseHeld = function() return down end
    local function drag(button, x, y)
        at = { 200, 200 }
        f.model:GetScript("OnMouseDown")(f.model, button)
        at = { 200 + x, 200 + y }
        f.model:GetScript("OnUpdate")(f.model)
        f.model:GetScript("OnMouseUp")(f.model, button)
        assertEqual(f.model:GetScript("OnUpdate"), nil, "nothing runs once it is let go")
    end
    local ok, err = pcall(function()
        GW.Open(w.key)
        local function rest() return got.turn == 0 and got.near == 1 and got.x == 0 and got.y == 0 end
        assertTrue(rest(), "at rest 1")
        drag("LeftButton", 100, 40)
        assertTrue(got.turn > 0 and got.x == 0 and got.y == 0, "turned alone")
        drag("RightButton", 50, -50)
        assertTrue(got.x > 0 and got.y < 0, "moved")
        f.model:GetScript("OnMouseWheel")(f.model, 1)
        assertTrue(got.near < 1, "nearer")
        for _ = 1, 50 do f.model:GetScript("OnMouseWheel")(f.model, 1) end
        assertTrue(got.near > 0.3, "never through them")
        -- red under: a view lost as the model loads or an item changes
        got = {}
        f.model:__fire("OnModelLoaded")
        assertTrue(got.turn > 0 and got.near < 1, "kept")
        local b = f.view.bar.buttons
        assertEqual(#b, 5)
        for i, words in ipairs({ "Zoom in", "Zoom out", "Turn left", "Turn right", "Reset view" }) do assertEqual(NS.Tip.Read(b[i]), words) end
        -- the game's own marks, as its character window has them, dim until the mouse is on them
        for i, atlas in ipairs({ "zoomin", "zoomout", "rotateleft", "rotateright", "undo" }) do assertEqual(b[i].atlas, "common-icon-" .. atlas) end
        assertEqual(f.view.bar:GetAlpha(), 0.5)
        b[1]:__fire("OnEnter")
        assertEqual(f.view.bar:GetAlpha(), 1)
        b[1]:__fire("OnLeave")
        assertEqual(f.view.bar:GetAlpha(), 0.5)
        b[5]:__fire("OnClick", "LeftButton")
        assertTrue(rest(), "at rest 2")
        b[4]:__fire("OnClick", "LeftButton")
        b[2]:__fire("OnClick", "LeftButton")
        assertTrue(got.turn > 0 and got.near > 1, "by buttons")
        -- let go outside the game's window
        at = { 200, 200 }
        f.model:GetScript("OnMouseDown")(f.model, "LeftButton")
        down = false
        f.model:GetScript("OnUpdate")(f.model)
        assertEqual(f.model:GetScript("OnUpdate"), nil)
        -- another person starts afresh
        Store.Record({ name = "Other", realm = "Argent Dawn", level = 60, class = "MAGE", source = "who", t = NOW })
        Store.SetInspect({ name = "Other", realm = "Argent Dawn", level = 60 }, { t = NOW, ilvl = 61, items = { [1] = HELM } })
        assertTrue(GW.Open(Store.Key("Other", "Argent Dawn")))
        assertTrue(rest(), "at rest 3")
    end)
    M.GetCursorPosition, Compat.MouseHeld = cursor, held
    for k in pairs(over) do rawset(f.model, k, nil) end
    if not ok then error(err, 0) end
end))

test("gearwindow_late: an item the client does not hold is asked for, and put on when it comes", fresh(function(w)
    inspect({ [1] = HELM, [16] = SWORD, [11] = RING })
    w.cold[12640], w.cold[13965] = true, true
    GW.Open(w.key)
    local f = GW.Frame()
    -- red under: an item tried on before its data, which the client drops without a word
    assertEqual(said(w), "unit player, undress, wear 19019 MAINHANDSLOT")
    assertEqual(f.rows[1].name:GetText() .. "/" .. plain(f.rows[1].info), "Sample Helm/Head", "no level yet, and its name")
    table.sort(w.asked)
    assertEqual(table.concat(w.asked, ","), "12640,13965")
    NS.addon:OnGearItem("ITEM_DATA_LOAD_RESULT", 777, true)
    assertEqual(said(w), "", "somebody else's")
    w.cold = {}
    NS.addon:OnGearItem("ITEM_DATA_LOAD_RESULT", 12640, true)
    assertEqual(said(w), "wear 12640")
    assertEqual(plain(f.rows[1].info), "Head · 40")
    NS.addon:OnGearItem("ITEM_DATA_LOAD_RESULT", 13965, true)
    assertEqual(said(w), "", "a ring has no look")
    assertEqual(plain(f.rows[11].info), "Ring · 65")
    -- held by the time of a repaint, before its event: red under: a hat that never goes on
    w.cold[12640] = true
    GW.Close()
    GW.Open(w.key)
    f.posed = nil
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, w.key)
    assertEqual(said(w), "unit player, undress, wear 19019 MAINHANDSLOT")
    w.cold = {}
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, w.key)
    assertEqual(said(w), "wear 12640")
    -- an item the server does not have: it is not asked for over and over
    w.cold[12640], w.asked = true, {}
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, w.key)
    NS.addon:OnGearItem("ITEM_DATA_LOAD_RESULT", 12640, false)
    assertEqual(#w.asked .. plain(f.rows[1].info), "1Head")
end))

test("gearwindow_no_model: without a model the window has the level and the date, and says nothing of a picture", fresh(function(w)
    local real = M.CreateFrame
    M.CreateFrame = function() error("Unknown frame type: DressUpModel") end
    local none = Compat.NewDressModel(M.UIParent)
    M.CreateFrame = real
    assertEqual(none, nil)
    local f = GW.Frame()
    local model = f.model
    f.model = nil
    f.caption:SetText("")
    local ok, err = pcall(function()
        assertTrue(GW.Open(w.key))
        assertEqual(f.caption:GetText() .. "/" .. f.level:GetText(), "/Item level 61")
        NS.addon:OnGearTarget()
        NS.addon:OnGearItem("ITEM_DATA_LOAD_RESULT", 12640, true)
    end)
    f.model = model
    if not ok then error(err, 0) end
    assertEqual(said(w), "")
end))

test("gearwindow_link: See gear on both cards opens it for stored gear, in combat too, and it goes with its card", fresh(function(w)
    NS.MainWindow.ShowCard(w.key)
    NS.Popup.Show(w.key)
    local card, popup = NS.Window.Frame().cardHost.card.sections.gear, NS.Popup.Frame().sections.gear
    assertEqual(card.link.text:GetText(), "See gear")
    assertTrue(card.link:IsShown() and popup.link:IsShown())
    local lockdown = M.InCombatLockdown
    M.InCombatLockdown = function() return true end
    local ok, err = pcall(function()
        popup.link:__fire("OnClick", "LeftButton")
        assertTrue(GW.IsShown())
        assertEqual(GW.Key(), w.key)
        -- Escape: its own name in the list, the full card's standing aside until it is gone
        local names = "," .. table.concat(M.UISpecialFrames, ",") .. ","
        assertTrue(names:find(",BetterWhoGear,", 1, true) ~= nil and not names:find(",BetterWhoPopup,", 1, true), names)
    end)
    M.InCombatLockdown = lockdown
    if not ok then error(err, 0) end
    NS.Popup.Hide()
    assertFalse(GW.IsShown(), "its card closed")
    card.link:__fire("OnClick", "LeftButton")
    assertTrue(GW.IsShown(), "the window card's")
    -- one over the cards at a time
    NS.Whereabouts.Open(w.key)
    assertFalse(GW.IsShown())
    NS.Whereabouts.Close()
    -- forgotten while it is open: it goes; and no gear, no window and no link
    GW.Open(w.key)
    Store.Forget(w.key)
    assertFalse(GW.IsShown() or GW.Open(w.key))
    Store.Record({ name = "Zul", realm = "Argent Dawn", source = "who", t = NOW })
    local zul = Store.Key("Zul", "Argent Dawn")
    assertFalse(GW.Open(zul))
    Store.SetInspect({ name = "Zul", realm = "Argent Dawn" }, { t = NOW, items = {} , trees = { { name = "Arms", points = 3 } } })
    NS.Popup.Show(zul)
    assertFalse(popup:IsShown() and popup.link:IsShown())
end))

test("gearwindow_worlds: test mode's sample wears it on the player's character, and a simulation never draws a stranger", fresh(function(w)
    M.__units.target = near()
    NS.ToggleTestMode()
    local ok, err = pcall(function()
        local key
        for k, p in pairs(NS.TestData.Root().people) do if p.inspect and GW.Open(k) then key = k break end end
        assertTrue(key ~= nil)
        assertEqual(GW.Frame().caption:GetText(), OWN)
        assertTrue(said(w):find("unit player, undress, wear ", 1, true) ~= nil)
    end)
    NS.ToggleTestMode()
    if not ok then error(err, 0) end
    assertFalse(GW.IsShown(), "it went with the mode")
    said(w)
    -- red under: SetUnit("target") on whoever the player really has targeted while a scenario plays
    NS.Window.Show()
    NS.Sim:RunVerb("start who")
    ok, err = pcall(function()
        assertTrue(NS.Sim:IsActive())
        assertFalse(Compat.ShowUnitModel(GW.Frame().model, "target"))
        assertEqual(said(w), "")
        assertTrue(Compat.ShowOwnModel(GW.Frame().model))
        w.cold[12640], w.asked = true, {}
        assertFalse((Compat.ItemLoaded(HELM)))
        assertEqual(#w.asked, 1, "a sample item is loaded as ever")
    end)
    NS.Sim:RunVerb("stop")
    if not ok then error(err, 0) end
end))

test("gearwindow_never_the_games: no file calls the game's inspect or talent window, or opens a panel of the game's", function()
    -- red under: InspectUnit(unit) behind See gear, or PlayerSpellsUtil behind See talents: the action bars then fail in combat
    local names = { "InspectUnit", "InspectFrame_Show", "PlayerSpellsUtil", "ShowUIPanel", "OnHyperlinkClick" }
    local toc = assert(io.open("BetterWho.toc", "rb")):read("*a")
    local n = 0
    for path in toc:gmatch("[^\r\n]+") do
        if path:find("^%a[%w_]*\\.*%.lua$") and not path:find("^libs") then
            local fh = assert(io.open((path:gsub("\\", "/")), "rb"))
            local at = 0
            n = n + 1
            for line in fh:lines() do
                at = at + 1
                local code = line:gsub("%-%-.*$", "")
                for _, name in ipairs(names) do
                    assertFalse(code:find("%f[%w_]" .. name .. "%f[^%w_]") ~= nil, path .. ":" .. at .. " " .. name)
                end
            end
            fh:close()
        end
    end
    assertTrue(n > 80, "too few files read to be the addon")
end)
