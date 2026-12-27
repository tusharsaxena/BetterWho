local _, NS = ...
-- modules/GearWindow.lua — NS.GearWindow, one player's gear as the last inspect read it: the window behind both
-- cards' See gear (modules/Modal.lua), laid out like the game's inspect window. Armor down both sides, the weapons
-- under it, each slot its icon, its item's name in the quality's color and the item's level, the item's own tooltip
-- on hover. It draws the cards' gear section (NS.CardData.Gear), so it needs no player: far away or offline is fine.
--
-- THE MIDDLE is a picture. While the player is a unit the client draws now (Card.UnitFor, the mouse's unit left out,
-- which is gone as the mouse moves) it is them, as they look now. Otherwise the client cannot draw them, and it is
-- the player's own character in the stored items, and says so (OWN). It is chosen again when the target changes and
-- at each repaint, and drawn again only when the answer or the items did. A client without the model has the item
-- level and the date alone. The rings, the trinkets and the neck have no look; the ranged weapon is left out, since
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

local MIDDLE, GAP, ROW_H, ICON, TEXT_X = 190, 10, 44, 36, 44
local WIDTH, HEIGHT = 640, 470
local FOOT = 3 * CV.LINE + CV.PAD   -- the lines under the picture
local OWN = L["Shown on your character"]

-- The slots down each side, as the game's window has them. What is in neither stands under them.
local LEFT, RIGHT = { 1, 2, 3, 15, 5, 9 }, { 10, 6, 7, 8, 11, 12, 13, 14 }
local SIDE_H = #RIGHT * ROW_H
-- The slots with a look, in the order they are put on, and the hand a weapon goes in.
local LOOKS = { 1, 3, 15, 5, 9, 10, 6, 7, 8, 16, 17 }
local HAND = { [16] = "MAINHANDSLOT", [17] = "SECONDARYHANDSLOT" }

-- What a slot without an item says.
local BARE = { empty = L["%s: empty"], pending = L["%s: not loaded yet"], unknown = L["%s: not known"] }

-- ── the slots ───────────────────────────────────────────────────────────────────────────────

-- A slot's line: its icon on the left, or on the right with `mirrored`.
local function newRow(f, mirrored)
    local r = CreateFrame("Frame", nil, f.body)
    r:SetHeight(ROW_H)
    local side, dir = mirrored and "RIGHT" or "LEFT", mirrored and -1 or 1
    r.cell = CV.NewGearCell(r)
    r.cell:SetSize(ICON, ICON)
    r.cell:SetPoint(side, r, side, 0, 0)
    r.name, r.info = CV.Text(r), CV.Text(r, nil, "text.muted")
    for _, fs in ipairs({ r.name, r.info }) do
        fs:SetJustifyH(side)
        fs:SetPoint(mirrored and "LEFT" or "RIGHT", r, mirrored and "LEFT" or "RIGHT", 0, 0)
    end
    r.name:SetPoint(side, r, side, dir * TEXT_X, 8)
    r.info:SetPoint(side, r, side, dir * TEXT_X, -8)
    CV.ItemTip(r, CV.GearTip)
    return r
end

-- The words of the row `r`; the item's level once its data is there.
local function paintWords(r, loaded)
    local slot = CV.SlotName(r.slot)
    r.name:SetText(r.link and (r.link:match("%[(.-)%]") or "") or "")
    if not r.link then
        r.info:SetText((BARE[r.state] or BARE.unknown):format(slot))
        return
    end
    local cr, cg, cb = CV.LinkColor(r.link)
    if cr then r.name:SetTextColor(cr, cg, cb) else NS.Skin.Text(r.name, "text.body") end
    local level = loaded and NS.Compat.ItemLevel(r.link)
    r.info:SetText(level and slot .. " · " .. level or slot)
end

-- Paint the gear `cell` on the row of its slot, and note one that is not loaded.
local function paintRow(f, r, cell)
    r.slot, r.state, r.link, r.id = cell.slot, cell.state, cell.link, nil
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
    for i, slot in ipairs(LEFT) do hang(f, rowOf(f, slot), 0, (i - 1) * ROW_H, side) end
    for i, slot in ipairs(RIGHT) do hang(f, rowOf(f, slot, true), full - side, (i - 1) * ROW_H, side) end
    for _, cell in ipairs(slots) do
        if not f.rows[cell.slot] or f.rows[cell.slot].under then under[#under + 1] = cell.slot end
    end
    local w = (full - 2 * GAP) / 3
    local x = (full - #under * w - (#under - 1) * GAP) / 2
    for i, slot in ipairs(under) do
        local r = rowOf(f, slot)
        r.under = true
        hang(f, r, x + (i - 1) * (w + GAP), SIDE_H + GAP, w)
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

-- Put on the player's own character every item that is loaded and not on it yet.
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

-- The player's own character in the stored items and nothing else.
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

-- Draw whom the picture can show (THE MIDDLE); with `again`, whatever it shows now.
local function pose(f, key, again)
    if not f.model then return end
    local unit = unitOf(key)
    local want = (unit and "them " or "own ") .. outfit(f, key)
    if want == f.posed and not again then
        wear(f)
        return
    end
    f.own = not (unit and NS.Compat.ShowUnitModel(f.model, unit))
    local drawn = true
    if f.own then
        f.fresh = true   -- the model may still load
        drawn = NS.Compat.ShowOwnModel(f.model)
        dress(f)
    end
    f.posed = drawn and want or nil
    f.model:SetShown(drawn)
    f.caption:SetText(f.own and drawn and OWN or "")
end

local window

local function buildMiddle(f, body)
    local m = CreateFrame("Frame", nil, body, "BackdropTemplate")
    NS.Skin.Panel(m, { inset = true })
    m:SetSize(MIDDLE, SIDE_H)
    m:SetPoint("TOP", body, "TOP", 0, 0)
    f.middle = m
    f.caption, f.level, f.age = CV.Text(m, nil, "text.muted"), CV.Text(m, "GameFontNormal", "text.heading"),
        CV.Text(m, nil, "text.muted")
    for i, fs in ipairs({ f.age, f.level, f.caption }) do
        fs:SetJustifyH("CENTER")
        fs:SetPoint("BOTTOMLEFT", m, "BOTTOMLEFT", 4, CV.PAD + (i - 1) * CV.LINE)
        fs:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", -4, CV.PAD + (i - 1) * CV.LINE)
    end
    f.model = NS.Compat.NewDressModel(m)
    if not f.model then return end
    f.model:SetPoint("TOPLEFT", m, "TOPLEFT", 4, -4)
    f.model:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", -4, FOOT + 4)
    f.model:SetScript("OnModelLoaded", function()
        if not (f.own and f.fresh) then return end
        f.fresh = false   -- once a picture, whatever an item put on sets off
        dress(f)
    end)
    -- hidden and shown again it may have lost what it held
    f.model:SetScript("OnShow", function() if f.posed then pose(f, window.Key(), true) end end)
end

-- ── the window ──────────────────────────────────────────────────────────────────────────────

local function build(f, body)
    f.rows, f.waiting = {}, {}
    buildMiddle(f, body)
end

local function paint(f, _, key)
    local g = CD.Gear(key)
    if not g then return false end
    f.waiting = {}
    paintSlots(f, g.slots)
    f.level:SetText(g.ilvl and L["Item level %d"]:format(g.ilvl) or "")
    f.age:SetText(g.age and L["inspected %s"]:format(g.age) or "")
    pose(f, key)
end

window = NS.Modal.New{
    name = "BetterWhoGear", width = WIDTH, height = HEIGHT, build = build, paint = paint,
    title = function(key)
        local p = NS.Store.Person(key)
        return L["Gear of %s"]:format(p and p.name or key)
    end,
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
