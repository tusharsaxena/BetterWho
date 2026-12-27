local _, NS = ...
-- modules/GearWindow.lua — NS.GearWindow, one player's gear as the last inspect read it: the window behind both
-- cards' See gear (modules/Modal.lua), laid out like the game's inspect window under a header like the card's. Armor down
-- both sides, the weapons under it, each slot its icon and three lines: its item's name in the quality's color, the slot
-- and the item's level, and its enchant or that it has none; the item's own tooltip on hover. It draws the cards' gear
-- section (NS.CardData.Gear), so it needs no player: far away or offline is fine.
--
-- AN ITEM'S LEVEL is in the color of its rank among that slot of the other players inspected at the level
-- (modules/SlotRanks.lua): white until they are counted, and while too few of their items are known.
--
-- THE MIDDLE is a picture. While the player is a unit the client draws now (Card.UnitFor, the mouse's unit left out,
-- which is gone as the mouse moves) it is them, as they look now. Otherwise the client cannot draw them, and it is
-- the body of their race and sex in the stored items (Compat.ShowRaceModel), or the player's own character where that is
-- the same or the client has none, and says so (BODY, OWN). It is chosen again when the target changes and at each repaint, and
-- drawn again only when the answer or the items did: once it was them it stays them, near or not. It can be turned, moved
-- and brought nearer (modules/ModelView.lua), for as long as it is one person's. A client without the model has the item
-- level and the date alone. It may draw nothing on a frame that is not on the screen yet, so the picture is made
-- again as it shows, and where that fails too with the next looks. The rings, the trinkets and the neck have no look; the ranged weapon is left out, since
-- the hands hold the other ones.
--
-- LATE ITEMS. An item the client does not hold yet has no level and cannot be put on. Reading it asks for it
-- (Compat.ItemLoaded), and ITEM_DATA_LOAD_RESULT fills in its line and puts it on (`waiting`, by item id). The model
-- itself can come late too: the items go on at once, and once more when it says it is loaded.
--
-- NOT THE GAME'S OWN WINDOW: nothing here inspects anyone or opens a window of the game's (docs/taint.md).
--
-- LOAD ORDER. After modules/Modal.lua, which it makes its window from, modules/CardData.lua and
-- modules/CardView.lua, its upvalues, and core/BetterWho.lua (NS.addon, NS.FEATURE_EVENTS), which it appends its
-- events to, all at FILE SCOPE; everything else is reached at CALL time.

NS.GearWindow = NS.GearWindow or {}
local GW = NS.GearWindow
local CD, CV = NS.CardData, NS.CardView
local L = NS.L
local addon = NS.addon

local MIDDLE, GAP, ROW_H, ICON, TEXT_X = 200, 10, 50, 38, 46
local HEAD, SIDE_W = 66, 170        -- the header's height, and what is kept on its right for the figures
local TOP = HEAD + GAP              -- the slots start here
local WIDTH, HEIGHT = 720, 596
local FOOT = CV.LINE + CV.PAD + 26  -- the line and the buttons under the picture
local LOOK_S, LOOKS_MOST = 1, 5     -- between two looks at what was not there yet, and how many that learn nothing
local OWN, BODY = L["Shown on your character"], L["Their race, not their face"]

-- The slots down each side, as the game's window has them. What is in neither stands under them.
local LEFT, RIGHT = { 1, 2, 3, 15, 5, 9 }, { 10, 6, 7, 8, 11, 12, 13, 14 }
local SIDE_H = #RIGHT * ROW_H
-- The slots with a look, in the order they are put on, and the hand a weapon goes in.
local LOOKS = { 1, 3, 15, 5, 9, 10, 6, 7, 8, 16, 17 }
local HAND = { [16] = "MAINHANDSLOT", [17] = "SECONDARYHANDSLOT" }

-- What a slot without an item says.
local BARE = { empty = L["%s: empty"], pending = L["%s: not loaded yet"], unknown = L["%s: not known"] }

local window

-- ── the slots ───────────────────────────────────────────────────────────────────────────────

-- A slot's line: its icon on the left, or on the right with `mirrored`.
local function newRow(f, mirrored)
    local r = CreateFrame("Frame", nil, f.body)
    r:SetHeight(ROW_H)
    local side, dir = mirrored and "RIGHT" or "LEFT", mirrored and -1 or 1
    r.cell = CV.NewGearCell(r)
    r.cell:SetSize(ICON, ICON)
    r.cell:SetPoint(side, r, side, 0, 0)
    r.name, r.info, r.enchant = CV.Text(r), CV.Text(r, nil, "text.muted"), CV.Text(r, nil, "sem.good")
    local far = mirrored and "LEFT" or "RIGHT"
    for i, fs in ipairs({ r.name, r.info, r.enchant }) do
        local y = (2 - i) * (CV.LINE + 1)   -- both ends of a line at one height
        fs:SetJustifyH(side)
        fs:SetPoint(side, r, side, dir * TEXT_X, y)
        fs:SetPoint(far, r, far, 0, y)
    end
    CV.ItemTip(r, CV.GearTip)
    return r
end

-- The enchant's line of the row `r`: its name, that the item lacks one, or nothing.
local function paintEnchant(r, loaded)
    local bare = r.gap == "bare"
    local name, has
    if r.link and loaded and not bare then name, has = NS.Compat.EnchantName(r.link) end
    r.enchant:SetText(bare and L["Not enchanted"] or name or has and L["Enchanted"] or "")
    NS.Skin.Text(r.enchant, bare and "sem.warn" or "sem.good")
end

-- The item's level in its rank's color, or nil, with the rank in words for the item's tooltip (`linkLine`).
local function levelWords(r)
    local rank = NS.SlotRanks.Rank(r.key, r.slot)
    r.linkLine = rank and rank.share and L["This slot: higher than %d%% of the %d you inspected at level %d"]
        :format(math.floor(rank.share * 100 + 0.5), rank.of, rank.at) or nil
    r.cell.linkLine = r.linkLine
    return rank and CV.Tinted(NS.PersonFacts.RankToken(rank.band), tostring(rank.level))
end

-- The words of the row `r`; the item's level once its data is there.
local function paintWords(r, loaded)
    r.linkLine, r.cell.linkLine = nil, nil   -- the last person's
    local slot = CV.SlotName(r.slot)
    paintEnchant(r, loaded)
    r.name:SetText(r.link and (r.link:match("%[(.-)%]") or "") or "")
    if not r.link then
        r.info:SetText((BARE[r.state] or BARE.unknown):format(slot))
        return
    end
    local cr, cg, cb = CV.LinkColor(r.link)
    if cr then r.name:SetTextColor(cr, cg, cb) else NS.Skin.Text(r.name, "text.body") end
    local level = loaded and levelWords(r)
    r.info:SetText(level and slot .. " · " .. level or slot)
end

-- Paint the gear `cell` on the row of its slot, and note one that is not loaded.
local function paintRow(f, r, cell)
    r.slot, r.state, r.link, r.gap, r.key, r.id = cell.slot, cell.state, cell.link, cell.gap, window.Key(), nil
    CV.PaintGearCell(r.cell, cell)
    local loaded = true
    if r.link then
        loaded, r.id = NS.Compat.ItemLoaded(r.link)
        if not loaded and r.id then f.waiting[r.id] = true end
    end
    paintWords(r, loaded)
    r:Show()
end

-- Hang `r` with its top left at `x`, `y`, `w` wide.
local function hang(f, r, x, y, w)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", f.body, "TOPLEFT", x, -y)
    r:SetWidth(w)
end

local function rowOf(f, slot, mirrored)
    f.rows[slot] = f.rows[slot] or newRow(f, mirrored)
    return f.rows[slot]
end

local function paintSlots(f, slots)
    local by, under, full = {}, {}, WIDTH - 2 * NS.Modal.PAD
    for _, cell in ipairs(slots) do by[cell.slot] = cell end
    local side = (full - MIDDLE - 2 * GAP) / 2
    for i, slot in ipairs(LEFT) do hang(f, rowOf(f, slot), 0, TOP + (i - 1) * ROW_H, side) end
    for i, slot in ipairs(RIGHT) do hang(f, rowOf(f, slot, true), full - side, TOP + (i - 1) * ROW_H, side) end
    for _, cell in ipairs(slots) do
        if not f.rows[cell.slot] or f.rows[cell.slot].under then under[#under + 1] = cell.slot end
    end
    local w = (full - 2 * GAP) / 3
    local x = (full - #under * w - (#under - 1) * GAP) / 2
    for i, slot in ipairs(under) do
        local r = rowOf(f, slot)
        r.under = true
        hang(f, r, x + (i - 1) * (w + GAP), TOP + SIDE_H + GAP, w)
    end
    for slot, r in pairs(f.rows) do if by[slot] then paintRow(f, r, by[slot]) else r:Hide() end end
end

-- ── the picture ─────────────────────────────────────────────────────────────────────────────

-- The unit `key` is now, when the client draws them.
local function unitOf(key)
    local unit = NS.Card.UnitFor(key, true)
    local who = unit and NS.Compat.UnitPlayer(unit)
    return who and who.visible and unit or nil
end

-- Put on the player's own character, or the body, every item that is loaded and not on it yet.
local function wear(f)
    if not (f.model and f.own) then return end
    for _, slot in ipairs(LOOKS) do
        local r = f.rows[slot]
        if r and r.link and r.link ~= r.worn and not f.waiting[r.id or 0] then
            r.worn = r.link
            NS.Compat.TryOnModel(f.model, r.link, HAND[slot])
        end
    end
end

-- The player's own character or the body in the stored items and nothing else.
local function dress(f)
    NS.Compat.UndressModel(f.model)
    for _, r in pairs(f.rows) do r.worn = nil end
    wear(f)
end

-- Everything the picture hangs on but who is near: the person and their items.
local function outfit(f, key)
    local list = { key }
    for _, slot in ipairs(NS.Inspect.GEAR_SLOTS) do list[#list + 1] = f.rows[slot] and f.rows[slot].link or "-" end
    return table.concat(list, " ")
end

-- Someone else in the stored items of `key`: a body of their race, else the player's own character. False: nothing drawn.
local function standIn(f, key)
    local p = NS.Store.Person(key)
    f.fresh = true   -- the model may still load
    f.lent = NS.Compat.ShowRaceModel(f.model, p and p.race, p and p.sex)
    local drawn = f.lent or NS.Compat.ShowOwnModel(f.model)
    dress(f)
    return drawn
end

-- What is said of the picture.
local function captionOf(f, drawn)
    if not (f.own and drawn) then return "" end
    return f.lent and BODY or OWN
end

-- Draw whom the picture can show (THE MIDDLE); with `again`, whatever it shows now.
local function pose(f, key, again)
    if not f.model then return end
    local unit, worn = unitOf(key), outfit(f, key)
    local want = (unit and "them " or "own ") .. worn
    if not again and (want == f.posed or f.posed == "them " .. worn) then
        wear(f)
        return
    end
    f.own = not (unit and NS.Compat.ShowUnitModel(f.model, unit))
    local drawn = not f.own or standIn(f, key)
    if f.viewed ~= key then f.view.Reset() else f.view.Apply() end
    f.viewed = key
    f.posed = drawn and want or nil   -- stays shown either way: hidden, it is never told that it can draw
    f.caption:SetText(captionOf(f, drawn))
end

-- ── the header ──────────────────────────────────────────────────────────────────────────────

-- The `i`-th figure on the header's right, its tooltip on `over`.
local function figure(h, i, template, token)
    local fs = CV.Text(h, template, token)
    fs:SetJustifyH("RIGHT")
    fs.over = CreateFrame("Frame", nil, h)
    fs.over:SetSize(SIDE_W - CV.PAD, CV.LINE + 2)
    fs.over:SetPoint("TOPRIGHT", h, "TOPRIGHT", -CV.PAD, -10 - (i - 1) * (CV.LINE + 3))
    fs:SetPoint("RIGHT", fs.over, "RIGHT", 0, 0)
    NS.Tip.Attach(fs.over, function(self) return self.tip end)
    return fs
end

local function buildHeader(f, body)
    local h = CV.BuildHeader(body)
    h.inset, h.side = SIDE_W + CV.PAD, SIDE_W + CV.PAD
    h.realm:SetPoint("RIGHT", h, "RIGHT", -h.inset, 0)
    f.header = h
    f.level, f.gaps, f.age = figure(h, 1, "GameFontNormal", "text.heading"), figure(h, 2, nil, "sem.warn"), figure(h, 3, nil, "text.muted")
end

local function paintFigure(fs, words, tip)
    fs:SetText(words or "")
    fs.over.tip = tip
    fs.over:SetShown(words ~= nil)
end

local function paintHeader(f, key, g)
    local m, h = CD.Build(key), f.header
    CV.PaintHeader(h, m.verdict, WIDTH - 2 * NS.Modal.PAD)
    CV.Place(h, 0, HEAD)
    h.stars:Hide()
    h.lock:Hide()
    local ilvl = m.stats.ilvl
    paintFigure(f.level, g.ilvl and L["Item level %d"]:format(g.ilvl), ilvl and ilvl.tip)
    NS.Skin.Text(f.level, ilvl and ilvl.token or "text.heading")
    paintFigure(f.gaps, g.gaps and CV.GapWords(g.gaps), CV.GapTip(g))
    paintFigure(f.age, g.age and L["inspected %s"]:format(g.age), { NS.Tip.Fact(L["Inspected"], g.age), L["Everything here is what they wore then."] })
end

local function buildMiddle(f, body)
    local m = CreateFrame("Frame", nil, body, "BackdropTemplate")
    NS.Skin.Panel(m, { inset = true })
    m:SetSize(MIDDLE, SIDE_H)
    m:SetPoint("TOP", body, "TOP", 0, -TOP)
    local function tip()
        return { not f.own and L["This player, as they look now."]
            or f.lent and L["Someone of their race, wearing what they wore. The game draws the player only while they are near."]
            or L["Your own character, wearing what they wore. The game draws another player only while they are near."],
            f.model and NS.Tip.Hint(L["Drag to turn, right-drag to move, wheel to zoom"]) or nil }
    end
    NS.Tip.Attach(m, tip)
    f.middle = m
    f.caption = CV.Text(m, nil, "text.muted")
    f.caption:SetJustifyH("CENTER")
    f.caption:SetPoint("BOTTOMLEFT", m, "BOTTOMLEFT", 4, CV.PAD)
    f.caption:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", -4, CV.PAD)
    f.model = NS.Compat.NewDressModel(m)
    if not f.model then return end
    f.model:SetPoint("TOPLEFT", m, "TOPLEFT", 4, -4)
    f.model:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", -4, FOOT + 4)
    NS.Tip.Attach(f.model, tip)
    f.view = NS.ModelView.New(f.model, m)
    f.view.bar:SetPoint("BOTTOM", m, "BOTTOM", 0, CV.LINE + CV.PAD)
    f.model:SetScript("OnModelLoaded", function()
        f.view.Apply()
        if not (f.own and f.fresh) then return end
        f.fresh = false   -- once a picture, whatever an item put on sets off
        dress(f)
    end)
    -- a client may draw nothing until it shows, and hidden and shown again it may have lost what it held
    f.model:SetScript("OnShow", function() pose(f, window.Key(), true) end)
end

-- ── the window ──────────────────────────────────────────────────────────────────────────────

local function build(f, body)
    f.rows, f.waiting, f.looks = {}, {}, 0
    buildHeader(f, body)
    buildMiddle(f, body)
end

-- The levels painted again, with what is known now.
local function paintLevels(f)
    NS.SlotRanks.Look()
    for _, r in pairs(f.rows) do
        if r:IsShown() then paintWords(r, not f.waiting[r.id or 0]) end
    end
end

-- Look again in a moment at what was not there: a picture not drawn, items whose level is not known.
local lookAgain

local function look()
    local f = window.Frame()
    f.look = nil
    if not window.IsShown() then return end
    if f.model and not f.posed then pose(f, window.Key()) end
    paintLevels(f)
    lookAgain(f)
end

function lookAgain(f)
    if NS.SlotRanks.Moved() then f.looks = 0 end   -- each item is asked for once, so this ends
    if f.look or f.looks >= LOOKS_MOST or not (NS.SlotRanks.Waiting() or f.model and not f.posed) then return end
    f.look, f.looks = true, f.looks + 1
    NS.addon:ScheduleTimer(look, LOOK_S)
end

-- The addon's timers go with it, a look under way too.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    local f = window.Frame()
    if f then f.look = nil end
end

local function onRanks()
    if not window.IsShown() then return end
    paintLevels(window.Frame())
    lookAgain(window.Frame())
end

local function paint(f, _, key)
    local g = CD.Gear(key)
    if not g then return false end
    f.waiting, f.looks = {}, 0
    NS.SlotRanks.Look()
    paintHeader(f, key, g)
    paintSlots(f, g.slots)
    pose(f, key)
    NS.SlotRanks.Start(onRanks)
    lookAgain(f)
end

window = NS.Modal.New{
    name = "BetterWhoGear", width = WIDTH, height = HEIGHT, build = build, paint = paint,
    title = function() return L["Gear"] end,
}

GW.Open, GW.Close, GW.IsShown, GW.Key, GW.Frame = window.Open, window.Close, window.IsShown, window.Key, window.Frame

-- ── the events (NS.FEATURE_EVENTS rows; methods of NS.addon) ─────────────────────────────────

--- The target changed: the player of the open window may be drawn now, or no longer (THE MIDDLE).
function addon.OnGearTarget()
    if window.IsShown() then pose(window.Frame(), window.Key()) end
end

--- An item's data came, or did not (LATE ITEMS).
--- @param id number
--- @param ok boolean
function addon.OnGearItem(_, _, id, ok)
    local f = window.IsShown() and window.Frame()
    if not (f and f.waiting[id]) then return end
    f.waiting[id] = nil
    if ok == false then return end
    for _, r in pairs(f.rows) do
        if r.id == id then paintWords(r, true) end
    end
    wear(f)
end

local EV = NS.FEATURE_EVENTS
EV[#EV + 1] = { "PLAYER_TARGET_CHANGED", "OnGearTarget" }
EV[#EV + 1] = { "ITEM_DATA_LOAD_RESULT", "OnGearItem" }
