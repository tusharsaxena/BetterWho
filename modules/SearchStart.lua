local addonName, NS = ...
-- modules/SearchStart.lua — NS.SearchStart, the Search tab's start page: what its list area shows while no
-- search is in hand (the UX redesign, screen *Saved searches*). Two tables: the saved searches (Name, What
-- it finds in words, Last run, Found with the new names, Run), a row's click showing its detail in the
-- right pane (modules/SavedDetail.lua), and the recent searches (Search, When, Run).
--
-- modules/SearchTab.lua builds it into its pane and shows it in place of the results. The searches are
-- modules/Saved.lua's (`List`, `Recent`). Every Run is a click that starts the search straight from its
-- handler (a /who needs a hardware event, P-WHO1).
--
-- THE ROOM. The recent rows are few (NS.Saved.RECENT_CAP) and the saved ones can be many, so the saved
-- table takes what the recent one leaves, never fewer than MIN_ROWS rows; past its room each table scrolls
-- (LibKa0s-Widgets-1.0's VirtualList). The recent table follows right under the saved one. While the window
-- is being sized the page is laid out again once a frame, from the rows in hand (standalone-windows,
-- *Resizing*); the searches are read by the paint that follows the release (modules/Window.lua).
--
-- LOAD ORDER. Conventional: called by modules/SearchTab.lua at CALL time.

NS.SearchStart = NS.SearchStart or {}
local P = NS.SearchStart
local L = NS.L

P.ROW_H, P.HEADER_H, P.TITLE_H, P.MIN_ROWS = 22, 20, 22, 3
local GAP, RUN_W = 4, 52

P.SAVED = {
    { key = "name",   label = L["Name"], flex = 3, token = "text.heading", tip = L["Its name. Click a row for what changed since its last run."] },
    { key = "finds",  label = L["What it finds"], flex = 5, token = "text.muted", tip = L["What it searches for, in words."] },
    { key = "last",   label = L["Last run"], width = 70, tip = L["How long ago you last ran it."] },
    { key = "found",  label = L["Found"], width = 96, tip = L["Players its last run found, and how many the run before had not."] },
    { key = "run",    label = "", width = RUN_W },
}
P.RECENT = {
    { key = "search", label = L["Search"], flex = 5, tip = L["A search you ran, in words."] },
    { key = "when",   label = L["When"], flex = 2, token = "text.muted", tip = L["When you last ran it."] },
    { key = "run",    label = "", width = RUN_W },
}

-- ── the pieces ──────────────────────────────────────────────────────────────────────────────

local function text(parent, template, token)
    local fs = parent:CreateFontString(nil, "OVERLAY", template)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    NS.Skin.Font(fs)
    NS.Skin.Text(fs, token)
    return fs
end

local function barInset()
    local V = NS.Widgets.VIRTUAL_LIST
    return V and (V.BAR_W + V.BAR_GAP) or 0
end

local function buildHeader(host, columns)
    local head = CreateFrame("Frame", nil, host)
    head:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -P.TITLE_H)
    head:SetPoint("TOPRIGHT", host, "TOPRIGHT", -barInset(), -P.TITLE_H)
    head:SetHeight(P.HEADER_H)
    head.cols, head.columns = {}, columns
    local texts, arrows = {}, {}
    for _, c in ipairs(columns) do
        local b = CreateFrame("Frame", nil, head)
        b:SetHeight(P.HEADER_H)
        b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        b.label:SetPoint("LEFT", b, "LEFT", 0, 0)
        b.label:SetPoint("RIGHT", b, "RIGHT", 0, 0)
        b.label:SetJustifyH("LEFT")
        b.label:SetText(c.label)
        NS.Skin.Font(b.label)
        b.arrow = b:CreateTexture(nil, "OVERLAY")   -- the bar's skin takes a pair; these do not sort
        b.arrow:Hide()
        if c.tip then NS.Tip.Attach(b, c.tip, c.label, "chrome") end
        head.cols[c.key] = b
        texts[#texts + 1], arrows[#arrows + 1] = b.label, b.arrow
    end
    NS.Skin.SortHeaderBar(head, { texts = texts, arrows = arrows })
    return head
end

local function layHeader(head)
    local w = head:GetWidth()
    if head.layout and head.layoutW == w then return head.layout end
    head.layoutW, head.layout = w, NS.GuildsTab.ColumnLayout(head.columns, w)
    for key, b in pairs(head.cols) do
        local at = head.layout[key]
        b:ClearAllPoints()
        b:SetPoint("LEFT", head, "LEFT", at.x, 0)
        b:SetWidth(at.w)
    end
    return head.layout
end

local function rowState(t, row)
    return { stripe = row.stripe == true, hover = row.hot == true and row.item ~= nil,
        selected = t.isSelected ~= nil and row.item ~= nil and t.isSelected(row.item) }
end

local function createRow(t)
    return function(row)
        row.cells = {}
        for _, c in ipairs(t.columns) do
            if c.key ~= "run" then row.cells[c.key] = text(row, "GameFontHighlightSmall", c.token or "text.body") end
        end
        row.run = NS.UI.Button(row, RUN_W - 4, L["Run"], function()
            if row.item then t.run(row.item) end
        end, { height = P.ROW_H - 4, primary = t.primary, tip = L["Runs this search now."] })
        row:SetScript("OnClick", function(self) if self.item and t.click then t.click(self.item) end end)
        row:SetScript("OnEnter", function(self) self.hot = true NS.Skin.ListRow(self, rowState(t, self)) end)
        row:SetScript("OnLeave", function(self) self.hot = false NS.Skin.ListRow(self, rowState(t, self)) end)
        NS.Tip.Attach(row, function(self) return self.item and t.tip(self.item) end)
    end
end

local function layRow(row, layout)
    if row.layout == layout then return end
    row.layout = layout
    for key, fs in pairs(row.cells) do
        fs:ClearAllPoints()
        fs:SetPoint("LEFT", row, "LEFT", layout[key].x, 0)
        fs:SetWidth(layout[key].w)
    end
    row.run:ClearAllPoints()
    row.run:SetPoint("LEFT", row, "LEFT", layout.run.x, 0)
end

local function bindRow(t)
    return function(row, index)
        local item = t.items[index]
        row.item, row.stripe = item, index % 2 == 0
        layRow(row, t.head.layout)
        for key, value in pairs(item and t.cells(item) or {}) do row.cells[key]:SetText(value) end
        row.run:SetShown(item ~= nil)
        NS.Skin.ListRow(row, rowState(t, row))
    end
end

-- One titled table in its own frame `t.host`: { columns, title, hint, primary, run, click, tip, cells,
-- isSelected }, `items` set at the paint.
local function buildTable(parent, t)
    local host = CreateFrame("Frame", nil, parent)
    t.host, t.items = host, {}
    t.titleText = text(host, "GameFontNormal", "text.heading")
    t.titleText:SetPoint("BOTTOMLEFT", host, "TOPLEFT", GAP, -P.TITLE_H + 5)
    t.titleText:SetText(t.title)
    t.hintText = text(host, "GameFontHighlightSmall", "text.muted")
    t.hintText:SetPoint("BOTTOMRIGHT", host, "TOPRIGHT", -barInset() - GAP, -P.TITLE_H + 5)
    t.hintText:SetText(t.hint or "")
    t.head = buildHeader(host, t.columns)
    t.body = CreateFrame("Frame", nil, host)
    t.body:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -P.TITLE_H - P.HEADER_H - 1)
    t.body:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
    if type(NS.Widgets.VirtualList) == "function" then
        t.list = NS.Widgets.VirtualList(t.body, { rowHeight = P.ROW_H, owner = addonName,
            count = function() return #t.items end, create = createRow(t), bind = bindRow(t) })
    end
    return t
end

-- ── the two tables ──────────────────────────────────────────────────────────────────────────

-- "37" with its new names in the skin's good color.
local function foundCell(e)
    local fresh = NS.Saved.NewText(e)
    if not fresh then return NS.Saved.FoundText(e) end
    local r, g, b = NS.SkinColor("sem.good")
    if r then fresh = ("|cff%02x%02x%02x%s|r"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5, fresh) end
    return NS.Saved.FoundText(e) .. " " .. fresh
end

local function savedTable()
    return {
        columns = P.SAVED, title = L["Saved searches"], hint = L["click a row for what changed since last run"],
        primary = true,
        run = function(e) NS.Saved.Run(e.id) end,
        click = function(e) NS.SavedDetail.Select(e.id) end,
        tip = function(e) return L["Sends %s"]:format(NS.Saved.SearchText(e)) end,
        cells = function(e)
            return { name = e.name, finds = NS.Saved.WhatText(e), last = NS.Saved.LastRunText(e), found = foundCell(e) }
        end,
        isSelected = function(e) return e.id == NS.SavedDetail.Selected() and NS.MainWindow.CardKey() == nil end,
    }
end

local function recentTable()
    return {
        columns = P.RECENT, title = L["Recent"],
        run = function(r) NS.SearchTab.Submit(r.text) end,
        tip = function(r) return L["Sends %s"]:format(r.text) end,
        cells = function(r)
            return { search = NS.Saved.WordsOf(NS.Saved.Terms(r.text)), when = NS.CardData.Age(r.t, time()) or "" }
        end,
    }
end

-- The saved table's height for the rows in hand.
local function laySaved(host)
    local room = host:GetHeight()
    host.saved.host:SetHeight(P.SavedHeight(type(room) == "number" and room or 0, #host.saved.items, #host.recent.items))
end

-- The layout alone, for a size that moved: no search read, no row bound (each list follows its own frame).
local function relay(host)
    laySaved(host)
    for _, t in ipairs({ host.saved, host.recent }) do
        local layout = layHeader(t.head)
        for _, row in ipairs(t.list and t.list.rows or {}) do layRow(row, layout) end
    end
end

-- However many size changes a frame brings, one relay on the next.
local function onSize(host)
    if host.relayDue then return end
    if not (C_Timer and C_Timer.After) then return relay(host) end
    host.relayDue = true
    C_Timer.After(0, function()
        host.relayDue = nil
        relay(host)
    end)
end

--- Build the page into `host`, the Search tab's list area.
--- @param host table
function P.Build(host)
    host.saved = buildTable(host, savedTable())
    host.recent = buildTable(host, recentTable())
    host.saved.host:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
    host.saved.host:SetPoint("TOPRIGHT", host, "TOPRIGHT", 0, 0)
    host.recent.host:SetPoint("TOPLEFT", host.saved.host, "BOTTOMLEFT", 0, -8)
    host.recent.host:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
    host.empty = text(host.saved.host, "GameFontHighlight", "text.muted")
    host.empty:SetPoint("TOPLEFT", host.saved.host, "TOPLEFT", 12, -P.TITLE_H - P.HEADER_H - 10)
    host.empty:SetPoint("TOPRIGHT", host.saved.host, "TOPRIGHT", -12, -P.TITLE_H - P.HEADER_H - 10)
    host.empty:SetWordWrap(true)
    host.empty:SetText(L["No saved searches yet. Type a search above, or fill one in with Build…, then press Save."])
    host:SetScript("OnSizeChanged", onSize)
end

--- The saved table's height in `room` pixels for `saved` and `recent` rows (see THE ROOM), pure.
--- @param room number
--- @param saved number
--- @param recent number
--- @return number
function P.SavedHeight(room, saved, recent)
    local fixed = P.TITLE_H + P.HEADER_H + 1
    local want = fixed + math.max(saved, 2) * P.ROW_H   -- two rows' room for the empty line
    local least = math.min(want, fixed + P.MIN_ROWS * P.ROW_H)
    if recent == 0 then return math.max(least, math.min(want, room)) end
    return math.max(least, math.min(want, room - 8 - fixed - recent * P.ROW_H))
end

--- One paint of the page (the Search tab's paint while no search is in hand).
--- @param host table
function P.Refresh(host)
    local saved, recent = host.saved, host.recent
    saved.items, recent.items = NS.Saved.List(), NS.Saved.Recent()
    laySaved(host)
    host.empty:SetShown(#saved.items == 0)
    saved.hintText:SetShown(#saved.items > 0)
    recent.host:SetShown(#recent.items > 0)
    for _, t in ipairs({ saved, recent }) do
        layHeader(t.head)
        if t.list then
            t.list:Resize()
            t.list:Refresh()
        end
    end
end

--- The footer's line: "4 saved searches", "1 saved search", or empty with none.
--- @return string
function P.FooterText()
    local n = NS.Saved.Count()
    if n == 0 then return "" end
    if n == 1 then return L["1 saved search"] end
    return L["%d saved searches"]:format(n)
end
