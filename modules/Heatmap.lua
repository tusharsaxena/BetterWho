local _, NS = ...
-- modules/Heatmap.lua — NS.Heatmap, a grid of shaded cells drawn through a LibKa0s-Charts-1.0 context
-- (BW-INS: the Insights tab's "When people are online", sightings by weekday and hour; spec §7).
--
-- WHY HERE. LibKa0s-Charts-1.0 has bars, stacked bars, range bars, strips and list panels, but no
-- heatmap (spec §13, question 3: built inside Better Who, and a LibKa0s issue proposes promoting it).
-- So this file is written the library's way, to move across with its names kept: it reads nothing of
-- Better Who's, only the chart context it is handed (`ctx.text`, `ctx.paint`, `ctx.barFill`,
-- `ctx.colors`, `ctx.fonts`, `ctx:acquire`, `ctx:showTip`, `ctx.hideTip`, `ctx:placeHeader`), and its
-- widgets come from the context's pools and repaint through their `_reskin`, as every Charts widget
-- does. Promoted, HM.Render becomes `Ctx:renderHeatmap` and HM.Shade a pure helper on the major.
--
-- THE SHADE. A cell's count over the grid's largest count, in STEPS steps: zero alone is step 0 (the
-- chart's own faint track, so an empty hour still reads as a slot), any count above zero at least step 1,
-- and the largest the top step. The step sets the color: the grid's ramp (its low, middle and high colors:
-- green, yellow and red on the Insights tab), mixed between them. Every step but 0 is drawn at one strength,
-- so a quiet hour is as clear as a busy one. The ramp is a function the cell keeps, read on the first paint
-- and on every reskin, so the map follows the skin.
--
-- THE LEGEND. With `grid.legend`, the steps' colors in a row at the right end of the heading's line,
-- between the words for few and many.
--
-- LOAD ORDER. Conventional: nothing at file scope beyond this table; modules/InsightsTab.lua calls it
-- at draw time.

NS.Heatmap = NS.Heatmap or {}
local HM = NS.Heatmap

HM.STEPS = 9        -- odd, so the middle color has a step of its own
HM.CELL_H = 15
HM.CELL_GAP = 2
HM.LABEL_W = 34     -- the row labels' column
HM.AXIS_H = 14      -- the band under the grid that holds the column labels
HM.SECTION_GAP = 16
HM.ALPHA = 0.95
HM.LEGEND_CELL, HM.LEGEND_H, HM.LEGEND_LABEL = 14, 10, 60

--- The step (0 to `steps`) a cell of `count` takes in a grid whose largest count is `max`.
--- @param count number
--- @param max number
--- @param steps number|nil HM.STEPS when nil
--- @return number
function HM.Shade(count, max, steps)
    steps = steps or HM.STEPS
    if type(count) ~= "number" or count <= 0 or type(max) ~= "number" or max <= 0 then return 0 end
    return math.max(1, math.min(steps, math.ceil(count / max * steps)))
end

--- A step's color on `ramp` = { low, middle, high }, each { r, g, b }: the low one at step 1, the high
--- one at the top. Nil for step 0, an empty cell.
--- @param level number
--- @param ramp table
--- @param steps number|nil
--- @return table|nil
function HM.Color(level, ramp, steps)
    steps = steps or HM.STEPS
    if level <= 0 then return nil end
    local at = steps > 1 and (level - 1) / (steps - 1) * 2 or 2
    local from = at < 1 and 1 or 2
    local a, b, f = ramp[from], ramp[from + 1], at - (from - 1)
    return { a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f }
end

--- A cell's width for `cols` columns across `innerW` (the row labels' column taken off first), at
--- least 3.
--- @param innerW number
--- @param cols number
--- @return number
function HM.CellWidth(innerW, cols)
    return math.max(3, math.floor((innerW - HM.LABEL_W) / math.max(1, cols)) - HM.CELL_GAP)
end

-- ── the widgets ─────────────────────────────────────────────────────────────────────────────

-- `shades` are a render's step colors, worked out once for all its cells; a reskin reads the ramp again.
local function paintCell(ctx, f, shades)
    local color
    if shades then color = shades[f._level] elseif f._ramp then color = HM.Color(f._level, f._ramp()) end
    if color then ctx.barFill(f.fill, color, HM.ALPHA) else ctx.barFill(f.fill, ctx.colors.track) end
end

local function makeCell(ctx, parent)
    local f = CreateFrame("Frame", nil, parent)
    f.fill = f:CreateTexture(nil, "ARTWORK")
    f.fill:SetAllPoints(f)
    f:EnableMouse(true)
    f:SetScript("OnEnter", function(self) ctx:showTip(self, self._tip) end)
    f:SetScript("OnLeave", function() ctx.hideTip() end)
    f._reskin = paintCell
    return f
end

-- A label wears the color its `_color` function answers, or the muted one.
local function paintLabel(ctx, f) ctx.paint(f.text, f._color and f._color() or ctx.colors.muted) end

local function makeLabel(ctx, parent)
    local f = CreateFrame("Frame", nil, parent)
    f.text = ctx.text(f, ctx.fonts.axis, "RIGHT")
    f.text:SetAllPoints(f)
    f.text:SetWordWrap(false)
    f:EnableMouse(true)
    f:SetScript("OnEnter", function(self)
        local tip = self._tip
        if type(tip) == "function" then tip = tip(self._at) end
        ctx:showTip(self, tip)
    end)
    f:SetScript("OnLeave", function() ctx.hideTip() end)
    f._reskin = paintLabel
    paintLabel(ctx, f)
    return f
end

local function placeAt(f, parent, x, y, w, h)
    f:SetParent(parent)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    f:SetSize(w, h)
    f:Show()
    return f
end

-- One label: `at` = { x, y, w, h }; `tip` its hover, or a function of its number `n` that answers it.
local function placeLabel(ctx, pool, words, at, justify, tip, n, color)
    local f = placeAt(ctx:acquire(pool, makeLabel), ctx.content, at[1], at[2], at[3], at[4])
    f._color, f._tip, f._at = color, tip, n
    paintLabel(ctx, f)
    f.text:SetJustifyH(justify)
    f.text:SetText(words)
    return f
end

local function placeCell(ctx, pool, level, grid, tip, at)
    local f = placeAt(ctx:acquire(pool, makeCell), ctx.content, at[1], at[2], at[3], at[4])
    f._level, f._ramp, f._tip = level, grid.ramp, tip
    paintCell(ctx, f, grid.shades)
    return f
end

-- The legend on the heading's line, ending at `right`: the word for few, the steps, the word for many.
local function placeLegend(ctx, pools, grid, right, y)
    local legend, strip = grid.legend, HM.STEPS * HM.LEGEND_CELL
    local x = right - HM.LEGEND_LABEL - strip
    placeLabel(ctx, pools.labels, legend.few, { x - HM.LEGEND_LABEL - 6, y, HM.LEGEND_LABEL, HM.AXIS_H }, "RIGHT", legend.tip)
    placeLabel(ctx, pools.labels, legend.many, { x + strip + 6, y, HM.LEGEND_LABEL - 6, HM.AXIS_H }, "LEFT", legend.tip)
    for i = 1, HM.STEPS do
        placeCell(ctx, pools.legend, i, grid, legend.tip,
            { x + (i - 1) * HM.LEGEND_CELL, y - 2, HM.LEGEND_CELL, HM.LEGEND_H })
    end
end

--- Draw `grid` at the cursor under `header` (a section heading the context made), across `w` with
--- `pad` margins. grid: { rows = { label... }, cols = n, colLabel = fn(c) -> string|nil (the axis
--- labels under the grid; nil leaves a column unlabeled), count = fn(r, c) -> number, max = number
--- (the largest count), info = fn(r, c, n) -> the hover (a string, or lines: a title then strings),
--- rowTip, colTip = fn(r), fn(c) -> a label's hover|nil, read when it is pointed at,
--- ramp = fn() -> { low, middle, high } (HM.Color), rowColor = fn() -> the row labels' color|nil,
--- legend = { few, many, tip }|nil }.
--- Columns are numbered from 1. `pool` names the cells' pool `pool .. "Labels"` the labels' and
--- `pool .. "Legend"` the legend's.
--- @return number cursor under the section, table cells (row-major, the first row first)
function HM.Render(ctx, pool, header, grid, y, w, pad)
    local nRows, nCols = #grid.rows, grid.cols
    if nRows == 0 or nCols == 0 then header:Hide(); return y, {} end
    local pools = { cells = ctx:Pool(pool), labels = ctx:Pool(pool .. "Labels"), legend = ctx:Pool(pool .. "Legend") }
    local ramp = grid.ramp()
    grid.shades = {}
    for i = 1, HM.STEPS do grid.shades[i] = HM.Color(i, ramp) end
    if grid.legend then placeLegend(ctx, pools, grid, w - pad, y) end
    y = ctx:placeHeader(header, y, pad)
    local cellW = HM.CellWidth(w - pad * 2, nCols)
    local pitchX, pitchY = cellW + HM.CELL_GAP, HM.CELL_H + HM.CELL_GAP
    local x0 = pad + HM.LABEL_W
    local cells = {}
    for r = 1, nRows do
        local top = y - (r - 1) * pitchY
        placeLabel(ctx, pools.labels, grid.rows[r], { pad, top, HM.LABEL_W - 4, HM.CELL_H }, "RIGHT", grid.rowTip, r, grid.rowColor)
        for c = 1, nCols do
            local n = grid.count(r, c) or 0
            cells[#cells + 1] = placeCell(ctx, pools.cells, HM.Shade(n, grid.max), grid,
                grid.info and grid.info(r, c, n) or tostring(n), { x0 + (c - 1) * pitchX, top, cellW, HM.CELL_H })
        end
    end
    local axisY = y - nRows * pitchY
    for c = 1, nCols do
        local words = grid.colLabel and grid.colLabel(c)
        if words then
            placeLabel(ctx, pools.labels, words, { x0 + (c - 1) * pitchX, axisY - 2, pitchX * 3, HM.AXIS_H - 2 }, "LEFT", grid.colTip, c)
        end
    end
    return axisY - HM.AXIS_H - HM.SECTION_GAP, cells
end
