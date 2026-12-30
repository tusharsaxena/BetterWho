local addonName, NS = ...
-- modules/HistoryTab.lua — NS.HistoryTab, the window's History tab (BW-HIST, spec §7; approved in
-- inputs/mockups/history-insights.html and docs/superpowers/specs/2026-12-26-feedback-2-mockups.html, built
-- like Ka0s Loot History's History tab): one row per PLAYER, at their newest sighting the view keeps (Last
-- seen, Player, Lvl with a level-up mark, Race, Class, Guild, Zone with the sub-zone after it in the muted
-- color, Rating, Seen, Info, and Source and Seen by on a wide list), the filter bar (Group by; Date; the search box;
-- Save, Reset, Clear, Export; Source, Zone, Class, Level, Guild, Seen by, Seen, Info, Rating), sortable headers,
-- group heads that fold, the row menu (Open card, Whisper, Delete the sighting on show, Always keep, Forget player) and
-- the footer (players, sightings, the database's size). A row click shows that person's card in the right
-- pane (NS.MainWindow.ShowCard).
--
-- SEEN AND INFO. Seen is how often the player was seen over their whole life in the store
-- (NS.Store.SeenCount). Info shows an eye for a player with an inspect; the row's tooltip says what is known
-- and since when (NS.HistoryView.InfoLines).
--
-- RATING is the stars the player gave them (NS.Store.Rating), empty for none. The most stars sort first, and
-- someone not rated last either way round. The sub-zone gives it its room: at the window's least size Zone
-- holds a zone's name, and the row's tooltip says the place in it.
--
-- A ROW'S COLORS AND TOOLTIP. The player and the class wear the player's class color, Seen by that of the
-- character (NS.Store.CharClass, once known); they are set on every bind, so a pooled row never keeps the
-- last one's and a skin switch repaints them with the window. The tooltip says the full date, a level-up,
-- every other cell in full, whatever the list has room for, and what an inspect holds.
--
-- THE MODEL IS modules/HistoryView.lua's: the views (live, saved, stock; Save / Reset / Clear), the
-- matcher, the gather, the order and the groups. The filter bar is modules/FilterBar.lua's, shared
-- with the Insights tab. This file keeps the tab's gathered rows and draws them.
--
-- THE READ RUNS IN STEPS. A read is a job of stages (NS.Reads.Chain), one step a frame through
-- LibKa0s-Stepper-1.0 (NS.Reads.New, NS.Store.CHUNK_MS each): the gather (NS.HistoryView.NewGather),
-- the order (NewOrder), the items (NewItems: group heads and rows) and the store's size (NS.Store.StatsWalker), so a large history
-- never stalls a frame on the read, the sort, the grouping or the footer's size (BW-VFY-M5); the rows
-- on show stay until the job lands, and it lands in O(1). A filter change starts a new read; a sort,
-- grouping or fold change starts a re-order of the rows in hand (the order and the items stages
-- only), its rows on show likewise until it lands. A change to the store (NS.MSG.PERSON_UPDATED)
-- marks the rows stale: while the tab is on show they are read again at most once every HT.Interval()
-- seconds (RELOAD_S, longer after a slow read), and when the tab is next shown otherwise. The row menu's own changes (a sighting deleted,
-- a player forgotten) read again at once. A history that fits one step is read at once (HT.Reload).
--
-- IN A FIGHT a large read waits for its end (modules/Reads.lua). Rows in hand stay and can be sorted, grouped and
-- folded, a store change waits, and a row the player deletes goes (dropFromRows). With no rows for the filters on
-- show, the list says that it waits.
--
-- The list draws through LibKa0s-Widgets-1.0's VirtualList, a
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
HT.STAR = HV.STAR
HT.RELOAD_S = 2
-- A stale re-read waits at least RELOAD_SCALE times as long as the last read took (BW-PERF, builder's
-- call): at 150,000 sightings a read is seconds of 4 ms frames, so in a busy city the tab reads at
-- most a quarter of the time instead of all of it.
HT.RELOAD_SCALE = 3
local GAP = 4
local PAUSED = L["Paused while you are in combat. Your history shows when the fight ends."]

-- The columns, left to right: `width` the pixels each needs, where the longest common words fit (Zone's: a zone's name); a wider
-- list stretches them all alike (HT.ColumnLayout), a narrower one takes from every column but the `fixed`
-- ones. `wideNames` is the need where a character is "First Surname" (NS.Compat.RegionalNames, WoW Forever):
-- two words of up to 12 letters, the room taken from its short classic races and classes. `extra` columns
-- show only where the list has room for every column. Zone takes what is left over first, up to its `full`
-- width, where the place in the zone fits too. `num` reads from the right; `icon` holds no words.
HT.COLUMNS = {
    { key = "when",   label = L["Last seen"], width = 78, fixed = true,
        tip = L["When you last saw them, of the sightings the filters keep."] },
    { key = "player", label = L["Player"],  width = 92, wideNames = 140,
        tip = L["Who you saw, in their class color."] },
    { key = "level",  label = L["Lvl"],     width = 40, fixed = true, num = true,
        tip = L["Their level then. An arrow marks a level gained since the sighting before."] },
    { key = "race",   label = L["Race"],    width = 92, wideNames = 58, tip = L["Their race."] },
    { key = "class",  label = L["Class"],   width = 76, wideNames = 48, tip = L["Their class."] },
    { key = "guild",  label = L["Guild"],   width = 128, tip = L["The guild they were in then."] },
    { key = "zone",   label = L["Zone"],    width = 116, full = 182,
        tip = L["The zone they were in, then the place in it."] },
    { key = "rating", label = L["Rating"],  width = 62, fixed = true,
        tip = L["The stars you gave them on their card."] },
    { key = "seen",   label = L["Seen"],    width = 46, fixed = true, num = true,
        tip = L["How many times you have seen them in all."] },
    { key = "info",   label = L["Info"],    width = 38, fixed = true, icon = true,
        tip = L["An eye marks a player you have inspected. Point at the row to see what is known."] },
    { key = "source", label = L["Source"],  width = 66, extra = true,
        tip = L["How you saw them: /who, a nameplate, your target, a mouseover, your group or an inspect."] },
    { key = "by",     label = L["Seen by"], width = 78, wideNames = 108, extra = true,
        tip = L["Which of your characters saw them."] },
}

-- What the database's size in a footer is, here and on the Insights tab.
HT.DATABASE_TIP = L["About how much memory your history takes. The settings say how long it is kept."]

local state = {
    job = nil,          -- the read or re-order in flight (job.kind "read" or "rework")
    world = nil,        -- what the store read then (NS.Store.World)
    gathered = nil,     -- the filter version the rows in hand (or in flight) were gathered for
    result = nil,       -- the last gather's result, its rows ordered; `filter` the version it answers
    blank = false,      -- a fight holds the read of another filter: the rows in hand are not shown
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
        return HV.NewItems(ctx.ordered, view, folded)
    end }
    return stages
end

-- The items stage alone, over the rows in hand already in the view's sort (a grouping or fold change).
local function itemsStage(stages)
    stages[#stages + 1] = { name = "items", make = function(ctx)
        local view, order, folded, folds = snapshot()
        ctx.view, ctx.order, ctx.folds = view, order, folds
        return HV.NewItems(ctx.rows, view, folded)
    end }
    return stages
end

-- One step of the job in flight (NS.Reads.New's).
local function step(budgetMs)
    if state.job and not state.job.Step(budgetMs) then return false end
    state.job = nil
    return true
end

-- The job is done: the tab repaints, but not from inside the paint that started it.
local function finished(now)
    if not now and NS.Window.IsShown() then NS.Window.Render() end
end

local reader = NS.Reads.New({ name = "History", step = step, done = finished })
-- the rows in hand put in another order: nothing of the history is read, so a fight does not hold it
local sorter = NS.Reads.New({ name = "HistoryOrder", step = step, done = finished, combat = "run" })

local function reading() return state.job ~= nil and state.job.kind == "read" end

-- Go on with the job in flight.
local function resume()
    if not state.job then return end
    local read = reading() and reader or sorter
    if not read.IsRunning() then read.Start() end
end

local function halt()
    reader.Cancel()
    sorter.Cancel()
end

-- Start `job` over `n` players: at once when they fit one step, else a step a frame.
local function start(job, n)
    halt()
    state.job = job
    if not (NS.Reads.FitsOneStep(n) and step(NS.Store.CHUNK_MS)) then resume() end
end

-- A read lands: the result, its ordered rows, its items and the store's size, all in hand.
local function landRead(ctx)
    local r = ctx.gather
    r.rows, r.order, r.sortedBy = ctx.ordered, ctx.order, sortedBy(ctx.view)
    r.filter = state.gathered
    state.result, state.blank = r, false
    state.resultSerial = state.resultSerial + 1
    state.items, state.itemsKey = ctx.items, itemsKey(state.resultSerial, ctx.order, ctx.folds)
    state.bytes = ctx.stats.bytes
    state.lastLoad = time()   -- the next stale re-read waits HT.Interval() from here
    state.lastRead = state.lastLoad - state.readStarted
    NS.Reads.Trace(state, r.filter, "History: %s players of %s shown, %s of %s sightings", r.players, r.people, r.sightings, r.total)
end

--- How long a stale re-read waits after the last read landed: RELOAD_S, or RELOAD_SCALE times as
--- long as that read took when that is longer.
--- @return number seconds
function HT.Interval()
    return math.max(HT.RELOAD_S, HT.RELOAD_SCALE * (state.lastRead or 0))
end

--- Read the rows again for the live view: a new read (gather, order, items, size), at once when the history
--- fits one step, else a step a frame from the next one. The rows on show stay until it lands.
function HT.Reload()
    state.gathered, state.world = HV.Version(TAB).filter, NS.Store.World()
    state.stale, state.lastLoad, state.readStarted = false, time(), time()
    local view, now = HV.View(TAB), time()
    local stages = { { name = "gather", make = function() return HV.NewGather(view, now) end } }
    orderStages(stages)
    stages[#stages + 1] = { name = "stats", make = function() return NS.Store.StatsWalker() end }
    start(NS.Reads.Chain("read", stages, landRead), (NS.Store.RosterStats()))
end

-- The rows in hand re-ordered (a sort or grouping change) or re-grouped (a fold), a step a frame; the
-- items on show stay until it lands.
local function rework()
    local r = state.result
    local serial = state.resultSerial
    local resort = r.sortedBy ~= sortedBy(HV.View(TAB))
    local stages = resort and orderStages({}) or itemsStage({})
    start(NS.Reads.Chain("rework", stages, function(ctx)
        if serial ~= state.resultSerial then return end
        if ctx.ordered then r.rows, r.sortedBy = ctx.ordered, sortedBy(ctx.view) end
        r.order = ctx.order
        state.items, state.itemsKey = ctx.items, itemsKey(serial, ctx.order, ctx.folds)
    end, { rows = r.rows }), #r.rows)
end

--- Stop the job in flight (the stand-down).
function HT.Cancel()
    halt()
    state.job, state.gathered, state.blank = nil, nil, false
end

--- Whether a read or a re-order is in flight.
--- @return boolean
function HT.Loading() return state.job ~= nil end

--- The last read's result ({ rows, total, people, players, sightings, options }), or nil before the first.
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

-- Whether a fight holds a re-read of the whole history.
local held = NS.Reads.Held

-- Bring `key`'s row in hand up to the store while a fight holds the re-read: their newest match now, or no row
-- once they have none. Everything else is read again after the fight.
local function dropFromRows(key)
    local r = state.result
    if not r then return end
    if state.job and not reading() then   -- a sort of the rows as they were
        halt()
        state.job = nil
    end
    local rows, found = {}, false
    for _, row in ipairs(r.rows) do
        if row.key ~= key then
            rows[#rows + 1] = row
        else
            found = true
            local new = HV.PersonRow(HV.View(TAB), key, time())
            rows[#rows + 1] = new
            local less = row.n - (new and new.n or 0)
            r.sightings, r.total = r.sightings - less, r.total - less
            if not new then r.players = r.players - 1 end
            if not NS.Store.Sightings(key)() then r.people = r.people - 1 end
        end
    end
    state.stale = true
    if not found then return end
    r.rows, r.sortedBy, state.itemsKey = rows, nil, nil   -- the next paint puts them in order
end

--- Delete the sighting a row shows (the row menu) and read the rows again: the player's row then shows
--- their next newest match, or goes with their last.
--- @param row table a gathered row
--- @return boolean
function HT.DeleteSighting(row)
    if type(row) ~= "table" then return false end
    local gone = NS.Store.DeleteSighting(row.key, row.t)
    if not gone then return false end
    if held() then dropFromRows(row.key) else HT.Reload() end
    changed()
    return true
end

--- The row menu for `row`: Open card, Whisper, Delete the sighting on show (named by its time, since a
--- player's other sightings stay), Always keep, Forget player (W.ContextMenu rows).
--- @param row table
--- @return table[]
function HT.RowMenu(row)
    local key = row.key
    return {
        { label = L["Open card"], tooltip = L["Show their card on the right."], onClick = function() NS.MainWindow.ShowCard(key) end },
        { label = L["Whisper"], tooltip = L["Open the chat box with a whisper to them."], onClick = function() NS.Card.Run("whisper", key) end },
        { divider = true },
        { label = L["Delete the sighting of %s"]:format(HV.CELL.when(row)),
            tooltip = L["Delete this one sighting. Their other sightings stay."], onClick = function() HT.DeleteSighting(row) end },
        NS.Card.KeepRow(key),
        { label = L["Forget player"], tooltip = L["Delete everything kept about them, after asking."], onClick = function() NS.Card.Run("forget", key) end },
    }
end

-- ── the export ──────────────────────────────────────────────────────────────────────────────

-- Whether a read is in flight with no rows to show meanwhile.
local function waiting() return reading() and (state.result == nil or state.blank) end

-- The export's own read of `view`, a step at a time: every row gathered, then put in order. Refused once
-- test mode or a simulation starts or ends under it (NS.Reads.SameWorld).
local function exportRead(view, title, budgetMs, st)
    local same, why = NS.Reads.SameWorld(st)
    if not same then return true, false, why end
    st.view = st.view or view
    st.job = st.job or HV.NewGather(st.view, time())
    if not st.order then
        if not st.job.Step(budgetMs) then return false end
        st.order = HV.NewOrder(st.job.Result().rows, st.view)
        if budgetMs then return false end
    end
    if not st.order.Step(budgetMs) then return false end
    return true, HV.ExportTable(st.order.Result(), title)
end

--- The export modal's view: All data (every player, gathered a step a frame) and Current view (the
--- rows on show, in their order), one row a player, CSV or TSV.
--- @return table
function HT.ExportView()
    local title = L["Export History"]
    return {
        title = title,
        formats = { "csv", "tsv" },
        anchorTo = function() return NS.Window.Frame() end,
        datasets = {
            { key = "allData", label = L["All data"], prepare = function(budgetMs, st)
                return exportRead(HV.Stock(), title, budgetMs, st)
            end },
            -- the rows on show; while they wait to be read, a read of its own (an export runs in a fight), and
            -- so too when they are of another world: a tab off screen keeps them until its next paint
            { key = "currentView", label = L["Current view"], prepare = function(budgetMs, st)
                if not st.job and state.result and state.world == NS.Store.World() and not waiting() then
                    return true, HV.ExportTable(state.result.rows, title)
                end
                return exportRead(HV.View(TAB), title, budgetMs, st)
            end },
        },
    }
end

--- Open the export modal. Refused while stood down. On a degraded install it says why and builds nothing.
--- @return boolean
function HT.Export()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return false end
    local win = NS.ExportWindow and NS.ExportWindow()
    if not (win and win:Open(HT.ExportView())) then
        NS.Print(L["%s, so the export window is unavailable."]:format(NS.LIBKA0S_MISSING))
        return false
    end
    return true
end

-- ── the footer ──────────────────────────────────────────────────────────────────────────────

local thousands = HV.Thousands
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

--- The footer's two lines: "3,683 players · 4,441 sightings", "Showing 12 of 3,683 players · 40 sightings"
--- when a filter leaves some out (the sightings the filters pass), or that it reads, or waits out a fight, while
--- there are no rows to show; and "Database ~3.1 MB · kept 90 days".
--- @return string left, string right
function HT.FooterText()
    local r = state.result
    if waiting() then return NS.Reads.WaitText(), "" end
    if not r then return "", "" end
    local left = HV.CountText(r.players, r.sightings)
    if r.players < r.people then
        left = L["Showing %s of %s"]:format(thousands(r.players), HV.CountText(r.people, r.sightings))
    end
    return left, L["Database ~%s · kept %d days"]:format(size(state.bytes), keptDays())
end

--- What the footer's lines are, by side (MainWindow's footerTip); nil while it says what is waited for.
--- @param side string "left" or "right"
--- @return string|nil
function HT.FooterTip(side)
    if waiting() then return nil end
    if side == "right" then return HT.DATABASE_TIP end
    return L["The players the filters keep, out of everyone in your history, and how often you saw them."]
end

-- What the list says when it shows no row.
local function emptyText(r)
    if not r or waiting() then return nil end
    if r.total == 0 then return L["No sightings yet. Everyone you see in the world or through /who appears here."] end
    if #r.rows == 0 then return L["No player matches the filters."] end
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

--- A dimension's menu rows (source, zone, class, level, guild, by, seen, info, rating), from what the store holds.
--- @param dim string
--- @return table[]
function HT.DimRows(dim) return NS.FilterBar.DimRows(BAR, dim) end

--- The columns inside `total` pixels, { [key] = { x, w } }: Zone up to its `full` width, then every column
--- stretched alike to fill it. The `extra` ones are left out (no entry) unless every column has the pixels it needs.
--- @param total number
--- @return table
function HT.ColumnLayout(total)
    total = type(total) == "number" and total or 0
    local regional = NS.Compat.RegionalNames()
    local spare = 0   -- what Zone takes past its need
    local function need(c)
        return (regional and c.wideNames or c.width) + (c.full and math.min(spare, c.full - c.width) or 0)
    end
    -- the pixels every column shown needs (the fixed ones apart), and their gaps
    local function sum(extras)
        local fixed, flex, gaps = 0, 0, GAP
        for _, c in ipairs(HT.COLUMNS) do
            if extras or not c.extra then
                if c.fixed then fixed = fixed + need(c) else flex = flex + need(c) end
                gaps = gaps + GAP
            end
        end
        return fixed, flex, gaps
    end
    local extras = true
    local fixed, flex, gaps = sum(true)
    if fixed + flex + gaps > total then
        extras = false
        fixed, flex, gaps = sum(false)
    end
    spare = math.max(0, total - fixed - flex - gaps)
    fixed, flex = sum(extras)
    local room = math.max(0, total - gaps)
    local grow = math.max(1, room / (fixed + flex))
    local flexBy = math.max(0, room - fixed * grow) / flex
    local out, x = {}, GAP
    for _, c in ipairs(HT.COLUMNS) do
        if extras or not c.extra then
            local w = math.floor(need(c) * (c.fixed and grow or flexBy))
            out[c.key] = { x = x, w = w }
            x = x + w + GAP
        end
    end
    return out
end

local function buildHeader(pane, above)
    local head = CreateFrame("Frame", nil, pane)
    head:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -2)
    head:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", -NS.Shared.BarInset(), -2)
    head:SetHeight(HT.HEADER_H)
    pane.columns = {}
    local texts, arrows = {}, {}
    for _, c in ipairs(HT.COLUMNS) do
        local b = CreateFrame("Button", nil, head)
        b:SetHeight(HT.HEADER_H)
        b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        b.label:SetPoint("LEFT", b, "LEFT", 0, 0)
        b.label:SetPoint("RIGHT", b, "RIGHT", -12, 0)
        b.label:SetJustifyH(c.num and "RIGHT" or "LEFT")
        b.label:SetWordWrap(false)
        b.label:SetText(c.label)
        NS.Skin.Font(b.label)
        b.arrow = b:CreateTexture(nil, "OVERLAY")
        b.arrow:SetSize(10, 10)
        b.arrow:SetPoint("RIGHT", b, "RIGHT", 0, 0)
        b.arrow:Hide()
        b:SetScript("OnClick", function() HT.Set("sort", c.key) end)
        NS.Tip.Attach(b, { c.tip, NS.Tip.Hint(L["Click to sort by it, and again to turn the order round."]) }, c.label)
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
        b:SetShown(at ~= nil)
        if at then
            b:ClearAllPoints()
            b:SetPoint("LEFT", pane.header, "LEFT", at.x, 0)
            b:SetWidth(at.w)
        end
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

-- A column's color in the tooltip, where it has one of its own.
local FACT_COLOR = {
    class  = function(r) return NS.Tip.Class(r.class) end,
    by     = function(r) return NS.Tip.Class(NS.Store.CharClass(r.by)) end,
    source = function() return "sem.info" end,
}

-- The fact for the column `c`: none for those the title and the first line say.
local function cellFact(c, r)
    if c.key == "player" or c.key == "when" then return nil end
    if c.key == "rating" then return NS.Stars.Line(r.rating) end
    local color = FACT_COLOR[c.key]
    return NS.Tip.Fact(c.key == "level" and L["Level"] or c.label, plainCell(c.key, r), color and color(r))
end

-- A sighting row's tooltip (see the header).
local function sightingTip(r)
    local Tip = NS.Tip
    local lines = { Tip.Fact(L["Last seen"], date("%d %b %Y, %H:%M", r.t)) }
    if r.up then lines[2] = Tip.Line(L["Leveled up since the last sighting"], "sem.good") end
    for _, c in ipairs(HT.COLUMNS) do
        if not c.icon then lines[#lines + 1] = cellFact(c, r) end
    end
    for _, line in ipairs(r.info and HV.InfoLines(NS.Store.Person(r.key)) or {}) do lines[#lines + 1] = line end
    lines[#lines + 1] = Tip.Hint(L["Click for their card, right-click for more."])
    return lines
end

local function rowTip(row)
    local it = row.item
    if not it then return nil end
    if it.kind == "row" then return sightingTip(it.row) end
    return it.collapsed and L["Click to unfold this group."] or L["Click to fold this group."]
end

local function rowTipTitle(row)
    local it = row.item
    if not it then return nil end
    if it.kind ~= "row" then return it.label end
    return NS.Tip.Person(HV.CELL.player(it.row), it.row.class)
end

-- The columns a bind colors by class, and the token each wears without one.
local CLASS_CELLS = { player = "text.heading", class = "text.body", by = "text.body" }

local function createRow(row)
    row.cells = {}
    for _, c in ipairs(HT.COLUMNS) do
        if not c.icon then
            local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetJustifyH(c.num and "RIGHT" or "LEFT")
            fs:SetWordWrap(false)
            NS.Skin.Font(fs)
            if not CLASS_CELLS[c.key] then NS.Skin.Text(fs, "text.body") end
            row.cells[c.key] = fs
        end
    end
    row.eye = row:CreateTexture(nil, "OVERLAY")
    row.eye:SetSize(14, 14)
    row.eye:SetTexture(NS.Icon("eye"))
    NS.SkinPaint(row.eye, function() row.eye:SetVertexColor(NS.SkinColor("text.accent")) end)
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
    row:SetScript("OnEnter", function(self) self.hot = true NS.UI.ListRow(self, rowState(self)) end)
    row:SetScript("OnLeave", function(self) self.hot = false NS.UI.ListRow(self, rowState(self)) end)
    NS.Tip.Attach(row, rowTip, rowTipTitle)
end

-- A number's cell and its header end this far short of the column's right edge: the sort arrow's room, and
-- the level-up mark's.
local NUM_PAD = 12
local PADDED = {}
for _, c in ipairs(HT.COLUMNS) do PADDED[c.key] = c.num and NUM_PAD or 0 end

local function layRow(row, layout)
    if row.layout == layout then return end
    row.layout = layout
    for key, fs in pairs(row.cells) do
        local at = layout[key]
        if at then
            fs:ClearAllPoints()
            fs:SetPoint("LEFT", row, "LEFT", at.x, 0)
            fs:SetWidth(math.max(1, at.w - PADDED[key]))
        end
    end
    row.eye:ClearAllPoints()
    row.eye:SetPoint("LEFT", row, "LEFT", layout.info.x + 4, 0)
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
    row.eye:SetShown(r.info ~= nil)
end

local function bindRow(pane)
    return function(row, index)
        local it = pane.items[index]
        row.item, row.stripe = it, index % 2 == 0
        layRow(row, pane.layout)
        local isRow = it ~= nil and it.kind == "row"
        for key, fs in pairs(row.cells) do fs:SetShown(isRow and pane.layout[key] ~= nil) end
        row.group:SetShown(not isRow)
        row.fold:SetShown(not isRow)
        if isRow then
            bindSighting(row, it.row)
        else
            row.up:Hide()
            row.eye:Hide()
            row.group:SetText(it and it.label or "")
            row.fold:SetTexture(NS.Icon(it and it.collapsed and "chevron-right" or "chevron-down"))
        end
        NS.UI.ListRow(row, rowState(row))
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
    NS.Reads.FollowPane(pane, halt, resume)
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

-- Whether the rows in hand must be read again: none yet, a filter changed since, or stale, the re-read
-- interval passed and no fight holding it. A re-order in flight gives way to a read.
local function due()
    if reading() then return state.gathered ~= HV.Version(TAB).filter end
    if not state.result or state.gathered ~= HV.Version(TAB).filter then return true end
    return state.stale and not held() and time() - state.lastLoad >= HT.Interval()
end

-- Rows of another world (test mode, a simulation) are not this one's: they go, and any read of them.
local function dropOtherWorld()
    if state.world == NS.Store.World() then return end
    HT.Cancel()
    state.result, state.items, state.itemsKey = nil, nil, nil
end

-- A read in flight that a fight holds. Rows that answer the filters on show stay, and the read is put off until after the
-- fight (it would stand in a sort's way); rows of another filter are taken down until it lands.
local function heedFight()
    if not (reading() and held()) then return end
    if state.result and state.result.filter == HV.Version(TAB).filter then
        halt()
        NS.Debug("Reads", "History: a read is put off until after the fight")
        state.job, state.gathered, state.stale, state.lastLoad = nil, state.result.filter, true, 0
    else
        if not state.blank then NS.Debug("Reads", "History: held by the fight, its rows are of other filters") end
        state.blank = true
    end
end

--- One paint of the tab (MainWindow's paint while History is the active tab).
--- @param pane table
function HT.Refresh(pane)
    dropOtherWorld()
    if due() then HT.Reload() end
    heedFight()
    resume()
    NS.FilterBar.Paint(pane, BAR)
    paintHeader(pane)
    local wait = waiting()
    pane.items = wait and {} or HT.Items()
    NS.SetLoading(pane.listHost, wait and NS.Reads.WaitText(PAUSED) or nil)
    local text = emptyText(state.result)
    pane.empty:SetText(text or "")
    pane.empty:SetShown(text ~= nil)
    if pane.list then pane.list:Refresh() end
end

NS.MainWindow.RegisterTab(TAB, {
    build = HT.Build,
    refresh = HT.Refresh,
    footer = function() return HT.FooterText() end,
    footerTip = HT.FooterTip,
})

-- The store's changes mark the rows stale; while the tab is on show, one re-read is timed HT.Interval()
-- seconds on. On this file's own bus target (architecture-§4), which the bus record takes down with
-- the addon and replays on the stand-up (core/Bus.lua).
local function onPersonUpdated(_, key)
    state.stale = true
    if key and held() and not NS.Store.Person(key) then   -- forgotten in a fight
        dropFromRows(key)
        if shownOnTab() then NS.Window.Render() end
    end
    if NS.IsStoodDown() or time() < state.pendingUntil or not shownOnTab() then return end
    local wait = HT.Interval()
    state.pendingUntil = time() + wait
    NS.addon:ScheduleTimer(function()
        if shownOnTab() then NS.Window.Render() end
    end, wait)
end
HT.__ev = NS.NewBusTarget()
if HT.__ev then HT.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, onPersonUpdated) end

-- The stand-down cancels every timer after its steps run (core/BetterWho.lua), so the timed re-read only
-- needs forgetting, or the next change would not be timed.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    HT.Cancel()
    state.pendingUntil = 0
    local win = NS.ExportWindow and NS.ExportWindow(true)
    if not win then return end
    win:Hide()
    local copied = win:GetCopyWindow()   -- its text stands in a window of its own
    if copied then copied:Hide() end
end
