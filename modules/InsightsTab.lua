local _, NS = ...
-- modules/InsightsTab.lua — NS.InsightsTab, the window's Insights tab (BW-INS, spec §7; approved in
-- inputs/mockups/history-insights.html, built like Ka0s Loot History's Insights tab): the filter bar
-- the History tab has (modules/FilterBar.lua, without Group by), eight tiles (sightings, players,
-- guilds, new this week, inspected, grouped with, busiest hour, most seen), the weekday by hour heatmap of
-- sightings (the library's) and eleven sections (NS.Insights.SECTIONS), every figure following the
-- bar. The footer says shown of total, players, and the database's size. The most seen tile and a most
-- grouped player's bar open that person's card, which shows on the History tab: this one is `wide`, the
-- whole window with no right pane.
--
-- THE LAYOUT (docs/superpowers/specs/2026-12-26-feedback-2-mockups.html). The tiles, the heatmap across
-- the width, then the sections in LAYOUT's rows, whose headings line up. From IT.WIDE_W up the tiles are
-- one row; narrower, they are four a row and the sections one under the other. A tile's caption wraps rather than being cut, and every tile grows by a line when one does. A section with nothing
-- to draw keeps its heading over one muted line.
--
-- THE COLORS. A bar's label is white (text.highlight), or the class's color with its bar. A level band and a
-- source keep a color of their own from the skin's chart.series, by what they are and never by rank; zones,
-- guilds and races share the chart's one color. The heatmap runs from that palette's green through its
-- yellow to its red.
--
-- THE MODEL IS modules/Insights.lua's (the tally and the figures); the view is modules/HistoryView.lua's,
-- on the tab "insights", so this tab keeps its own live and saved view (Save / Reset / Clear as on
-- the History tab, `profile.savedViews.insights`) and shares the History tab's matcher.
--
-- THE TALLY RUNS IN STEPS (builder's call on caching): NS.Insights.NewFigures walks the store a step a frame
-- (NS.Reads, LibKa0s-Stepper-1.0), at once when it fits one step, and only the last result
-- is kept, keyed by the view's filter version. A filter change is a new tally; the figures on show stay until it lands. A change to the
-- store (NS.MSG.PERSON_UPDATED) marks them stale: while the tab is on show they are read again at
-- most once every IT.Interval() seconds (RELOAD_S, longer after a slow tally), and when the tab is
-- next shown otherwise. The footer's store size
-- is read after the tally the same way, a step a frame (NS.Store.StatsWalker, BW-VFY-M5), and the
-- figures land with it. In a fight a large tally waits for its end (modules/Reads.lua): the figures on show
-- stay, and with none for the filters on show the pane says that it waits. Nothing is computed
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
IT.WIDE_W = 900     -- the least content width that takes one row of tiles and the columns
IT.COL_GAP = 26     -- between two columns
-- The sections side by side in a wide window, a row at a time.
local LAYOUT = { { "class", "level", "source" }, { "groupPlayers", "groupGuilds" }, { "zone", "guild" },
    { "race", "tree" }, { "days", "by" } }
-- The heatmap's low, middle and high colors, as places in the chart palette: green, yellow, red.
local RAMP = { 4, 3, 1 }
local EMPTY_H = 16
local PAUSED = L["Paused while you are in combat. Your figures show when the fight ends."]
local SCROLL_STEP = 40
local SECTION_GAP = 16
-- A tile's caption, as the library's card lays it: its side margins and the room under it; and its line
-- height when the font answers none.
local CAPTION_X, CAPTION_BOTTOM, CAPTION_LINE = 4, 7, 10

local state = {
    job = nil,          -- the tally in flight, then the store's size (NS.Reads.Chain)
    world = nil,        -- what the store read then (NS.Store.World)
    computed = nil,     -- the filter version the figures in hand (or in flight) were tallied for
    result = nil,       -- the last tally's figures
    filter = nil,       -- the filter version they answer
    blank = false,      -- a fight holds the tally of another filter: the figures in hand are not shown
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

-- One step of the tally in flight (NS.Reads.New's).
local function step(budgetMs)
    if state.job and not state.job.Step(budgetMs) then return false end
    state.job = nil
    return true
end

-- The figures are in hand. No repaint from inside the paint that started the tally; otherwise the layout paints
-- a frame after the last step, which already spent its budget (BW-PERF: the two in one frame were 13 ms headless).
local function finished(now)
    if now or not NS.Window.IsShown() then return end
    NS.addon:ScheduleTimer(function() if NS.Window.IsShown() then NS.Window.Render() end end, 0)
end

local reader = NS.Reads.New({ name = "Insights", step = step, done = finished })

-- Go on with the tally in flight.
local function resume()
    if state.job and not reader.IsRunning() then reader.Start() end
end

local function small() return NS.Reads.FitsOneStep((NS.Store.RosterStats())) end

--- Tally the figures again for the live view: at once when the history fits one step, else a step a frame from
--- the next one. The figures on show stay until it lands.
function IT.Reload()
    reader.Cancel()
    state.computed, state.world = HV.Version(TAB).filter, NS.Store.World()
    state.stale, state.lastLoad = false, time()
    local started, filter, view = state.lastLoad, state.computed, HV.View(TAB)
    state.job = NS.Reads.Chain("tally", {
        { name = "figures", make = function() return NS.Insights.NewFigures(view, started) end },
        { name = "stats", make = function() return NS.Store.StatsWalker() end },
    }, function(ctx)
        state.result, state.filter, state.blank = ctx.figures, filter, false
        state.lastLoad = time()
        state.lastRead = state.lastLoad - started
        state.resultSerial = state.resultSerial + 1
        state.bytes = ctx.stats.bytes
        local r = state.result
        NS.Reads.Trace(state, filter, "Insights: %s players, %s sightings of %s shown", r.players, r.shown, r.total)
    end)
    if not (small() and step(NS.Store.CHUNK_MS)) then resume() end
end

--- How long a stale re-read waits after the last tally landed: RELOAD_S, or RELOAD_SCALE times as
--- long as that tally took when that is longer.
--- @return number seconds
function IT.Interval()
    return math.max(IT.RELOAD_S, IT.RELOAD_SCALE * (state.lastRead or 0))
end

--- Stop the tally in flight (the stand-down, the suites).
function IT.Cancel()
    reader.Cancel()
    state.job, state.computed, state.blank = nil, nil, false
end

--- Whether a tally is in flight.
--- @return boolean
function IT.Loading() return state.job ~= nil end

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
            -- the figures on show; while they wait to be read, a tally of its own a step at a time
            -- (BW-PERF: NS.Insights.Compute in one call was a second at 150,000 sightings), and so too when they
            -- are of another world: a tab off screen keeps them until its next paint
            { key = "currentView", label = L["Current view"], prepare = function(budgetMs, st)
                if not st.tally and state.result and state.world == NS.Store.World() and not state.blank then
                    return true, NS.Insights.ExportTable(state.result, title)
                end
                local same, why = NS.Reads.SameWorld(st)
                if not same then return true, false, why end
                st.tally = st.tally or NS.Insights.NewTally(HV.View(TAB), time())
                st.walker = st.walker or NS.Store.Walker(nil, true)
                local _, done = st.walker.Process(budgetMs, st.tally.Add)
                if not done then return false end
                return true, NS.Insights.ExportTable(st.tally.Result(), title)
            end },
        },
    }
end

--- Open the export modal. Refused while stood down. On a degraded install it says why and builds nothing.
--- @return boolean
function IT.Export()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return false end
    local win = NS.ExportWindow and NS.ExportWindow()
    if not (win and win:Open(IT.ExportView())) then
        NS.Print(L["%s, so the export window is unavailable."]:format(NS.LIBKA0S_MISSING))
        return false
    end
    return true
end

-- ── the footer ──────────────────────────────────────────────────────────────────────────────

-- Whether a tally is in flight with no figures to show meanwhile.
local function waiting() return state.job ~= nil and (state.result == nil or state.blank) end

--- The footer's two lines: "Showing 2 of 7 sightings · 2 players" (or that it reads, or waits out a fight, while
--- there are no figures to show), and "Database ~3.1 MB".
--- @return string left, string right
function IT.FooterText()
    local r = state.result
    if waiting() then return NS.Reads.WaitText(), "" end
    if not r then return "", "" end
    local th = NS.Insights.Thousands
    return L["Showing %s of %s sightings · %s"]:format(th(r.shown), th(r.total),
            r.players == 1 and L["1 player"] or L["%s players"]:format(th(r.players))),
        L["Database ~%s"]:format(NS.HistoryTab.Size(state.bytes))
end

--- What the footer's lines are, by side (MainWindow's footerTip); nil while it says what is waited for.
--- @param side string "left" or "right"
--- @return string|nil
function IT.FooterTip(side)
    if waiting() then return nil end
    if side == "right" then return NS.HistoryTab.DATABASE_TIP end
    return L["The sightings the filters keep, out of all in your history, and how many players they are of."]
end

-- What the pane says instead of figures, or nil (a tally in flight has its loading state).
local function emptyText(pane)
    if not pane.ctx then return L["%s, so the Insights charts are unavailable."]:format(NS.LIBKA0S_MISSING) end
    local r = state.result
    if not r then return nil end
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
    local blankFigures = { tiles = {} }
    for i, tile in ipairs(NS.Insights.Tiles(blankFigures)) do
        local card = ctx:card(pane.content, tile.caption)
        card.key = tile.key
        pane.cards[i] = card
    end
    for _, sec in ipairs(NS.Insights.SECTIONS) do
        pane.headers[sec] = ctx:sectionHeader(pane.content, NS.Insights.SectionTitle(sec))
    end
    pane.headers.heat = ctx:sectionHeader(pane.content, L["When people are online"])
    pane.strip = ctx:strip(pane.content)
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
    NS.Reads.FollowPane(pane, reader.Cancel, resume)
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
    return { tile.value, NS.Tip.Fact(L["Seen"], L["%d×"]:format(tile.n)), NS.Tip.Hint(L["Click to open their card on the History tab."]) }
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
    local tiles = NS.Insights.Tiles(r)
    -- the most seen tile's caption holds a figure
    for i, tile in ipairs(tiles) do pane.cards[i].label:SetText(tile.caption) end
    local cardH = layCaptions(pane, each)
    for i, tile in ipairs(tiles) do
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

-- The bars' labels (but NAMED's) and the heatmap's days: white.
local function white(ctx)
    local r, g, b = NS.SkinColor("text.highlight")
    return r and { r, g, b } or ctx.colors.body
end

-- A day's sightings (`h` nil) or an hour's over the week (`wd` nil), a label's hover on the map.
local function heatSum(cells, wd, h)
    local n = 0
    for d = wd or 1, wd or 7 do
        for c = h or 0, h or 23 do n = n + cells[d][c] end
    end
    return { h and NS.Insights.HourLabel(h) or NS.Insights.WEEKDAYS[wd], NS.Tip.Fact(L["Sightings"], tostring(n)) }
end

local function heatGrid(ctx, r)
    local I = NS.Insights
    return {
        rows = I.WEEKDAY_SHORT, cols = 24, max = r.heat.max,
        count = function(row, c) return r.heat.cells[row][c - 1] end,
        colLabel = function(c) return (c - 1) % 6 == 0 and ("%02d"):format(c - 1) or nil end,
        rowTip = function(row) return heatSum(r.heat.cells, row, nil) end,
        colTip = function(c) return heatSum(r.heat.cells, nil, c - 1) end,
        info = function(row, c, n)
            return { I.WEEKDAYS[row] .. " " .. I.HourLabel(c - 1),
                NS.Tip.Fact(L["Sightings"], tostring(n)) }
        end,
        ramp = function()
            return { ctx:paletteColor(RAMP[1]), ctx:paletteColor(RAMP[2]), ctx:paletteColor(RAMP[3]) }
        end,
        rowColor = function() return white(ctx) end,
        legend = { few = L["Fewer"], many = L["More"],
            tip = { L["Sightings in an hour"], L["Red is the busiest: %d. An empty hour has no color."]:format(r.heat.max) } },
    }
end

local function hideAll(pane)
    for _, card in ipairs(pane.cards) do card.frame:Hide() end
    for _, h in pairs(pane.headers) do h:Hide() end
    pane.strip:Hide()
end

local function paintEmptyLine(ctx, f) ctx.paint(f.text, ctx.colors.muted) end

local function makeEmptyLine(ctx, parent)
    local f = CreateFrame("Frame", nil, parent)
    f.text = ctx.text(f, ctx.fonts.label, "LEFT")
    f.text:SetAllPoints(f)
    f._reskin = paintEmptyLine
    paintEmptyLine(ctx, f)
    return f
end

-- A section with nothing to draw: its heading over one muted line. `at` = { x, w }.
local function placeEmpty(pane, sec, y, at)
    local ctx = pane.ctx
    y = ctx:placeHeader(pane.headers[sec], y, at.x)
    local f = ctx:acquire(ctx:Pool("empty"), makeEmptyLine)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", pane.content, "TOPLEFT", at.x, y)
    f:SetSize(at.w, EMPTY_H)
    f.text:SetText(NS.Insights.SectionEmpty(sec))
    return y - EMPTY_H - SECTION_GAP
end

-- The new players' columns, one a day.
local function placeStrip(pane, rows, y, at)
    local buckets = {}
    for i, row in ipairs(rows) do buckets[i] = { count = row.n, label = row.label, info = row.tip } end
    local ctx = pane.ctx
    return ctx:renderStrip(ctx:Pool("days"), pane.headers.days, pane.strip, buckets, y, at.w + 2 * at.x, at.x)
end

-- The sections of people: a name takes its class's color, as names do everywhere. Every other label is white.
local NAMED = { groupPlayers = true, by = true }

local function openRow(bar)
    if bar._openKey then NS.MainWindow.ShowCard(bar._openKey) end
end

-- One section at the cursor `y` (the library takes a width with the margin on both sides); answers the
-- cursor under it.
local function placeSection(pane, sec, y, at)
    local rows = NS.Insights.Rows(state.result, sec)
    if #rows == 0 then return placeEmpty(pane, sec, y, at) end
    if sec == "days" then return placeStrip(pane, rows, y, at) end
    local ctx = pane.ctx
    local label = white(ctx)
    for _, row in ipairs(rows) do
        row.labelColor = NAMED[sec] and row.color or label
        if row.slot then row.color = ctx:paletteColor(row.slot) end
    end
    local pool = ctx:Pool(sec)
    y = ctx:renderBarSection(pool, pane.headers[sec], rows, y, at.w + 2 * at.x, at.x)
    if sec == "groupPlayers" then
        for i, bar in ipairs(pool.active) do
            bar._openKey = rows[i].openKey
            bar:SetScript("OnMouseUp", openRow)
        end
    end
    return y
end

-- The heatmap across the width, then the sections (THE LAYOUT in the header); answers the cursor under them.
local function placeSections(pane, y, w)
    local pad = IT.PAD
    y, pane.heatCells = pane.ctx:renderHeatmap("heat", pane.headers.heat, heatGrid(pane.ctx, state.result), y, w, pad)
    if w < IT.WIDE_W then
        for _, sec in ipairs(NS.Insights.SECTIONS) do y = placeSection(pane, sec, y, { x = pad, w = w - pad * 2 }) end
        return y
    end
    for _, secs in ipairs(LAYOUT) do
        local colW = math.floor((w - pad * 2 - IT.COL_GAP * (#secs - 1)) / #secs)
        local low = y
        for i, sec in ipairs(secs) do
            low = math.min(low, placeSection(pane, sec, y, { x = pad + (i - 1) * (colW + IT.COL_GAP), w = colW }))
        end
        y = low
    end
    return y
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

-- Whether the figures in hand must be tallied again: none yet, a filter changed since, or stale, the
-- re-read interval passed and no fight holding it.
local function due()
    if state.job then return state.computed ~= HV.Version(TAB).filter end
    if not state.result or state.computed ~= HV.Version(TAB).filter then return true end
    return state.stale and not NS.Reads.Held() and time() - state.lastLoad >= IT.Interval()
end

-- Figures of another world (test mode, a simulation) are not this one's: they go, and any tally of them.
local function dropOtherWorld()
    if state.world == NS.Store.World() then return end
    IT.Cancel()
    state.result = nil
end

-- A tally in flight that a fight holds: figures that answer the filters on show stay, and it is put off until after the
-- fight; figures of another filter are taken down until it lands.
local function heedFight()
    if not (state.job and NS.Reads.Held()) then return end
    if state.result and state.filter == HV.Version(TAB).filter then
        reader.Cancel()
        NS.Debug("Reads", "Insights: a tally is put off until after the fight")
        state.job, state.computed, state.stale, state.lastLoad = nil, state.filter, true, 0
    else
        if not state.blank then NS.Debug("Reads", "Insights: held by the fight, its figures are of other filters") end
        state.blank = true
    end
end

--- One paint of the tab (MainWindow's paint while Insights is the active tab).
--- @param pane table
function IT.Refresh(pane)
    dropOtherWorld()
    if due() then IT.Reload() end
    heedFight()
    resume()
    NS.FilterBar.Paint(pane, BAR)
    local wait, text = pane.ctx and waiting(), emptyText(pane)
    if wait then text = nil end
    NS.SetLoading(pane.scroll, wait and NS.Reads.WaitText(PAUSED) or nil)
    pane.empty:SetText(text or "")
    pane.empty:SetShown(text ~= nil)
    if not pane.ctx then return end
    if text or wait or not state.result then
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

--- The drawn pane, for the suites: { pane, cards, headers, heatCells, strip, empty, ctx }, or nil before
--- the tab is built.
--- @return table|nil
function IT.Drawn()
    local f = NS.Window.Frame()
    local pane = f and f.panes and f.panes[TAB]
    if not (pane and pane.empty) then return nil end
    return { pane = pane, cards = pane.cards, headers = pane.headers, heatCells = pane.heatCells or {},
        strip = pane.strip, empty = pane.empty, ctx = pane.ctx }
end

NS.MainWindow.RegisterTab(TAB, {
    build = IT.Build,
    refresh = IT.Refresh,
    footer = function() return IT.FooterText() end,
    footerTip = IT.FooterTip,
    wide = true,
})

-- The store's changes mark the figures stale; while the tab is on show, one re-read is timed
-- IT.Interval() seconds on. On this file's own bus target (architecture-§4), which the bus record takes
-- down with the addon and replays on the stand-up (core/Bus.lua).
local function onPersonUpdated()
    state.stale = true
    if NS.IsStoodDown() or time() < state.pendingUntil or not shownOnTab() then return end
    local wait = IT.Interval()
    state.pendingUntil = time() + wait
    NS.addon:ScheduleTimer(function()
        if shownOnTab() then NS.Window.Render() end
    end, wait)
end
IT.__ev = NS.NewBusTarget()
if IT.__ev then IT.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, onPersonUpdated) end

-- The stand-down cancels every timer after its steps run (core/BetterWho.lua), so the timed re-read only
-- needs forgetting, or the next change would not be timed.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    IT.Cancel()
    state.pendingUntil = 0
end
