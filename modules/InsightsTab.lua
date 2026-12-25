local _, NS = ...
-- modules/InsightsTab.lua — NS.InsightsTab, the window's Insights tab (BW-INS, spec §7; approved in
-- inputs/mockups/history-insights.html, built like Ka0s Loot History's Insights tab): the filter bar
-- the History tab has (modules/FilterBar.lua, without Group by), eight tiles (sightings, players,
-- guilds, new this week, busiest zone, busiest hour, most seen, dinged while you watched), five bar
-- sections (players by class, players by level, top zones, top guilds, by source) and the weekday by
-- hour heatmap of sightings (modules/Heatmap.lua), every figure following the bar. The footer says
-- shown of total, players, and the database's size. The most seen tile opens that person's card, which
-- shows on the History tab: this one is `wide`, the whole window with no right pane.
--
-- THE LAYOUT. From IT.WIDE_W up: the tiles in one row, players by class and by level side by side, the
-- heatmap across the width under them (so it is on screen at the stock size), top zones and top guilds side
-- by side, then by source under the shorter column. Narrower: the tiles four a row, the sections one under
-- the other, the heatmap last. A tile's caption wraps rather than being cut, and every tile grows by a line
-- when one does.
--
-- THE MODEL IS modules/Insights.lua's (the tally and the figures); the view is modules/HistoryView.lua's,
-- on the tab "insights", so this tab keeps its own live and saved view (Save / Reset / Clear as on
-- the History tab, `profile.savedViews.insights`) and shares the History tab's matcher.
--
-- THE TALLY RUNS IN STEPS (builder's call on caching): NS.Insights.Run walks the store through
-- NS.Store.AllSightings, a step a frame, and only the last result is kept, keyed by the view's filter
-- version. A filter change is a new tally; the figures on show stay until it lands. A change to the
-- store (NS.MSG.PERSON_UPDATED) marks them stale: while the tab is on show they are read again at
-- most once every IT.Interval() seconds (RELOAD_S, longer after a slow tally), and when the tab is
-- next shown otherwise. The footer's store size
-- is read after the tally the same way, a step a frame (NS.Store.StatsWalker, BW-VFY-M5), and the
-- figures land with it. Nothing is computed
-- while the tab is not on show. The layout (LibKa0s-Charts-1.0 through NS.Charts, pooled) is redrawn
-- only when the result or the width moves.
--
-- DEGRADED. Without LibKa0s-Charts-1.0 the bar and the footer are built and one line says the charts
-- are unavailable (no drawing stub, anti-pattern #73).
--
-- LOAD ORDER. After modules/MainWindow.lua, which it registers its body into at FILE SCOPE, and
-- core/Bus.lua (NS.MSG, NS.NewBusTarget) and core/BetterWho.lua (NS.STAND_DOWN), which it makes its bus
-- target from and appends a step to at FILE SCOPE.

NS.InsightsTab = NS.InsightsTab or {}
local IT = NS.InsightsTab
local HV = NS.HistoryView
local L = NS.L

local TAB = "insights"
IT.RELOAD_S = 2
-- A stale re-read waits at least RELOAD_SCALE times as long as the last tally took (BW-PERF, as the
-- History tab's HT.RELOAD_SCALE).
IT.RELOAD_SCALE = 3
IT.PAD = 8
IT.CARD_GAP = 6
IT.SCROLL_W = 16
IT.WIDE_W = 900     -- the least content width that takes one row of tiles and two columns
IT.COL_GAP = 26     -- between the two columns
local SCROLL_STEP = 40
local SECTION_GAP = 16
-- A tile's caption, as the library's card lays it: its side margins and the room under it; and its line
-- height when the font answers none.
local CAPTION_X, CAPTION_BOTTOM, CAPTION_LINE = 4, 7, 10

local state = {
    handle = nil,       -- the tally in flight (NS.Store.AllSightings' handle)
    serial = 0,         -- one more per tally started (a stale landing is dropped)
    computed = nil,     -- the filter version the figures in hand (or in flight) were tallied for
    result = nil,       -- the last tally's figures
    resultSerial = 0,   -- one more per result landed
    stale = false,      -- the store changed since the figures were read
    lastLoad = 0,       -- when the last tally started, then when it landed (time())
    lastRead = 0,       -- how long the last tally took, in seconds (time())
    pendingUntil = 0,   -- a stale re-read is timed to fire by then (time())
    bytes = nil,        -- the store's size at the last tally
}

-- ── the tally ───────────────────────────────────────────────────────────────────────────────

local function shownOnTab()
    return NS.Window.IsShown() and NS.MainWindow.ActiveTab() == TAB
end

--- Tally the figures again for the live view: the first step now, the rest a step a frame. The
--- figures on show stay until it lands.
function IT.Reload()
    if state.handle then state.handle.Cancel() end
    state.serial = state.serial + 1
    local serial, sync, landed = state.serial, true, false
    state.computed = HV.Version(TAB).filter
    state.stale, state.lastLoad = false, time()
    local started = state.lastLoad
    local stats, handle
    local function land(r)
        landed = true
        state.handle, state.result = nil, r
        state.lastLoad = time()
        state.lastRead = state.lastLoad - started
        state.resultSerial = state.resultSerial + 1
        state.bytes = stats.Result().bytes
        -- no repaint from inside the paint that started it; the layout paints a frame after the last
        -- step, which already spent its budget (BW-PERF: the two in one frame were 13 ms headless)
        if not sync and NS.Window.IsShown() then
            if C_Timer and C_Timer.After then
                C_Timer.After(0, function() if NS.Window.IsShown() then NS.Window.Render() end end)
            else
                NS.Window.Render()
            end
        end
    end
    -- the store's size, a step a frame after the tally
    local function size(r)
        if serial ~= state.serial or (handle and handle.stopped) then return end
        if stats.Step(NS.Store.CHUNK_MS) then return land(r) end
        if C_Timer and C_Timer.After then C_Timer.After(0, function() size(r) end) else size(r) end
    end
    -- the size starts a frame after the tally's last step, which already spent its budget (BW-PERF)
    handle = NS.Insights.Run(HV.View(TAB), time(), function(r)
        if serial ~= state.serial then return end
        stats = NS.Store.StatsWalker()
        if sync or not (C_Timer and C_Timer.After) then return size(r) end
        C_Timer.After(0, function() size(r) end)
    end)
    sync = false
    if not landed then state.handle = handle end
end

--- How long a stale re-read waits after the last tally landed: RELOAD_S, or RELOAD_SCALE times as
--- long as that tally took when that is longer.
--- @return number seconds
function IT.Interval()
    return math.max(IT.RELOAD_S, IT.RELOAD_SCALE * (state.lastRead or 0))
end

--- Stop the tally in flight (the stand-down, the suites).
function IT.Cancel()
    if state.handle then state.handle.Cancel() end
    state.serial = state.serial + 1
    state.handle, state.computed = nil, nil
end

--- Whether a tally is in flight.
--- @return boolean
function IT.Loading() return state.handle ~= nil end

--- The last tally's figures (NS.Insights' result), or nil before the first.
--- @return table|nil
function IT.Result() return state.result end

-- ── the bar's actions ───────────────────────────────────────────────────────────────────────

local function changed()
    if NS.Window.IsShown() then NS.Window.Render() end
end

--- Set one field of the live view (NS.HistoryView.Set) and repaint.
--- @return boolean
function IT.Set(field, value, desc)
    local ok = HV.Set(TAB, field, value, desc)
    if ok then changed() end
    return ok
end

--- Save: the live view becomes the tab's saved view. Test mode refuses and says so.
--- @return boolean
function IT.Save()
    local ok, why = HV.Save(TAB)
    if why == "test" then NS.Print(L["Test mode is a preview, so Save is off."]) end
    return ok
end

--- Reset: the saved view deleted, the stock view live.
function IT.Reset()
    HV.Reset(TAB)
    changed()
end

--- Clear: the saved view (or the stock one) live again.
function IT.Clear()
    HV.Clear(TAB)
    changed()
end

-- ── the export ──────────────────────────────────────────────────────────────────────────────

--- The export modal's view: the figures on show (the tiles, every section's bars and each heatmap
--- cell with sightings), CSV or TSV.
--- @return table
function IT.ExportView()
    local title = L["Export Insights"]
    return {
        title = title,
        formats = { "csv", "tsv" },
        anchorTo = function() return NS.Window.Frame() end,
        datasets = {
            -- the figures on show; before the first tally lands, a tally of its own a step at a time
            -- (BW-PERF: NS.Insights.Compute in one call was a second at 150,000 sightings)
            { key = "currentView", label = L["Current view"], prepare = function(budgetMs, st)
                if not st.tally and state.result then return true, NS.Insights.ExportTable(state.result, title) end
                st.tally = st.tally or NS.Insights.NewTally(HV.View(TAB), time())
                st.walker = st.walker or NS.Store.Walker(nil, true)
                local _, done = st.walker.Process(budgetMs, st.tally.Add)
                if not done then return false end
                return true, NS.Insights.ExportTable(st.tally.Result(), title)
            end },
        },
    }
end

--- Open the export modal. On a degraded install it says why and builds nothing.
--- @return boolean
function IT.Export()
    local win = NS.ExportWindow and NS.ExportWindow()
    if not (win and win:Open(IT.ExportView())) then
        NS.Print(L["%s, so the export window is unavailable."]:format(NS.LIBKA0S_MISSING))
        return false
    end
    return true
end

-- ── the footer ──────────────────────────────────────────────────────────────────────────────

--- The footer's two lines: "Showing 2 of 7 sightings · 2 players" (or "Reading your sightings..."
--- before the first tally lands), and "Database ~3.1 MB".
--- @return string left, string right
function IT.FooterText()
    local r = state.result
    if not r then return state.handle and L["Reading your sightings..."] or "", "" end
    local th = NS.Insights.Thousands
    return L["Showing %s of %s sightings · %s players"]:format(th(r.shown), th(r.total), th(r.players)),
        L["Database ~%s"]:format(NS.HistoryTab.Size(state.bytes))
end

-- What the pane says instead of figures, or nil.
local function emptyText(pane)
    if not pane.ctx then return L["%s, so the Insights charts are unavailable."]:format(NS.LIBKA0S_MISSING) end
    local r = state.result
    if not r then return state.handle and L["Reading your sightings..."] or nil end
    if r.total == 0 then return L["No sightings yet. Everyone you see in the world or through /who appears here."] end
    if r.shown == 0 then return L["No sighting matches the filters."] end
    return nil
end

-- ── construction ────────────────────────────────────────────────────────────────────────────

-- The filter bar (modules/FilterBar.lua), on this tab's view; no Group by (there are no rows to group).
local BAR = {
    tab = TAB, group = false,
    set = function(field, value) return IT.Set(field, value) end,
    options = function() return state.result and state.result.options end,
    save = function() return IT.Save() end,
    reset = function() return IT.Reset() end,
    clear = function() return IT.Clear() end,
    export = function() return IT.Export() end,
    exportTip = L["Copy the figures as CSV or TSV."],
}

-- Scroll to `offset`, held inside the content. The range is worked out from the two heights: a plain
-- scroll frame never pulls its own offset back when the content gets shorter, and the client's
-- GetVerticalScrollRange can lag a layout by a frame.
local function scrollTo(pane, offset)
    local max = math.max(0, (pane.content:GetHeight() or 0) - (pane.scroll:GetHeight() or 0))
    pane.scroll:SetVerticalScroll(math.max(0, math.min(max, offset)))
end

local function buildScroll(pane, bar)
    local scroll = CreateFrame("ScrollFrame", nil, pane)
    scroll:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -4)
    scroll:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", 0, 0)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)
    scroll:EnableMouseWheel(true)
    pane.scroll, pane.content = scroll, content
    scroll:SetScript("OnMouseWheel", function(self, delta)
        scrollTo(pane, (self:GetVerticalScroll() or 0) - delta * SCROLL_STEP)
    end)
    scroll:SetScript("OnSizeChanged", function(self)
        pane.layoutKey = nil
        scrollTo(pane, self:GetVerticalScroll() or 0)
    end)
end

local function buildCharts(pane)
    local ctx = NS.Charts:New(pane.content, NS.ChartsHost())
    pane.ctx, pane.cards, pane.headers = ctx, {}, {}
    local blankFigures = { tiles = { sightings = 0, players = 0, guilds = 0, newThisWeek = 0, dinged = 0 } }
    for i, tile in ipairs(NS.Insights.Tiles(blankFigures)) do
        local card = ctx:card(pane.content, tile.caption)
        card.key = tile.key
        pane.cards[i] = card
    end
    for _, sec in ipairs(NS.Insights.SECTIONS) do
        pane.headers[sec] = ctx:sectionHeader(pane.content, NS.Insights.SECTION_TITLE[sec])
    end
    pane.headers.heat = ctx:sectionHeader(pane.content, L["When people are online (sightings by hour and weekday)"])
    -- The most seen tile opens that person's card.
    for _, card in ipairs(pane.cards) do
        if card.key == "mostSeen" then
            card.frame:SetScript("OnMouseUp", function()
                if card.openKey then NS.MainWindow.ShowCard(card.openKey) end
            end)
        end
    end
end

--- Build the tab's body into its pane (MainWindow's build, on the tab's first show).
--- @param pane table
function IT.Build(pane)
    local bar = NS.FilterBar.Build(pane, BAR)
    buildScroll(pane, bar)
    local empty = pane:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    empty:SetPoint("TOPLEFT", pane.scroll, "TOPLEFT", 12, -24)
    empty:SetPoint("TOPRIGHT", pane.scroll, "TOPRIGHT", -12, -24)
    empty:SetJustifyH("CENTER")
    empty:SetWordWrap(true)
    NS.Skin.Font(empty)
    NS.Skin.Text(empty, "text.muted")
    pane.empty = empty
    if NS.Charts then buildCharts(pane) end
end

-- ── the layout ──────────────────────────────────────────────────────────────────────────────

local function contentWidth(pane)
    local w = pane:GetWidth()
    if type(w) ~= "number" or w <= 0 then
        w = NS.Constants.WINDOW.WIDTH - 2 * NS.Constants.WINDOW.INSET
    end
    return math.max(200, w - IT.SCROLL_W)
end

-- A tile's hover: its own, else the library's "caption: figure"; the one that opens a card says so.
local function tileTip(tile)
    if not tile.openKey then return tile.tip end
    return { L["%s: %s"]:format(tile.caption, tile.value), L["Click to open their card on the History tab."] }
end

--- How wide a tile's caption is on one line.
--- @param card table
--- @return number
function IT.CaptionWidth(card)
    local fs = card.label
    return (fs.GetUnboundedStringWidth or fs.GetStringWidth)(fs) or 0
end

-- The height every tile takes when each is `each` wide, its captions laid under the figure: a line more
-- than the library's when a caption needs two.
local function layCaptions(pane, each)
    local plain, line, wraps = NS.Charts.K.CARD_H, 0, false
    for _, card in ipairs(pane.cards) do
        local _, size = card.label:GetFont()
        line = math.max(line, math.ceil(tonumber(size) or 0))
        wraps = wraps or IT.CaptionWidth(card) > each - CAPTION_X * 2
    end
    if line == 0 then line = CAPTION_LINE end
    local top = -(plain - CAPTION_BOTTOM - line)
    for _, card in ipairs(pane.cards) do
        card.label:SetWordWrap(true)
        card.label:ClearAllPoints()
        card.label:SetPoint("TOPLEFT", card.frame, "TOPLEFT", CAPTION_X, top)
        card.label:SetPoint("TOPRIGHT", card.frame, "TOPRIGHT", -CAPTION_X, top)
    end
    return wraps and plain + line + 2 or plain
end

-- The tiles in one row, or four a row in a narrow window; answers the cursor under them.
local function placeCards(pane, r, w)
    local ctx, pad, gap = pane.ctx, IT.PAD, IT.CARD_GAP
    local cols = w >= IT.WIDE_W and 8 or 4
    local each = math.floor((w - pad * 2 - gap * (cols - 1)) / cols)
    local cardH = layCaptions(pane, each)
    for i, tile in ipairs(NS.Insights.Tiles(r)) do
        local card = pane.cards[i]
        local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
        card.frame:ClearAllPoints()
        card.frame:SetPoint("TOPLEFT", pane.content, "TOPLEFT", pad + col * (each + gap), -(pad + row * (cardH + gap)))
        card.frame:SetSize(each, cardH)
        card.openKey = tile.openKey
        ctx:setCard(card, tile.value, tileTip(tile), each - 8)
        card.frame:Show()
    end
    local rows = math.ceil(#pane.cards / cols)
    return -(pad + rows * cardH + (rows - 1) * gap + SECTION_GAP)
end

local function heatGrid(r)
    local I = NS.Insights
    return {
        rows = I.WEEKDAY_SHORT, cols = 24, max = r.heat.max,
        count = function(row, c) return r.heat.cells[row][c - 1] end,
        colLabel = function(c) return (c - 1) % 6 == 0 and ("%02d"):format(c - 1) or nil end,
        info = function(row, c, n)
            return { I.WEEKDAYS[row] .. " " .. I.HourLabel(c - 1),
                n == 1 and L["1 sighting"] or L["%d sightings"]:format(n) }
        end,
    }
end

local function hideAll(pane)
    for _, card in ipairs(pane.cards) do card.frame:Hide() end
    for _, h in pairs(pane.headers) do h:Hide() end
end

-- One bar section at the cursor `y`, `colW` wide from `x` (the library takes a width with the margin on
-- both sides); answers the cursor under it, `y` itself when the section has no bars.
local function placeSection(pane, sec, y, x, colW)
    local rows = NS.Insights.Rows(state.result, sec)
    if #rows == 0 then return y end
    local ctx = pane.ctx
    return ctx:renderBarSection(ctx:Pool(sec), pane.headers[sec], rows, y, colW + 2 * x, x)
end

-- The heatmap across the width at the cursor `y`; answers the cursor under it.
local function placeHeat(pane, y, w)
    y, pane.heatCells = NS.Heatmap.Render(pane.ctx, "heat", pane.headers.heat, heatGrid(state.result), y, w, IT.PAD)
    return y
end

-- The bar sections and the heatmap (see THE LAYOUT in the header): sections in pairs whose headings line
-- up, one left over under the shorter column; answers the cursor under them all.
local function placeSections(pane, y, w)
    local secs, pad = NS.Insights.SECTIONS, IT.PAD
    if w < IT.WIDE_W then
        for _, sec in ipairs(secs) do y = placeSection(pane, sec, y, pad, w - pad * 2) end
        return placeHeat(pane, y, w)
    end
    local colW = math.floor((w - pad * 2 - IT.COL_GAP) / 2)
    local right = pad + colW + IT.COL_GAP
    local ly, ry = y, y
    for i = 1, #secs, 2 do
        if secs[i + 1] then
            y = math.min(ly, ry)
            ly = placeSection(pane, secs[i], y, pad, colW)
            ry = placeSection(pane, secs[i + 1], y, right, colW)
            if i == 1 then
                ly = placeHeat(pane, math.min(ly, ry), w)
                ry = ly
            end
        elseif ly >= ry then
            ly = placeSection(pane, secs[i], ly, pad, colW)
        else
            ry = placeSection(pane, secs[i], ry, right, colW)
        end
    end
    return math.min(ly, ry)
end

local function layout(pane, w)
    local ctx, r = pane.ctx, state.result
    ctx:ReleaseAll()
    hideAll(pane)
    pane.heatCells = {}
    local y = placeSections(pane, placeCards(pane, r, w), w)
    pane.content:SetSize(w, math.max(1, IT.PAD - y))
    scrollTo(pane, pane.scroll:GetVerticalScroll() or 0)
end

-- Whether the figures in hand must be tallied again: none yet, a filter changed since, or stale and
-- the re-read interval has passed.
local function due()
    if state.handle then return state.computed ~= HV.Version(TAB).filter end
    if not state.result or state.computed ~= HV.Version(TAB).filter then return true end
    return state.stale and time() - state.lastLoad >= IT.Interval()
end

--- One paint of the tab (MainWindow's paint while Insights is the active tab).
--- @param pane table
function IT.Refresh(pane)
    if due() then IT.Reload() end
    NS.FilterBar.Paint(pane, BAR)
    local text = emptyText(pane)
    pane.empty:SetText(text or "")
    pane.empty:SetShown(text ~= nil)
    if not pane.ctx then return end
    if text then
        hideAll(pane)
        pane.ctx:ReleaseAll()
        pane.layoutKey = nil
        return
    end
    local w = contentWidth(pane)
    local key = state.resultSerial .. ":" .. w
    if pane.layoutKey == key then return end
    pane.layoutKey = key
    layout(pane, w)
end

--- Mark the tab for a fresh layout on the next paint (a skin switch: the class bars' colors are read
--- when the rows are bound).
function IT.MarkLayout()
    local f = NS.Window.Frame()
    local pane = f and f.panes and f.panes[TAB]
    if pane then pane.layoutKey = nil end
    if shownOnTab() then NS.Window.Render() end
end

--- The drawn pane, for the suites: { pane, cards, headers, heatCells, empty, ctx }, or nil before
--- the tab is built.
--- @return table|nil
function IT.Drawn()
    local f = NS.Window.Frame()
    local pane = f and f.panes and f.panes[TAB]
    if not (pane and pane.empty) then return nil end
    return { pane = pane, cards = pane.cards, headers = pane.headers, heatCells = pane.heatCells or {},
        empty = pane.empty, ctx = pane.ctx }
end

NS.MainWindow.RegisterTab(TAB, {
    build = IT.Build,
    refresh = IT.Refresh,
    footer = function() return IT.FooterText() end,
    wide = true,
})

-- The store's changes mark the figures stale; while the tab is on show, one re-read is timed
-- IT.Interval() seconds on. On this file's own bus target (architecture-§4), which the bus record takes
-- down with the addon and replays on the stand-up (core/Bus.lua).
local function onPersonUpdated()
    state.stale = true
    if time() < state.pendingUntil or not shownOnTab() then return end
    if not (C_Timer and C_Timer.After) then return end
    local wait = IT.Interval()
    state.pendingUntil = time() + wait
    C_Timer.After(wait, function()
        if shownOnTab() then NS.Window.Render() end
    end)
end
IT.__ev = NS.NewBusTarget()
if IT.__ev then IT.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, onPersonUpdated) end

NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() IT.Cancel() end
