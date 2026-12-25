local addonName, NS = ...
-- modules/HistoryTab.lua — NS.HistoryTab, the window's History tab (BW-HIST, spec §7; approved in
-- inputs/mockups/history-insights.html, built like Ka0s Loot History's History tab): one row per
-- sighting (When, Player, Lvl with a level-up mark, Race, Class, Guild, Zone with the sub-zone after it in
-- the muted color, Source, Seen by), the filter bar (Group by; Date; the search box; Save, Reset, Clear,
-- Export; Source, Zone, Class, Level, Guild, Seen by), sortable headers, group heads that fold, the row menu (Open card,
-- Whisper, Delete sighting, Forget player) and the footer (shown of total, players, the database's
-- size). A row click shows that person's card in the right pane (NS.MainWindow.ShowCard).
--
-- A ROW'S COLORS AND TOOLTIP. The player and the class wear the player's class color, Seen by that of the
-- character (NS.Store.CharClass, once known); they are set on every bind, so a pooled row never keeps the
-- last one's and a skin switch repaints them with the window. The tooltip says the full date, a level-up,
-- and in full every cell the column cuts.
--
-- THE MODEL IS modules/HistoryView.lua's: the views (live, saved, stock; Save / Reset / Clear), the
-- matcher, the gather, the order and the groups. The filter bar is modules/FilterBar.lua's, shared
-- with the Insights tab. This file keeps the tab's gathered rows and draws them.
--
-- THE READ RUNS IN STEPS. A read is a job of stages, one step a frame (NS.Store.CHUNK_MS each,
-- C_Timer.After between them): the gather (NS.HistoryView.NewGather), the order (NewOrder), the items
-- (NewItems: group heads and rows) and the store's size (NS.Store.StatsWalker), so a large history
-- never stalls a frame on the read, the sort, the grouping or the footer's size (BW-VFY-M5); the rows
-- on show stay until the job lands, and it lands in O(1). A filter change starts a new read; a sort,
-- grouping or fold change starts a re-order of the rows in hand (the order and the items stages
-- only), its rows on show likewise until it lands. A change to the store (NS.MSG.PERSON_UPDATED)
-- marks the rows stale: while the tab is on show they are read again at most once every HT.Interval()
-- seconds (RELOAD_S, longer after a slow read), and when the tab is next shown otherwise. The row menu's own changes (Delete sighting,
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
HT.BAR_H, HT.HEADER_H, HT.ROW_H = NS.FilterBar.BAR_H, 20, 22
HT.RELOAD_S = 2
-- A stale re-read waits at least RELOAD_SCALE times as long as the last read took (BW-PERF, builder's
-- call): at 150,000 sightings a read is seconds of 4 ms frames, so in a busy city the tab reads at
-- most a quarter of the time instead of all of it.
HT.RELOAD_SCALE = 3
local GAP = 4

-- The columns, left to right: a fixed width, or a share of what the fixed ones leave. The shares are
-- the pixels each gets at the default window size, where the longest common words fit. `wideNames` is
-- the share where a character is "First Surname" (NS.Compat.RegionalNames, WoW Forever): two words of up
-- to 12 letters, the room taken from its short classic races and classes, the guild and the zone.
HT.COLUMNS = {
    { key = "when",   label = L["When"],    width = 92, tip = L["When you saw them."] },
    { key = "player", label = L["Player"],  flex = 76, wideNames = 138,
        tip = L["Who you saw, in their class color."] },
    { key = "level",  label = L["Lvl"],     width = 40,
        tip = L["Their level then. An arrow marks a level gained since the sighting before."] },
    { key = "race",   label = L["Race"],    flex = 94, wideNames = 60, tip = L["Their race."] },
    { key = "class",  label = L["Class"],   flex = 76, wideNames = 48, tip = L["Their class."] },
    { key = "guild",  label = L["Guild"],   flex = 130, wideNames = 126, tip = L["The guild they were in then."] },
    { key = "zone",   label = L["Zone"],    flex = 206, wideNames = 180,
        tip = L["The zone they were in, then the place in it."] },
    { key = "source", label = L["Source"],  width = 66,
        tip = L["How you saw them: /who, a nameplate, your target, a mouseover, your group or an inspect."] },
    { key = "by",     label = L["Seen by"], flex = 76, wideNames = 106,
        tip = L["Which of your characters saw them."] },
}

local state = {
    job = nil,          -- the read or re-order in flight (job.kind "read" or "rework")
    serial = 0,         -- one more per gather started (a stale step stops)
    gathered = nil,     -- the filter version the rows in hand (or in flight) were gathered for
    result = nil,       -- the last gather's result, its rows ordered
    resultSerial = 0,   -- one more per result landed
    stale = false,      -- the store changed since the rows were read
    lastLoad = 0,       -- when the last read landed (time())
    readStarted = 0,    -- when the read in flight started (time())
    lastRead = 0,       -- how long the last read took, in seconds (time())
    pendingUntil = 0,   -- a stale re-read is timed to fire by then (time())
    bytes = nil,        -- the store's size at the last gather
    collapsed = {},     -- [groupKey] = true: the folded groups
    collapsedVersion = 0,
    items = nil,        -- the display items on show
    itemsKey = nil,     -- the result, order and fold versions they were built for
}

-- ── the rows ────────────────────────────────────────────────────────────────────────────────

local function shownOnTab()
    return NS.Window.IsShown() and NS.MainWindow.ActiveTab() == TAB
end

local function later(fn)
    if C_Timer and C_Timer.After then C_Timer.After(0, fn) else fn() end
end

-- A job of stages run in turn, a step a frame: each stage is { name, make = fn(ctx) -> job } and its
-- job's Result() lands in ctx[name]; `land(ctx)` once the last is done. A stage that finishes leaves
-- the rest of the step's budget to the next.
local function newChain(kind, stages, land, ctx)
    local i, cur = 1, nil
    ctx = ctx or {}
    local job = { kind = kind }
    function job.Step(budgetMs)
        local start = HV.Clock()
        while i <= #stages do
            if budgetMs and HV.Clock() - start >= budgetMs then return false end
            cur = cur or stages[i].make(ctx)
            -- what is left once the stage is made (a gather's make snapshots the keys, BW-PERF)
            local left = budgetMs and math.max(0, budgetMs - (HV.Clock() - start))
            if left == 0 then return false end
            if not cur.Step(left) then return false end
            ctx[stages[i].name], cur, i = cur.Result(), nil, i + 1
        end
        land(ctx)
        return true
    end
    return job
end

-- What the order and the items stages read of the live view, copied when the stage is made (the live
-- table moves under a click).
local function snapshot()
    local v = HV.View(TAB)
    local folded = {}
    for k in pairs(state.collapsed) do folded[k] = true end
    return { sort = v.sort, desc = v.desc, groupBy = v.groupBy }, HV.Version(TAB).order, folded,
        state.collapsedVersion
end

local function itemsKey(serial, order, folds) return serial .. ":" .. order .. ":" .. folds end

local function sortedBy(view) return tostring(view.sort) .. ":" .. tostring(view.desc == true) end

-- The order and the items stages over the rows `ctx.rows` (or the gather's), stamping what they were
-- made for on ctx.
local function orderStages(stages)
    stages[#stages + 1] = { name = "ordered", make = function(ctx)
        local view, order = snapshot()
        ctx.view, ctx.order = view, order
        return HV.NewOrder(ctx.rows or ctx.gather.rows, view)
    end }
    stages[#stages + 1] = { name = "items", make = function(ctx)
        local view, _, folded, folds = snapshot()
        ctx.folds = folds
        return HV.NewItems(ctx.ordered, view, folded, time())
    end }
    return stages
end

-- The items stage alone, over the rows in hand already in the view's sort (a grouping or fold change).
local function itemsStage(stages)
    stages[#stages + 1] = { name = "items", make = function(ctx)
        local view, order, folded, folds = snapshot()
        ctx.view, ctx.order, ctx.folds = view, order, folds
        return HV.NewItems(ctx.rows, view, folded, time())
    end }
    return stages
end

-- One step of the job `serial`; `sync` while still inside the call that started it (no repaint
-- from inside a paint).
local function step(serial, sync)
    if serial ~= state.serial or not state.job then return end
    if state.job.Step(NS.Store.CHUNK_MS) then
        state.job = nil
        if not sync and NS.Window.IsShown() then NS.Window.Render() end
        return
    end
    later(function() step(serial, false) end)
end

local function start(job)
    state.serial = state.serial + 1
    state.job = job
    step(state.serial, true)
end

-- A read lands: the result, its ordered rows, its items and the store's size, all in hand.
local function landRead(ctx)
    local r = ctx.gather
    r.rows, r.order, r.sortedBy = ctx.ordered, ctx.order, sortedBy(ctx.view)
    state.result = r
    state.resultSerial = state.resultSerial + 1
    state.items, state.itemsKey = ctx.items, itemsKey(state.resultSerial, ctx.order, ctx.folds)
    state.bytes = ctx.stats.bytes
    state.lastLoad = time()   -- the next stale re-read waits HT.Interval() from here
    state.lastRead = state.lastLoad - state.readStarted
end

--- How long a stale re-read waits after the last read landed: RELOAD_S, or RELOAD_SCALE times as
--- long as that read took when that is longer.
--- @return number seconds
function HT.Interval()
    return math.max(HT.RELOAD_S, HT.RELOAD_SCALE * (state.lastRead or 0))
end

--- Read the rows again for the live view: a new read (gather, order, items, size), its first step now,
--- the rest a step a frame. The rows on show stay until it lands.
function HT.Reload()
    state.gathered = HV.Version(TAB).filter
    state.stale, state.lastLoad, state.readStarted = false, time(), time()
    local view, now = HV.View(TAB), time()
    local stages = { { name = "gather", make = function() return HV.NewGather(view, now) end } }
    orderStages(stages)
    stages[#stages + 1] = { name = "stats", make = function() return NS.Store.StatsWalker() end }
    start(newChain("read", stages, landRead))
end

-- The rows in hand re-ordered (a sort or grouping change) or re-grouped (a fold), a step a frame; the
-- items on show stay until it lands.
local function rework()
    local r = state.result
    local serial = state.resultSerial
    local resort = r.sortedBy ~= sortedBy(HV.View(TAB))
    local stages = resort and orderStages({}) or itemsStage({})
    start(newChain("rework", stages, function(ctx)
        if serial ~= state.resultSerial then return end
        if ctx.ordered then r.rows, r.sortedBy = ctx.ordered, sortedBy(ctx.view) end
        r.order = ctx.order
        state.items, state.itemsKey = ctx.items, itemsKey(serial, ctx.order, ctx.folds)
    end, { rows = r.rows }))
end

--- Stop the job in flight (the stand-down).
function HT.Cancel()
    state.serial = state.serial + 1
    state.job, state.gathered = nil, nil
end

--- Whether a read or a re-order is in flight.
--- @return boolean
function HT.Loading() return state.job ~= nil end

--- The last read's result ({ rows, total, people, players, options }), or nil before the first.
--- @return table|nil
function HT.Result() return state.result end

-- Start a re-order when the items on show were built for another sort, grouping or fold, and nothing
-- is in flight.
local function ensureItems()
    local r = state.result
    if not r or state.job then return end
    if state.itemsKey == itemsKey(state.resultSerial, HV.Version(TAB).order, state.collapsedVersion) then return end
    rework()
end

--- The display items on show (NS.HistoryView.Items over the rows in hand): rows and, when grouped,
--- group heads. Empty before the first read lands. A sort, grouping or fold change since starts a
--- re-order (a step a frame) and the items on show stay until it lands.
--- @return table
function HT.Items()
    ensureItems()
    return state.items or {}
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
                if not st.order then
                    if not st.job.Step(budgetMs) then return false end
                    st.order = HV.NewOrder(st.job.Result().rows, HV.Stock())
                    if budgetMs then return false end
                end
                if not st.order.Step(budgetMs) then return false end
                return true, HV.ExportTable(st.order.Result(), title)
            end },
            { key = "currentView", label = L["Current view"], get = function()
                local r = state.result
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
--- A byte count as the footers say it: "3.1 MB", "212 KB" ("" for nil). The Insights tab's footer
--- reads it too.
HT.Size = size

local function keptDays()
    return NS.GetSetting("global.retention.sightingsDays") or NS.defaults.global.retention.sightingsDays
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

-- The filter bar (modules/FilterBar.lua), on this tab's view.
local BAR = {
    tab = TAB, group = true,
    set = function(field, value) return HT.Set(field, value) end,
    options = function() return state.result and state.result.options end,
    save = function() return HT.Save() end,
    reset = function() return HT.Reset() end,
    clear = function() return HT.Clear() end,
    export = function() return HT.Export() end,
}

--- A dimension's menu rows (source, zone, class, level, guild, by), from what the store holds.
--- @param dim string
--- @return table[]
function HT.DimRows(dim) return NS.FilterBar.DimRows(BAR, dim) end

local function barInset()
    local V = NS.Widgets.VIRTUAL_LIST
    return V and (V.BAR_W + V.BAR_GAP) or 0
end

--- The widths of the columns inside `total` pixels: { [key] = { x, w } }.
--- @param total number
--- @return table
function HT.ColumnLayout(total)
    total = type(total) == "number" and total or 0
    local flex = NS.Compat.RegionalNames() and "wideNames" or "flex"
    local fixed, shares = 0, 0
    for _, c in ipairs(HT.COLUMNS) do
        if c.width then fixed = fixed + c.width else shares = shares + c[flex] end
        fixed = fixed + GAP
    end
    local room = math.max(0, total - fixed)
    local out, x = {}, GAP
    for _, c in ipairs(HT.COLUMNS) do
        local w = c.width or math.floor(room * c[flex] / shares)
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
        NS.Tip.Attach(b, c.tip .. " " .. L["Click to sort by it, and again to turn the order round."], c.label)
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

-- A row's zone and its sub-zone: the zone alone when there is no sub-zone or it has the zone's name, and
-- the sub-zone in its place when the zone is not known.
local function placeOf(r)
    local zone, sub = r.zone or "", r.subzone or ""
    if zone == "" then return sub, "" end
    return zone, sub ~= zone and sub or ""
end

-- The words of a column's cell with no color in them.
local function plainCell(key, r)
    if key ~= "zone" then return HV.CELL[key](r) end
    local zone, sub = placeOf(r)
    return sub == "" and zone or zone .. " · " .. sub
end

-- A sighting row's tooltip (see the header).
local function sightingTip(row, r)
    local lines = { L["Seen %s"]:format(date("%d-%b-%Y %H:%M", r.t)) }
    if r.up then lines[#lines + 1] = L["Leveled up since the sighting before."] end
    for _, c in ipairs(HT.COLUMNS) do
        local fs = row.cells[c.key]
        if fs:GetUnboundedStringWidth() > fs:GetWidth() + 0.5 then
            lines[#lines + 1] = L["%s: %s"]:format(c.label, plainCell(c.key, r))
        end
    end
    lines[#lines + 1] = L["Click for their card, right-click for more."]
    return table.concat(lines, "\n")
end

local function rowTip(row)
    local it = row.item
    if not it then return nil end
    if it.kind == "row" then return sightingTip(row, it.row) end
    return it.collapsed and L["Click to unfold this group."] or L["Click to fold this group."]
end

local function rowTipTitle(row)
    local it = row.item
    if not it then return nil end
    if it.kind ~= "row" then return it.label end
    return NS.FilterBar.Tint(HV.CELL.player(it.row), NS.Compat.ClassColor(it.row.class))
end

-- The columns a bind colors by class, and the token each wears without one.
local CLASS_CELLS = { player = "text.heading", class = "text.body", by = "text.body" }

local function createRow(row)
    row.cells = {}
    for _, c in ipairs(HT.COLUMNS) do
        local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(false)
        NS.Skin.Font(fs)
        if not CLASS_CELLS[c.key] then NS.Skin.Text(fs, "text.body") end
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
    NS.Tip.Attach(row, rowTip, rowTipTitle)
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

local function classTint(row, key, token)
    local r, g, b = NS.Compat.ClassColor(token)
    if not r then r, g, b = NS.SkinColor(CLASS_CELLS[key]) end
    row.cells[key]:SetTextColor(r, g, b)
end

local function bindSighting(row, r)
    for key, fs in pairs(row.cells) do
        if key ~= "zone" then fs:SetText(HV.CELL[key](r)) end
    end
    local zone, sub = placeOf(r)
    if sub ~= "" then
        local mr, mg, mb = NS.SkinColor("text.muted")
        zone = zone .. NS.FilterBar.Tint(" · " .. sub, mr, mg, mb)
    end
    row.cells.zone:SetText(zone)
    classTint(row, "player", r.class)
    classTint(row, "class", r.class)
    classTint(row, "by", NS.Store.CharClass(r.by))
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
    pane.header = buildHeader(pane, NS.FilterBar.Build(pane, BAR))
    buildList(pane, pane.header)
end

-- ── the paint ───────────────────────────────────────────────────────────────────────────────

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
-- re-read interval has passed. A re-order in flight gives way to a read.
local function due()
    if state.job and state.job.kind == "read" then return state.gathered ~= HV.Version(TAB).filter end
    if not state.result or state.gathered ~= HV.Version(TAB).filter then return true end
    return state.stale and time() - state.lastLoad >= HT.Interval()
end

--- One paint of the tab (MainWindow's paint while History is the active tab).
--- @param pane table
function HT.Refresh(pane)
    if due() then HT.Reload() end
    NS.FilterBar.Paint(pane, BAR)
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

-- The store's changes mark the rows stale; while the tab is on show, one re-read is timed HT.Interval()
-- seconds on. On this file's own bus target (architecture-§4), which the bus record takes down with
-- the addon and replays on the stand-up (core/Bus.lua).
local function onPersonUpdated()
    state.stale = true
    if time() < state.pendingUntil or not shownOnTab() then return end
    if not (C_Timer and C_Timer.After) then return end
    local wait = HT.Interval()
    state.pendingUntil = time() + wait
    C_Timer.After(wait, function()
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
