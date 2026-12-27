local addonName, NS = ...
-- modules/ModalList.lua: NS.ModalList, the table of a window over the cards (modules/Interactions.lua,
-- modules/Whereabouts.lua): column headings over a list drawn through LibKa0s-Widgets-1.0's VirtualList, a fixed
-- pool of rows, so the longest history costs the rows in view. Nothing in it sorts.
--
-- `ModalList.New(body, spec)` fills `body` from `spec.top` under its top edge to `spec.bottom` over its lower one:
--   width   the window's own width
--   cols    { { label, percent of the width, what the column holds (its tooltip) }, ... }
--   cells   fn(item) -> one text a column; nil or "" for an unknown one, drawn as a muted dash, false for nothing
--   tip     fn(item) -> the row's tooltip, where a line too long for its column is read whole
-- and answers `{ head, list, empty }`: `list` the VirtualList (nil without the library), `empty` the font string
-- that stands in an empty one. `ModalList.Fill(t, items, none, top)` draws `items`, or the line `none` with not one,
-- from the first row with `top`.
--
-- LOAD ORDER. Conventional: called at CALL time, from a window's build and paint.

NS.ModalList = NS.ModalList or {}
local ML = NS.ModalList

local HEAD_H, ROW_H, CELL_PAD = 20, 20, 6

-- `make(i)`'s font string for each column, laid across `parent`.
local function columns(parent, spec, make)
    local x, room = 0, spec.width - 2 * NS.Modal.PAD - NS.Shared.BarInset()
    local out = {}
    for i, col in ipairs(spec.cols) do
        local w = math.floor(room * col[2] / 100)
        local fs = make(i)
        fs:SetPoint("LEFT", parent, "LEFT", x + CELL_PAD, 0)
        fs:SetWidth(w - CELL_PAD)
        out[i], x = fs, x + w
    end
    return out
end

local function buildHead(body, spec)
    local head = CreateFrame("Frame", nil, body)
    head:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -spec.top)
    head:SetPoint("TOPRIGHT", body, "TOPRIGHT", -NS.Shared.BarInset(), -spec.top)
    head:SetHeight(HEAD_H)
    local arrows = {}
    local texts = columns(head, spec, function(i)
        local fs = NS.CardView.Text(head, "GameFontNormalSmall", "text.heading")
        fs:SetText(spec.cols[i][1])
        arrows[i] = head:CreateTexture(nil, "OVERLAY")   -- the bar's skin takes a pair; these do not sort
        arrows[i]:Hide()
        return fs
    end)
    NS.Skin.SortHeaderBar(head, { texts = texts, arrows = arrows })
    for i, col in ipairs(spec.cols) do NS.UI.HoverText(head, texts[i], col[3], col[1]) end
    head.texts = texts
    return head
end

local function rowState(row) return { stripe = row.stripe == true, hover = row.hot == true, selected = false } end

local function hover(on)
    return function(row)
        row.hot = on
        NS.UI.ListRow(row, rowState(row))
    end
end

local function bind(row, item, index, spec)
    row.item, row.stripe = item, index % 2 == 0
    if not item then return end
    local texts = spec.cells(item)
    for i, fs in ipairs(row.cells) do
        local text = texts[i]
        local unknown = text == nil or text == ""
        fs:SetText(unknown and "-" or text or "")
        NS.Skin.Text(fs, unknown and "text.muted" or "text.body")
    end
    NS.UI.ListRow(row, rowState(row))
end

--- Build the table into `body` (see the header).
--- @param body table
--- @param spec table
--- @return table
function ML.New(body, spec)
    local t = { items = {}, head = buildHead(body, spec) }
    local host = CreateFrame("Frame", nil, body)
    host:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -spec.top - HEAD_H - 1)
    host:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", 0, spec.bottom or 0)
    t.empty = NS.UI.PickText(host, "")
    if type(NS.Widgets.VirtualList) == "function" then
        t.list = NS.Widgets.VirtualList(host, { rowHeight = ROW_H, owner = addonName, rowType = "Frame",
            count = function() return #t.items end,
            create = function(row)
                row.cells = columns(row, spec, function() return NS.CardView.Text(row) end)
                row:SetScript("OnEnter", hover(true))
                row:SetScript("OnLeave", hover(false))
                NS.Tip.Attach(row, function(self) return self.item and spec.tip(self.item) or nil end)
            end,
            bind = function(row, index) bind(row, t.items[index], index, spec) end })
    end
    return t
end

--- Draw `items` in the table `t` (see the header).
--- @param t table
--- @param items table[]
--- @param none string|nil
--- @param top boolean
function ML.Fill(t, items, none, top)
    t.items = items
    t.empty:SetText(#items == 0 and none or "")
    if not t.list then return end
    if top then t.list:SetOffset(0) end
    t.list:Refresh()
end

--- "26 Dec 16:44", with the year for another year's.
--- @param t number
--- @return string
function ML.When(t)
    local same = date("%Y", t) == date("%Y", NS.CardData.now())
    return date(same and "%d %b %H:%M" or "%d %b %Y %H:%M", t)
end
