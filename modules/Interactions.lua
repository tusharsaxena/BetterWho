local addonName, NS = ...
-- modules/Interactions.lua — NS.Interactions, every group with one player and every item they took in one:
-- the window behind both cards' Interactions, See all (modules/Modal.lua). A line each, newest first: when,
-- what, the details, and the zone and sub-zone, from CardData.Interactions; an entry from before places were
-- kept has a muted dash. All, Groups and Loot choose what is listed, All again for another person. An item's
-- line shows the item's own tooltip, its place under it. The list draws through LibKa0s-Widgets-1.0's VirtualList, a fixed pool
-- of rows, so the fullest record (Store.GROUPS_CAP groups of Store.LOOT_CAP items) costs the rows in view.
--
-- LOAD ORDER. After modules/Modal.lua, which it makes its window from, and modules/CardData.lua and
-- modules/CardView.lua, its upvalues, at FILE SCOPE; everything else is reached at CALL time.

NS.Interactions = NS.Interactions or {}
local I = NS.Interactions
local CD, CV = NS.CardData, NS.CardView
local L = NS.L

local WIDTH, HEIGHT = 720, 420
local BAR_H, HEAD_H, ROW_H, CELL_PAD = 22, 20, 20, 6
local SHARES = { 18, 11, 37, 34 }   -- each column's percent of the width
local HEADS = { L["When"], L["What"], L["Details"], L["Where"] }
local WHAT = { group = L["Grouped"], loot = L["Loot"] }

local FILTERS = {
    { id = "all",   label = L["All"],    width = 56, tip = L["Groups and loot"], none = L["No groups with this player yet"] },
    { id = "group", label = L["Groups"], width = 66, tip = L["Groups only"],     none = L["No groups with this player yet"] },
    { id = "loot",  label = L["Loot"],   width = 56, tip = L["Loot only"],       none = L["No loot of theirs recorded yet"] },
}

local window
local filter, shownKey, shown = "all", nil, {}   -- the choice, whose it is, and the lines it leaves

-- "26 Dec 16:44", with the year for another year's.
local function whenText(t)
    local same = date("%Y", t) == date("%Y", CD.now())
    return date(same and "%d %b %H:%M" or "%d %b %Y %H:%M", t)
end

local function rowTip(row)
    local r = row.item
    if not r then return nil end
    return table.concat({ whenText(r.t), WHAT[r.kind] .. ": " .. r.text, r.place }, "\n")
end

local function barInset()
    local V = NS.Widgets.VIRTUAL_LIST
    return V and V.BAR_W + V.BAR_GAP or 0
end

-- `make(i)`'s font string for each column, laid across `parent`.
local function columns(parent, make)
    local x, room = 0, WIDTH - 2 * NS.Modal.PAD - barInset()
    local out = {}
    for i, share in ipairs(SHARES) do
        local w = math.floor(room * share / 100)
        local fs = make(i)
        fs:SetPoint("LEFT", parent, "LEFT", x + CELL_PAD, 0)
        fs:SetWidth(w - CELL_PAD)
        out[i], x = fs, x + w
    end
    return out
end

local function buildHead(f, body)
    local head = CreateFrame("Frame", nil, body)
    head:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -BAR_H - 8)
    head:SetPoint("TOPRIGHT", body, "TOPRIGHT", -barInset(), -BAR_H - 8)
    head:SetHeight(HEAD_H)
    local arrows = {}
    local texts = columns(head, function(i)
        local fs = CV.Text(head, "GameFontNormalSmall", "text.heading")
        fs:SetText(HEADS[i])
        arrows[i] = head:CreateTexture(nil, "OVERLAY")   -- the bar's skin takes a pair; these do not sort
        arrows[i]:Hide()
        return fs
    end)
    NS.Skin.SortHeaderBar(head, { texts = texts, arrows = arrows })
    f.head = head
end

local function rowState(row) return { stripe = row.stripe == true, hover = row.hot == true, selected = false } end

local function createRow(row)
    row.cells = columns(row, function() return CV.Text(row) end)
    row:SetScript("OnEnter", function(self) self.hot = true NS.UI.ListRow(self, rowState(self)) end)
    row:SetScript("OnLeave", function(self) self.hot = false NS.UI.ListRow(self, rowState(self)) end)
    CV.ItemTip(row, rowTip)
end

local function bindRow(row, index)
    local r = shown[index]
    row.item, row.stripe, row.link, row.placeLine = r, index % 2 == 0, r and r.link, r and r.place
    if not r then return end
    row.cells[1]:SetText(whenText(r.t))
    row.cells[2]:SetText(WHAT[r.kind])
    row.cells[3]:SetText(r.text)
    row.cells[4]:SetText(r.place or "-")
    NS.Skin.Text(row.cells[4], r.place and "text.body" or "text.muted")
    NS.UI.ListRow(row, rowState(row))
end

local function choose(id)
    filter = id
    if window.IsShown() then window.Open(window.Key()) end
end

local function build(f, body)
    f.filters = {}
    local x = 0
    for _, d in ipairs(FILTERS) do
        local b = NS.UI.Button(body, d.width, d.label, function() choose(d.id) end,
            { height = BAR_H, tip = d.tip, tipPlace = "chrome" })
        b:SetPoint("TOPLEFT", body, "TOPLEFT", x, 0)
        f.filters[d.id], x = b, x + d.width + 6
    end
    f.count = CV.Text(body, nil, "text.muted")
    f.count:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, -5)
    f.count:SetJustifyH("RIGHT")
    buildHead(f, body)
    local host = CreateFrame("Frame", nil, body)
    host:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -BAR_H - 8 - HEAD_H - 1)
    host:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", 0, 0)
    f.empty = NS.UI.PickText(host, "")
    if type(NS.Widgets.VirtualList) == "function" then
        f.list = NS.Widgets.VirtualList(host, { rowHeight = ROW_H, owner = addonName, rowType = "Frame",
            count = function() return #shown end, create = createRow, bind = bindRow })
    end
end

local function itemsText(n) return n == 1 and L["1 item"] or L["%d items"]:format(n) end

local function paint(f, _, key)
    local another = key ~= shownKey
    if another then filter, shownKey = "all", key end
    local all, none = CD.Interactions(key), nil
    shown = {}
    for _, r in ipairs(all.rows) do
        if filter == "all" or r.kind == filter then shown[#shown + 1] = r end
    end
    for _, d in ipairs(FILTERS) do
        NS.UI.SetPrimary(f.filters[d.id], d.id == filter)
        if d.id == filter then none = d.none end
    end
    f.count:SetText(NS.CardSections.GroupsText(all.groups) .. " · " .. itemsText(all.items))
    f.empty:SetText(#shown == 0 and none or "")
    if not f.list then return end
    if another then f.list:SetOffset(0) end
    f.list:Refresh()
end

window = NS.Modal.New{
    name = "BetterWhoInteractions", width = WIDTH, height = HEIGHT, build = build, paint = paint,
    title = function(key)
        local p = NS.Store.Person(key)
        return L["Interactions with %s"]:format(p and p.name or key)
    end,
}

I.Open, I.Close, I.IsShown, I.Key, I.Frame = window.Open, window.Close, window.IsShown, window.Key, window.Frame

--- The lines listed now (the suites read them): CardData.Interactions' rows the choice leaves.
--- @return table[]
function I.Shown() return shown end
