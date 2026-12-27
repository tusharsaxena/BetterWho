local addonName, NS = ...
-- modules/SearchStart.lua — NS.SearchStart, the Search tab's start page: what its list area shows while no
-- search is in hand. Two tables of one build (`buildTable`), so they share their columns, rows, fonts and
-- buttons: the saved searches (Name, What it finds in words, Last run, Found with the new names; Run, Edit,
-- remove, which asks), a row's click showing its detail in the right pane (modules/SavedDetail.lua), and the
-- recent searches (Search, the text itself, then the same; Run, Save, remove). Each stands under a heading
-- band: its title, how many it holds, and on the right a hint, or Recent's Clear all, which asks.
--
-- modules/SearchTab.lua builds it into its pane and shows it in place of the results. The searches are
-- modules/Saved.lua's (`List`, `Recent`). Every Run is a click that starts the search straight from its
-- handler (a /who needs a hardware event, P-WHO1). Recent's Save opens the builder at its name question
-- with the search filled in (NS.SearchBuilder.Open).
--
-- THE ROOM (the owner's ruling of 2026-12-27). SAVED_ROWS saved searches show before their table scrolls, whatever
-- the recent one holds, which takes the rest and never fewer than MIN_ROWS rows of what it has. More saved ones than
-- that get only the room all the recent ones leave. Where not even that fits, the saved table gives way first, down
-- to MIN_ROWS rows. Past its room each table scrolls (LibKa0s-Widgets-1.0's VirtualList). The recent table follows right under the saved one. An empty table
-- keeps EMPTY_ROWS rows' room for the line that says how to fill it. While the window
-- is being sized the page is laid out again once a frame, from the rows in hand (standalone-windows,
-- *Resizing*); the searches are read by the paint that follows the release (modules/Window.lua).
--
-- THE VALUES OF NOW. A saved search's words (NS.SearchWords) show what they stand for at the paint, so the page is
-- painted again when the player's zone, level or guild changes (NS.FEATURE_EVENTS rows). A search with a word that has
-- nothing to fill in has its Run off, with the reason in its tooltip.
--
-- LOAD ORDER. After core/BetterWho.lua (NS.addon, NS.FEATURE_EVENTS, NS.STAND_DOWN), which it appends its rows and a
-- step to at FILE SCOPE; the rest is
-- called by modules/SearchTab.lua at CALL time.

NS.SearchStart = NS.SearchStart or {}
local P = NS.SearchStart
local L = NS.L

P.ROW_H, P.HEADER_H, P.TITLE_H, P.MIN_ROWS, P.EMPTY_ROWS = 22, 20, 28, 3, 2
P.SAVED_ROWS = 10   -- saved searches that show before their table scrolls
local GAP, TABLE_GAP = 4, 12
local RUN_W, REMOVE_W = 46, 20
local BAND_EDGE, BAND_ALPHA = 4, 0.18   -- the heading band's left edge, and its wash over the window
local NONE = "-"                        -- a figure that is not known

-- The columns of both tables: `first` is the first one's { label, tip, color token }.
local function tableColumns(first, foundTip)
    return {
        { key = "name",    label = first[1], flex = 21, token = first[3], tip = first[2] },
        { key = "finds",   label = L["What it finds"], flex = 34, token = "text.muted", tip = L["What it searches for, in words."] },
        { key = "last",    label = L["Last run"], width = 70, tip = L["How long ago you last ran it."] },
        { key = "found",   label = L["Found"], width = 96, tip = foundTip },
        { key = "actions", label = "", width = 2 * RUN_W + REMOVE_W + 3 * GAP },
    }
end
P.SAVED = tableColumns({ L["Name"],
        { L["Its name."], NS.Tip.Hint(L["Click a row for what changed since its last run."]) }, "text.heading" },
    L["Players its last run found, and how many the run before had not."])
P.RECENT = tableColumns({ L["Search"], L["A search you ran, as it was sent."], "text.body" },
    L["Players it found. A plus means there were more."])

-- ── the pieces ──────────────────────────────────────────────────────────────────────────────

local function text(parent, template, token)
    local fs = parent:CreateFontString(nil, "OVERLAY", template)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    NS.Skin.Font(fs)
    NS.Skin.Text(fs, token)
    return fs
end

local function buildHeader(host, columns)
    local head = CreateFrame("Frame", nil, host)
    head:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -P.TITLE_H)
    head:SetPoint("TOPRIGHT", host, "TOPRIGHT", -NS.Shared.BarInset(), -P.TITLE_H)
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
        if c.tip then NS.Tip.Attach(b, c.tip, c.label) end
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

-- The row's buttons, left to right, from the table's { key, label or icon, width, tip, fn(item), whyNot(item)|nil }
-- list; `whyNot` answers why the button is off for that item.
local function buildActions(row, t)
    row.actions = CreateFrame("Frame", nil, row)
    row.actions:SetHeight(P.ROW_H - 4)
    row.buttons = {}
    local x = 0
    for _, a in ipairs(t.actions) do
        local b = NS.UI.Button(row.actions, a.width, a.label or "", function()
            if row.item then a.fn(row.item) end
        end, { height = P.ROW_H - 4, icon = a.icon,
            tip = a.whyNot and function() return row.item and a.whyNot(row.item) or a.tip end or a.tip })
        b:SetPoint("LEFT", row.actions, "LEFT", x, 0)
        x = x + a.width + GAP
        row.buttons[a.key] = b
    end
end

-- A row's tooltip: what the search finds, when it last ran and what that found, uncut, then the table's own lines.
local function rowTip(t, item)
    local cells, Fact = t.cells(item), NS.Tip.Fact
    local lines = NS.Tip.List(Fact(L["What it finds"], cells.finds), Fact(L["Last run"], cells.last),
        Fact(L["Found"], cells.found ~= NONE and cells.found or nil))
    for _, line in ipairs(t.tip(item)) do lines[#lines + 1] = line end
    return lines
end

local function createRow(t)
    return function(row)
        row.cells = {}
        for _, c in ipairs(t.columns) do
            if c.key ~= "actions" then row.cells[c.key] = text(row, "GameFontHighlightSmall", c.token or "text.body") end
        end
        buildActions(row, t)
        row:SetScript("OnClick", function(self) if self.item and t.click then t.click(self.item) end end)
        row:SetScript("OnEnter", function(self) self.hot = true NS.UI.ListRow(self, rowState(t, self)) end)
        row:SetScript("OnLeave", function(self) self.hot = false NS.UI.ListRow(self, rowState(t, self)) end)
        NS.Tip.Attach(row, function(self) return self.item and rowTip(t, self.item) end,
            function(self) return self.item and self.item.name end)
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
    row.actions:ClearAllPoints()
    row.actions:SetPoint("LEFT", row, "LEFT", layout.actions.x, 0)
    row.actions:SetWidth(layout.actions.w)
end

local function bindRow(t)
    return function(row, index)
        local item = t.items[index]
        row.item, row.stripe = item, index % 2 == 0
        layRow(row, t.head.layout)
        for key, value in pairs(item and t.cells(item) or {}) do row.cells[key]:SetText(value) end
        row.actions:SetShown(item ~= nil)
        for _, a in ipairs(item and t.actions or {}) do
            if a.whyNot then row.buttons[a.key]:SetEnabled(a.whyNot(item) == nil) end
        end
        NS.UI.ListRow(row, rowState(t, row))
    end
end

-- The heading band over a table: a wash of the accent with a thick left edge, the title and its count.
local function buildBand(host, t)
    local band = CreateFrame("Frame", nil, host)
    band:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
    band:SetPoint("TOPRIGHT", host, "TOPRIGHT", 0, 0)
    band:SetHeight(P.TITLE_H - 2)
    band.wash = band:CreateTexture(nil, "BACKGROUND")
    band.wash:SetAllPoints(band)
    band.edge = band:CreateTexture(nil, "ARTWORK")
    band.edge:SetPoint("TOPLEFT", band, "TOPLEFT", 0, 0)
    band.edge:SetPoint("BOTTOMLEFT", band, "BOTTOMLEFT", 0, 0)
    band.edge:SetWidth(BAND_EDGE)
    NS.SkinPaint(band, function()
        local r, g, b = NS.SkinColor("text.accent")
        if not r then return end
        band.wash:SetColorTexture(r, g, b, BAND_ALPHA)
        band.edge:SetColorTexture(r, g, b, 1)
    end)
    t.titleText = text(band, "GameFontNormalLarge", "text.heading")
    t.titleText:SetPoint("LEFT", band, "LEFT", BAND_EDGE + 6, 0)
    t.titleText:SetText(t.title)
    t.countText = text(band, "GameFontHighlight", "text.body")
    t.countText:SetPoint("LEFT", t.titleText, "RIGHT", 8, 0)
    NS.UI.HoverText(band, t.countText, t.countTip)
    if t.hint then
        t.hintText = text(band, "GameFontHighlightSmall", "text.body")
        t.hintText:SetPoint("RIGHT", band, "RIGHT", -8, 0)
        t.hintText:SetText(t.hint)
    end
    if t.clear then
        t.clearButton = NS.UI.Button(band, 70, L["Clear all"], function() t.clear() end,
            { height = P.TITLE_H - 8, tip = L["Removes every recent search, after asking."] })
        t.clearButton:SetPoint("RIGHT", band, "RIGHT", -4, 0)
    end
    t.band = band
end

-- One table under its band, in its own frame `t.host`: { columns, title, hint, clear, empty, actions, click,
-- tip, countTip, cells, isSelected }, `items` set at the paint.
local function buildTable(parent, t)
    local host = CreateFrame("Frame", nil, parent)
    t.host, t.items = host, {}
    buildBand(host, t)
    t.head = buildHeader(host, t.columns)
    t.body = CreateFrame("Frame", nil, host)
    t.body:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -P.TITLE_H - P.HEADER_H - 1)
    t.body:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
    if type(NS.Widgets.VirtualList) == "function" then
        t.list = NS.Widgets.VirtualList(t.body, { rowHeight = P.ROW_H, owner = addonName,
            count = function() return #t.items end, create = createRow(t), bind = bindRow(t) })
    end
    t.emptyText = text(host, "GameFontHighlight", "text.muted")
    t.emptyText:SetPoint("TOPLEFT", t.body, "TOPLEFT", 12, -9)
    t.emptyText:SetPoint("TOPRIGHT", t.body, "TOPRIGHT", -12, -9)
    t.emptyText:SetWordWrap(true)
    t.emptyText:SetText(t.empty)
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

local RUN_TIP = L["Runs this search now."]

local function foundOrNone(words) return words ~= "" and words or NONE end

local function savedTable()
    return {
        columns = P.SAVED, title = L["Saved searches"], hint = L["click a row for what changed since last run"],
        countTip = L["How many searches you have saved."],
        empty = L["No saved searches yet. Type a search above, or fill one in with Build…, then press Save."],
        actions = {
            { key = "run", label = L["Run"], width = RUN_W, tip = RUN_TIP,
              whyNot = NS.Saved.WhyNot, fn = function(e) NS.Saved.Run(e.id) end },
            { key = "edit", label = L["Edit"], width = RUN_W, tip = L["Change its name or what it searches for."],
              fn = function(e) NS.SearchBuilder.Open({ savedId = e.id }) end },
            { key = "remove", icon = "close", width = REMOVE_W, tip = L["Deletes this search, after asking."],
              fn = function(e) NS.SavedDetail.AskDelete(e.id) end },
        },
        click = function(e) NS.SavedDetail.Select(e.id) end,
        tip = function(e) return NS.Saved.TipText(e) end,
        cells = function(e)
            return { name = e.name, finds = NS.Saved.WhatText(e), last = NS.Saved.LastRunText(e),
                found = foundOrNone(foundCell(e)) }
        end,
        isSelected = function(e) return e.id == NS.SavedDetail.Selected() and NS.MainWindow.CardKey() == nil end,
    }
end

local function recentTable()
    return {
        columns = P.RECENT, title = L["Recent"], clear = function() NS.SavedDetail.AskClearRecent() end,
        countTip = L["How many searches you ran lately. The last %d are kept."]:format(NS.Saved.RECENT_CAP),
        empty = L["No recent searches yet. The searches you run are listed here."],
        actions = {
            { key = "run", label = L["Run"], width = RUN_W, tip = RUN_TIP,
              fn = function(r) NS.SearchTab.Submit(r.text) end },
            { key = "save", label = L["Save"], width = RUN_W, tip = L["Keeps it under Saved searches."],
              fn = function(r) NS.SearchBuilder.Open({ spec = r.text, saving = true }) end },
            { key = "remove", icon = "close", width = REMOVE_W, tip = L["Removes it from this list."],
              fn = function(r) NS.Saved.RemoveRecent(r.text) end },
        },
        tip = function(r) return { NS.Tip.Fact(L["Sends"], r.text) } end,
        cells = function(r)
            return { name = r.text, finds = NS.Saved.WordsOf(NS.Saved.Terms(r.text)), last = NS.Saved.SinceText(r.t),
                found = foundOrNone(NS.Saved.FoundText(r)) }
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

local relayDue = false   -- a relay is timed

-- However many size changes a frame brings, one relay on the next. The addon's own timer, so the stand-down
-- cancels it (slash-commands-§7); a size changed while stood down is laid out by the next paint.
local function onSize(host)
    if relayDue or NS.IsStoodDown() then return end
    relayDue = true
    NS.addon:ScheduleTimer(function()
        relayDue = false
        relay(host)
    end, 0)
end

--- Build the page into `host`, the Search tab's list area.
--- @param host table
function P.Build(host)
    host.saved = buildTable(host, savedTable())
    host.recent = buildTable(host, recentTable())
    host.saved.host:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
    host.saved.host:SetPoint("TOPRIGHT", host, "TOPRIGHT", 0, 0)
    host.recent.host:SetPoint("TOPLEFT", host.saved.host, "BOTTOMLEFT", 0, -TABLE_GAP)
    host.recent.host:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
    host:SetScript("OnSizeChanged", onSize)
end

--- The saved table's height in `room` pixels for `saved` and `recent` rows (see THE ROOM), pure.
--- @param room number
--- @param saved number
--- @param recent number
--- @return number
function P.SavedHeight(room, saved, recent)
    local fixed = P.TITLE_H + P.HEADER_H + 1
    saved, recent = math.max(saved, P.EMPTY_ROWS), math.max(recent, P.EMPTY_ROWS)
    local function high(rows) return fixed + rows * P.ROW_H end
    local spare = room - TABLE_GAP
    local want = math.max(high(math.min(saved, P.SAVED_ROWS)), math.min(high(saved), spare - high(recent)))
    local give = spare - high(math.min(recent, P.MIN_ROWS))
    return math.max(high(math.min(saved, P.MIN_ROWS)), math.min(want, give))
end

-- One table's count, empty line, header and rows.
local function paintTable(t)
    t.countText:SetText(#t.items > 0 and tostring(#t.items) or "")
    t.emptyText:SetShown(#t.items == 0)
    layHeader(t.head)
    if t.list then
        t.list:Resize()
        t.list:Refresh()
    end
end

local function paintTables(saved, recent)
    paintTable(saved)
    paintTable(recent)
end

--- One paint of the page (the Search tab's paint while no search is in hand).
--- @param host table
function P.Refresh(host)
    local saved, recent = host.saved, host.recent
    saved.items, recent.items = NS.Saved.List(), NS.Saved.Recent()
    laySaved(host)
    saved.hintText:SetShown(#saved.items > 0)
    recent.clearButton:SetShown(#recent.items > 0)
    NS.SearchWords.ReadingOnce(paintTables, saved, recent)
end

--- The footer's line: "4 saved searches", "1 saved search", or empty with none.
--- @return string
function P.FooterText()
    local n = NS.Saved.Count()
    if n == 0 then return "" end
    if n == 1 then return L["1 saved search"] end
    return L["%d saved searches"]:format(n)
end

local paintDue = false   -- a paint for a change of the player is timed

--- The player's zone, level or guild changed: the page on show is painted again on the next frame, when the client
--- answers the new one (see THE VALUES OF NOW).
function NS.addon.OnMyselfChanged()
    if paintDue or NS.IsStoodDown() then return end
    if not (NS.Window.IsShown() and NS.MainWindow.ActiveTab() == "search" and NS.WhoRunner.IsIdle()) then return end
    paintDue = true
    NS.addon:ScheduleTimer(function()
        paintDue = false
        NS.Window.Render()
    end, 0)
end

for _, event in ipairs({ "ZONE_CHANGED_NEW_AREA", "PLAYER_LEVEL_UP", "PLAYER_GUILD_UPDATE" }) do
    NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { event, "OnMyselfChanged" }
end

-- The stand-down cancels every timer after its steps run (core/BetterWho.lua), so the timed ones only need
-- forgetting, or no later drag would lay the page out and no later change paint it.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() relayDue, paintDue = false, false end
