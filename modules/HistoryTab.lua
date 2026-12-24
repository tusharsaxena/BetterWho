local addonName, NS = ...
-- modules/HistoryTab.lua — NS.HistoryTab, the window's History tab (BW-HIST, spec §7; approved in
-- inputs/mockups/history-insights.html, built like Ka0s Loot History's History tab): one row per
-- sighting (Date, Time, Player, Lvl with a level-up mark, Race, Class, Guild, Zone, Sub-zone, Source,
-- Seen by), the filter bar (Group by; Date; the search box; Save, Reset, Clear; Source, Zone, Class,
-- Level, Guild, Seen by; Export), sortable headers, group heads that fold, the row menu (Open card,
-- Whisper, Delete sighting, Forget player) and the footer (shown of total, players, the database's
-- size). A row click shows that person's card in the right pane (NS.MainWindow.ShowCard).
--
-- THE MODEL IS modules/HistoryView.lua's: the views (live, saved, stock; Save / Reset / Clear), the
-- matcher, the gather, the order and the groups. This file keeps the tab's gathered rows and draws
-- them.
--
-- THE GATHER RUNS IN STEPS. The rows are read through NS.HistoryView.NewGather, one step a frame
-- (NS.Store.CHUNK_MS each, C_Timer.After between them), so a large history never stalls a frame on
-- the read; the rows on show stay until the new gather lands. A filter change starts a new gather; a
-- sort or grouping change re-orders the rows in hand. A change to the store (NS.MSG.PERSON_UPDATED)
-- marks the rows stale: while the tab is on show they are read again at most once every RELOAD_S
-- seconds, and when the tab is next shown otherwise. The row menu's own changes (Delete sighting,
-- Forget player) read again at once. The list draws through LibKa0s-Widgets-1.0's VirtualList, a
-- fixed pool of rows.
--
-- STATE. The live view is session-only and the saved one `profile.savedViews.history`
-- (modules/HistoryView.lua writes both); the folded groups are session-only.
--
-- LOAD ORDER. After modules/HistoryView.lua and modules/MainWindow.lua, which it registers its body
-- into at FILE SCOPE, and core/Bus.lua (NS.MSG, NS.NewBusTarget) and core/BetterWho.lua (NS.STAND_DOWN),
-- which it makes its bus target from and appends a step to at FILE SCOPE.

NS.HistoryTab = NS.HistoryTab or {}
local HT = NS.HistoryTab
local HV = NS.HistoryView
local L = NS.L

local TAB = "history"
HT.BAR_H, HT.HEADER_H, HT.ROW_H = 22, 20, 18
HT.RELOAD_S = 2
local GAP = 4

-- The columns, left to right: a fixed width, or a share of what the fixed ones leave.
HT.COLUMNS = {
    { key = "date",    label = L["Date"],     width = 74 },
    { key = "time",    label = L["Time"],     width = 36 },
    { key = "player",  label = L["Player"],   flex = 3 },
    { key = "level",   label = L["Lvl"],      width = 40 },
    { key = "race",    label = L["Race"],     flex = 2 },
    { key = "class",   label = L["Class"],    flex = 2 },
    { key = "guild",   label = L["Guild"],    flex = 2 },
    { key = "zone",    label = L["Zone"],     flex = 3 },
    { key = "subzone", label = L["Sub-zone"], flex = 2 },
    { key = "source",  label = L["Source"],   width = 64 },
    { key = "by",      label = L["Seen by"],  flex = 2 },
}

-- The filter bar's second row: the dimension menus, left to right.
local DIMS = { "source", "zone", "class", "level", "guild", "by" }
local DIM_LABEL = { source = L["Source"], zone = L["Zone"], class = L["Class"], level = L["Level"],
    guild = L["Guild"], by = L["Seen by"] }

local state = {
    job = nil,          -- the gather in flight
    serial = 0,         -- one more per gather started (a stale step stops)
    gathered = nil,     -- the filter version the rows in hand (or in flight) were gathered for
    result = nil,       -- the last gather's result, its rows ordered
    resultSerial = 0,   -- one more per result landed
    stale = false,      -- the store changed since the rows were read
    lastLoad = 0,       -- when the last gather started (time())
    pendingUntil = 0,   -- a stale re-read is timed to fire by then (time())
    bytes = nil,        -- the store's size at the last gather
    collapsed = {},     -- [groupKey] = true: the folded groups
    collapsedVersion = 0,
    items = nil, itemsKey = nil,
}

-- ── the rows ────────────────────────────────────────────────────────────────────────────────

local function shownOnTab()
    return NS.Window.IsShown() and NS.MainWindow.ActiveTab() == TAB
end

local function later(fn)
    if C_Timer and C_Timer.After then C_Timer.After(0, fn) else fn() end
end

local function landed()
    local r = state.job.Result()
    state.job = nil
    HV.Order(r.rows, HV.View(TAB))
    r.order = HV.Version(TAB).order
    state.result = r
    state.resultSerial = state.resultSerial + 1
    state.bytes = NS.Store.Stats().bytes
end

-- One step of the gather `serial`; `sync` while still inside the call that started it (no repaint
-- from inside a paint).
local function step(serial, sync)
    if serial ~= state.serial or not state.job then return end
    if state.job.Step(NS.Store.CHUNK_MS) then
        landed()
        if not sync and NS.Window.IsShown() then NS.Window.Render() end
        return
    end
    later(function() step(serial, false) end)
end

--- Read the rows again for the live view: a new gather, its first step now, the rest a step a frame.
--- The rows on show stay until it lands.
function HT.Reload()
    state.serial = state.serial + 1
    state.gathered = HV.Version(TAB).filter
    state.stale, state.lastLoad = false, time()
    state.job = HV.NewGather(HV.View(TAB), time())
    step(state.serial, true)
end

--- Stop the gather in flight (the stand-down).
function HT.Cancel()
    state.serial = state.serial + 1
    state.job, state.gathered = nil, nil
end

--- Whether a gather is in flight.
--- @return boolean
function HT.Loading() return state.job ~= nil end

--- The last gather's result ({ rows, total, people, players, options }), or nil before the first.
--- @return table|nil
function HT.Result() return state.result end

-- The rows in hand re-ordered when the sort moved since they landed.
local function ordered()
    local r = state.result
    if not r then return nil end
    local order = HV.Version(TAB).order
    if r.order ~= order then
        HV.Order(r.rows, HV.View(TAB))
        r.order = order
    end
    return r
end

--- The display items now (NS.HistoryView.Items over the rows in hand): rows and, when grouped, group
--- heads. Empty before the first gather lands.
--- @return table
function HT.Items()
    local r = ordered()
    if not r then return {} end
    local key = state.resultSerial .. ":" .. r.order .. ":" .. state.collapsedVersion
    if state.itemsKey ~= key then
        state.itemsKey = key
        state.items = HV.Items(r.rows, HV.View(TAB), state.collapsed, time())
    end
    return state.items
end

--- Fold or unfold the group `key` (a head's click).
--- @param key string
function HT.ToggleGroup(key)
    if type(key) ~= "string" then return end
    state.collapsed[key] = not state.collapsed[key] or nil
    state.collapsedVersion = state.collapsedVersion + 1
    NS.Window.Render()
end

-- ── the bar's actions ───────────────────────────────────────────────────────────────────────

local function changed()
    if NS.Window.IsShown() then NS.Window.Render() end
end

--- Set one field of the live view (NS.HistoryView.Set) and repaint.
--- @return boolean
function HT.Set(field, value, desc)
    local ok = HV.Set(TAB, field, value, desc)
    if ok then changed() end
    return ok
end

--- Save: the live view becomes the tab's saved view. Test mode refuses and says so.
--- @return boolean
function HT.Save()
    local ok, why = HV.Save(TAB)
    if why == "test" then NS.Print(L["Test mode is a preview, so Save is off."]) end
    return ok
end

--- Reset: the saved view deleted, the stock view live.
function HT.Reset()
    HV.Reset(TAB)
    changed()
end

--- Clear: the saved view (or the stock one) live again.
function HT.Clear()
    HV.Clear(TAB)
    changed()
end

-- ── the row menu ────────────────────────────────────────────────────────────────────────────

--- Delete one sighting (the row menu) and read the rows again.
--- @param row table a gathered row
--- @return boolean
function HT.DeleteSighting(row)
    if type(row) ~= "table" then return false end
    local gone = NS.Store.DeleteSighting(row.key, row.t)
    if gone then HT.Reload() changed() end
    return gone
end

--- The row menu for `row`: Open card, Whisper, Delete sighting, Forget player (W.ContextMenu rows).
--- @param row table
--- @return table[]
function HT.RowMenu(row)
    local key = row.key
    return {
        { label = L["Open card"], onClick = function() NS.MainWindow.ShowCard(key) end },
        { label = L["Whisper"], onClick = function() NS.Card.Run("whisper", key) end },
        { divider = true },
        { label = L["Delete sighting"], onClick = function() HT.DeleteSighting(row) end },
        { label = L["Forget player"], onClick = function() NS.Card.Run("forget", key) end },
    }
end

-- ── the export ──────────────────────────────────────────────────────────────────────────────

--- The export modal's view: All data (every sighting, gathered a step a frame) and Current view (the
--- rows on show, in their order), CSV or TSV.
--- @return table
function HT.ExportView()
    local title = L["Export History"]
    return {
        title = title,
        formats = { "csv", "tsv" },
        anchorTo = function() return NS.Window.Frame() end,
        datasets = {
            { key = "allData", label = L["All data"], prepare = function(budgetMs, st)
                st.job = st.job or HV.NewGather(HV.Stock(), time())
                if not st.job.Step(budgetMs) then return false end
                local rows = HV.Order(st.job.Result().rows, HV.Stock())
                return true, HV.ExportTable(rows, title)
            end },
            { key = "currentView", label = L["Current view"], get = function()
                local r = ordered()
                return HV.ExportTable(r and r.rows or {}, title)
            end },
        },
    }
end

--- Open the export modal. On a degraded install it says why and builds nothing.
--- @return boolean
function HT.Export()
    local win = NS.ExportWindow and NS.ExportWindow()
    if not (win and win:Open(HT.ExportView())) then
        NS.Print(L["%s, so the export window is unavailable."]:format(NS.LIBKA0S_MISSING))
        return false
    end
    return true
end

-- ── the footer ──────────────────────────────────────────────────────────────────────────────

-- 48210 -> "48,210".
local function thousands(n)
    local s = tostring(math.floor(n or 0))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""))
end
HT.Thousands = thousands

local function size(bytes)
    if not bytes then return "" end
    if bytes >= 1048576 then return ("%.1f MB"):format(bytes / 1048576) end
    return ("%d KB"):format(math.max(1, math.floor(bytes / 1024 + 0.5)))
end

local function keptDays()
    local p = NS.db and NS.db.profile
    local ret = p and p.retention or NS.defaults.profile.retention
    return ret.sightingsDays or NS.defaults.profile.retention.sightingsDays
end

--- The footer's two lines: "Showing 22 of 48,210 sightings · 9 players" (or "Reading your
--- sightings..." before the first gather lands), and "Database ~3.1 MB · kept 30 days".
--- @return string left, string right
function HT.FooterText()
    local r = state.result
    if not r then return state.job and L["Reading your sightings..."] or "", "" end
    local left = L["Showing %s of %s sightings · %s players"]:format(thousands(#r.rows), thousands(r.total),
        thousands(r.players))
    return left, L["Database ~%s · kept %d days"]:format(size(state.bytes), keptDays())
end

-- What the list says when it shows no row.
local function emptyText(r)
    if not r then return state.job and L["Reading your sightings..."] or nil end
    if r.total == 0 then return L["No sightings yet. Everyone you see in the world or through /who appears here."] end
    if #r.rows == 0 then return L["No sighting matches the filters."] end
    return nil
end

-- ── construction ────────────────────────────────────────────────────────────────────────────

local function button(parent, width, text, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, HT.BAR_H - 2)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    NS.Skin.Font(fs)
    fs:SetPoint("LEFT", b, "LEFT", 4, 0)
    fs:SetPoint("RIGHT", b, "RIGHT", -4, 0)
    fs:SetWordWrap(false)
    fs:SetText(text)
    b.text = fs
    b:SetScript("OnClick", onClick)
    NS.Skin.Button(b)
    return b
end

local function radio(field, options, isSel)
    local rows = { { label = L["Any"], radio = true, selected = isSel(nil),
        onClick = function() HT.Set(field, nil) end } }
    for _, o in ipairs(options) do
        rows[#rows + 1] = { label = o.label, radio = true, selected = isSel(o.value),
            onClick = function() HT.Set(field, o.value) end }
    end
    return rows
end

local function sameBand(a, b)
    if a == nil or b == nil then return a == b end
    return a[1] == b[1] and a[2] == b[2]
end

--- A dimension's menu rows (source, zone, class, level, guild, by), from what the store holds.
--- @param dim string
--- @return table[]
function HT.DimRows(dim)
    local v, r = HV.View(TAB), state.result
    local options = HV.Options(r and r.options, dim)
    if dim == "level" then
        return radio("level", options, function(x) return sameBand(v.level, x) end)
    end
    if dim == "guild" then
        local rows = radio("guild", options, function(x) return not v.noGuild and v.guild == x end)
        table.insert(rows, 2, { label = L["No guild"], radio = true, selected = v.noGuild == true,
            onClick = function() HT.Set("noGuild", true) end })
        return rows
    end
    return radio(dim, options, function(x) return v[dim] == x end)
end

local function groupRows()
    local rows, v = {}, HV.View(TAB)
    for _, g in ipairs(HV.GROUPS) do
        rows[#rows + 1] = { label = HV.GROUP_LABEL[g], radio = true, selected = v.groupBy == g,
            onClick = function() HT.Set("groupBy", g) end }
    end
    return rows
end

local function dateRows()
    local rows, v = {}, HV.View(TAB)
    for _, d in ipairs(HV.DATES) do
        rows[#rows + 1] = { label = HV.DATE_LABEL[d], radio = true, selected = v.date == d,
            onClick = function() HT.Set("date", d) end }
    end
    return rows
end

local function buildTopRow(pane, bar)
    local row = CreateFrame("Frame", nil, bar)
    row:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
    row:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
    row:SetHeight(HT.BAR_H)
    pane.clearButton = button(row, 46, L["Clear"], function() HT.Clear() end)
    pane.clearButton:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    pane.resetButton = button(row, 46, L["Reset"], function() HT.Reset() end)
    pane.resetButton:SetPoint("RIGHT", pane.clearButton, "LEFT", -GAP, 0)
    pane.saveButton = button(row, 46, L["Save"], function() HT.Save() end)
    pane.saveButton:SetPoint("RIGHT", pane.resetButton, "LEFT", -GAP, 0)
    pane.groupButton = button(row, 104, "", function(b) NS.ContextMenu(b, groupRows()) end)
    pane.groupButton:SetPoint("LEFT", row, "LEFT", 0, 0)
    pane.dateButton = button(row, 104, "", function(b) NS.ContextMenu(b, dateRows()) end)
    pane.dateButton:SetPoint("LEFT", pane.groupButton, "RIGHT", GAP, 0)
    local box = NS.MakeSearchBox(row, nil, { hint = L["Search names, guilds, zones..."], clear = true,
        onChange = function(text) if not pane.syncingBox then HT.Set("search", text) end end })
    if not box then
        box = CreateFrame("EditBox", nil, row)
        box:SetAutoFocus(false)
        box:SetFontObject("GameFontHighlightSmall")
        box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        box:SetScript("OnEnterPressed", function(self) HT.Set("search", self:GetText()) self:ClearFocus() end)
    end
    box:SetHeight(HT.BAR_H - 2)
    box:SetPoint("LEFT", pane.dateButton, "RIGHT", GAP, 0)
    box:SetPoint("RIGHT", pane.saveButton, "LEFT", -GAP, 0)
    pane.box = box
    return row
end

local function buildDimRow(pane, bar, above)
    local row = CreateFrame("Frame", nil, bar)
    row:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -2)
    row:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, -2)
    row:SetHeight(HT.BAR_H)
    pane.exportButton = button(row, 60, L["Export"], function() HT.Export() end)
    pane.exportButton:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    pane.dims = {}
    for _, dim in ipairs(DIMS) do
        pane.dims[dim] = button(row, 60, "", function(b) NS.ContextMenu(b, HT.DimRows(dim)) end)
    end
    pane.dimRow = row
    return row
end

-- Share the dimension row's width among its six menus, left of Export.
local function layDims(pane)
    local w = pane.dimRow:GetWidth()
    if pane.dimW == w then return end
    pane.dimW = w
    local room = math.max(0, (w or 0) - pane.exportButton:GetWidth() - GAP * #DIMS)
    local each = math.floor(room / #DIMS)
    local x = 0
    for _, dim in ipairs(DIMS) do
        local b = pane.dims[dim]
        b:ClearAllPoints()
        b:SetPoint("LEFT", pane.dimRow, "LEFT", x, 0)
        b:SetWidth(each)
        x = x + each + GAP
    end
end

local function barInset()
    local V = NS.Widgets.VIRTUAL_LIST
    return V and (V.BAR_W + V.BAR_GAP) or 0
end

--- The widths of the columns inside `total` pixels: { [key] = { x, w } }.
--- @param total number
--- @return table
function HT.ColumnLayout(total)
    total = type(total) == "number" and total or 0
    local fixed, shares = 0, 0
    for _, c in ipairs(HT.COLUMNS) do
        if c.width then fixed = fixed + c.width else shares = shares + c.flex end
        fixed = fixed + GAP
    end
    local room = math.max(0, total - fixed)
    local out, x = {}, GAP
    for _, c in ipairs(HT.COLUMNS) do
        local w = c.width or math.floor(room * c.flex / shares)
        out[c.key] = { x = x, w = w }
        x = x + w + GAP
    end
    return out
end

local function buildHeader(pane, above)
    local head = CreateFrame("Frame", nil, pane)
    head:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -2)
    head:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", -barInset(), -2)
    head:SetHeight(HT.HEADER_H)
    pane.columns = {}
    local texts, arrows = {}, {}
    for _, c in ipairs(HT.COLUMNS) do
        local b = CreateFrame("Button", nil, head)
        b:SetHeight(HT.HEADER_H)
        b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        b.label:SetPoint("LEFT", b, "LEFT", 0, 0)
        b.label:SetPoint("RIGHT", b, "RIGHT", -12, 0)
        b.label:SetJustifyH("LEFT")
        b.label:SetWordWrap(false)
        b.label:SetText(c.label)
        NS.Skin.Font(b.label)
        b.arrow = b:CreateTexture(nil, "OVERLAY")
        b.arrow:SetSize(10, 10)
        b.arrow:SetPoint("RIGHT", b, "RIGHT", 0, 0)
        b.arrow:Hide()
        b:SetScript("OnClick", function() HT.Set("sort", c.key) end)
        pane.columns[c.key] = b
        texts[#texts + 1], arrows[#arrows + 1] = b.label, b.arrow
    end
    NS.Skin.SortHeaderBar(head, { texts = texts, arrows = arrows })
    head:SetScript("OnSizeChanged", function() pane.layoutW = nil end)
    return head
end

local function layHeader(pane)
    local w = pane.header:GetWidth()
    if pane.layoutW == w then return end
    pane.layoutW, pane.layout = w, HT.ColumnLayout(w)
    for key, b in pairs(pane.columns) do
        local at = pane.layout[key]
        b:ClearAllPoints()
        b:SetPoint("LEFT", pane.header, "LEFT", at.x, 0)
        b:SetWidth(at.w)
    end
end

local function rowState(row)
    local it = row.item
    local key = it and it.kind == "row" and it.row.key
    return { stripe = row.stripe == true, hover = row.hot == true and it ~= nil,
        selected = key ~= nil and key == NS.MainWindow.CardKey() }
end

local function onRowClick(self, mouse)
    local it = self.item
    if not it then return end
    if it.kind == "group" then return HT.ToggleGroup(it.key) end
    if mouse == "RightButton" then return NS.ContextMenu(self, HT.RowMenu(it.row)) end
    NS.MainWindow.ShowCard(it.row.key)
end

local function createRow(row)
    row.cells = {}
    for _, c in ipairs(HT.COLUMNS) do
        local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(false)
        NS.Skin.Font(fs)
        if c.key ~= "class" then NS.Skin.Text(fs, c.key == "player" and "text.heading" or "text.body") end
        row.cells[c.key] = fs
    end
    row.up = row:CreateTexture(nil, "OVERLAY")
    row.up:SetSize(10, 10)
    row.up:SetTexture(NS.Icon("chevron-up"))
    NS.SkinPaint(row.up, function() row.up:SetVertexColor(NS.SkinColor("sem.good")) end)
    row.fold = row:CreateTexture(nil, "OVERLAY")
    row.fold:SetSize(10, 10)
    row.fold:SetPoint("LEFT", row, "LEFT", GAP, 0)
    NS.SkinPaint(row.fold, function() row.fold:SetVertexColor(NS.SkinColor("text.heading")) end)
    row.group = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.group:SetPoint("LEFT", row.fold, "RIGHT", GAP, 0)
    row.group:SetPoint("RIGHT", row, "RIGHT", -GAP, 0)
    row.group:SetJustifyH("LEFT")
    row.group:SetWordWrap(false)
    NS.Skin.Font(row.group)
    NS.Skin.Text(row.group, "text.heading")
    if row.RegisterForClicks then row:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    row:SetScript("OnClick", onRowClick)
    row:SetScript("OnEnter", function(self) self.hot = true NS.Skin.ListRow(self, rowState(self)) end)
    row:SetScript("OnLeave", function(self) self.hot = false NS.Skin.ListRow(self, rowState(self)) end)
end

local function layRow(row, layout)
    if row.layout == layout then return end
    row.layout = layout
    for key, fs in pairs(row.cells) do
        local at = layout[key]
        fs:ClearAllPoints()
        fs:SetPoint("LEFT", row, "LEFT", at.x, 0)
        fs:SetWidth(key == "level" and at.w - 12 or at.w)
    end
    local lv = layout.level
    row.up:ClearAllPoints()
    row.up:SetPoint("RIGHT", row, "LEFT", lv.x + lv.w, 0)
end

local function bindSighting(row, r)
    for key, fs in pairs(row.cells) do fs:SetText(HV.CELL[key](r)) end
    local cr, cg, cb = NS.Compat.ClassColor(r.class)
    local class = row.cells.class
    if cr then class:SetTextColor(cr, cg, cb) else class:SetTextColor(NS.SkinColor("text.body")) end
    row.up:SetShown(r.up == true)
end

local function bindRow(pane)
    return function(row, index)
        local it = pane.items[index]
        row.item, row.stripe = it, index % 2 == 0
        layRow(row, pane.layout)
        local isRow = it ~= nil and it.kind == "row"
        for _, fs in pairs(row.cells) do fs:SetShown(isRow) end
        row.group:SetShown(not isRow)
        row.fold:SetShown(not isRow)
        if isRow then
            bindSighting(row, it.row)
        else
            row.up:Hide()
            row.group:SetText(it and it.label or "")
            row.fold:SetTexture(NS.Icon(it and it.collapsed and "chevron-right" or "chevron-down"))
        end
        NS.Skin.ListRow(row, rowState(row))
    end
end

local function buildList(pane, above)
    local host = CreateFrame("Frame", nil, pane)
    host:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -1)
    host:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", 0, 0)
    pane.listHost, pane.items = host, {}
    if type(NS.Widgets.VirtualList) == "function" then
        pane.list = NS.Widgets.VirtualList(host, {
            rowHeight = HT.ROW_H, owner = addonName,
            count = function() return #pane.items end,
            create = createRow, bind = bindRow(pane),
        })
    end
    local empty = host:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    empty:SetPoint("TOPLEFT", host, "TOPLEFT", 12, -24)
    empty:SetPoint("TOPRIGHT", host, "TOPRIGHT", -12, -24)
    empty:SetJustifyH("CENTER")
    NS.Skin.Font(empty)
    NS.Skin.Text(empty, "text.muted")
    pane.empty = empty
end

--- Build the tab's body into its pane (MainWindow's build, on the tab's first show).
--- @param pane table
function HT.Build(pane)
    local bar = CreateFrame("Frame", nil, pane)
    bar:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, 0)
    bar:SetPoint("TOPRIGHT", pane, "TOPRIGHT", 0, 0)
    bar:SetHeight(HT.BAR_H * 2 + 2)
    local top = buildTopRow(pane, bar)
    buildDimRow(pane, bar, top)
    pane.bar = bar
    pane.header = buildHeader(pane, bar)
    buildList(pane, pane.header)
end

-- ── the paint ───────────────────────────────────────────────────────────────────────────────

local function optionLabel(dim, v)
    if dim == "level" then
        local band = v.level
        if not band then return L["Any"] end
        return band[1] == band[2] and tostring(band[1]) or (band[1] .. "-" .. band[2])
    end
    if dim == "guild" and v.noGuild then return L["No guild"] end
    local x = v[dim]
    if x == nil then return L["Any"] end
    local r = state.result
    local label = r and r.options[dim] and r.options[dim][x]
    return type(label) == "string" and label or tostring(x)
end

local function paintBar(pane)
    local v = HV.View(TAB)
    pane.groupButton.text:SetText(L["Group: %s"]:format(HV.GROUP_LABEL[v.groupBy]))
    pane.dateButton.text:SetText(L["Date: %s"]:format(HV.DATE_LABEL[v.date]))
    for _, dim in ipairs(DIMS) do
        pane.dims[dim].text:SetText(L["%s: %s"]:format(DIM_LABEL[dim], optionLabel(dim, v)))
    end
    layDims(pane)
    local box = pane.box
    if not (box.HasFocus and box:HasFocus()) and box:GetText() ~= v.search then
        pane.syncingBox = true
        box:SetText(v.search)
        pane.syncingBox = false
    end
end

local function paintHeader(pane)
    layHeader(pane)
    local v = HV.View(TAB)
    for key, b in pairs(pane.columns) do
        local on = key == v.sort
        b.arrow:SetShown(on)
        if on then b.arrow:SetTexture(NS.Icon(v.desc and "sort-down" or "sort-up")) end
    end
end

-- Whether the rows in hand must be read again: none yet, a filter changed since, or stale and the
-- re-read interval has passed.
local function due()
    if state.job then return state.gathered ~= HV.Version(TAB).filter end
    if not state.result or state.gathered ~= HV.Version(TAB).filter then return true end
    return state.stale and time() - state.lastLoad >= HT.RELOAD_S
end

--- One paint of the tab (MainWindow's paint while History is the active tab).
--- @param pane table
function HT.Refresh(pane)
    if due() then HT.Reload() end
    paintBar(pane)
    paintHeader(pane)
    pane.items = HT.Items()
    local text = emptyText(state.result)
    pane.empty:SetText(text or "")
    pane.empty:SetShown(text ~= nil)
    if pane.list then pane.list:Refresh() end
end

NS.MainWindow.RegisterTab(TAB, {
    build = HT.Build,
    refresh = HT.Refresh,
    footer = function() return HT.FooterText() end,
})

-- The store's changes mark the rows stale; while the tab is on show, one re-read is timed RELOAD_S
-- seconds on. On this file's own bus target (architecture-§4), which the bus record takes down with
-- the addon and replays on the stand-up (core/Bus.lua).
local function onPersonUpdated()
    state.stale = true
    if time() < state.pendingUntil or not shownOnTab() then return end
    if not (C_Timer and C_Timer.After) then return end
    state.pendingUntil = time() + HT.RELOAD_S
    C_Timer.After(HT.RELOAD_S, function()
        if shownOnTab() then NS.Window.Render() end
    end)
end
HT.__ev = NS.NewBusTarget()
if HT.__ev then HT.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, onPersonUpdated) end

NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    HT.Cancel()
    local win = NS.ExportWindow and NS.ExportWindow(true)
    if win then win:Hide() end
end
