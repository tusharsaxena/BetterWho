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
-- THE SHADE. A cell's count over the grid's largest count, in STEPS steps: zero alone is step 0 (a
-- faint stub, so an empty hour still reads as a slot), any count above zero at least step 1, and the
-- largest the top step. The step sets the cell's alpha over the bar color (`chart.bar` through the
-- context), so the map follows the skin. The alpha goes through `ctx.barFill`'s own argument, on the
-- first paint and on every reskin (kept on the cell as `_alpha`), and never through SetAlpha: a texture
-- has ONE alpha in the client, shared by SetAlpha and SetVertexColor, and the fill's SetVertexColor
-- writes it last.
--
-- LOAD ORDER. Conventional: nothing at file scope beyond this table; modules/InsightsTab.lua calls it
-- at draw time.

NS.Heatmap = NS.Heatmap or {}
local HM = NS.Heatmap

HM.STEPS = 5
HM.CELL_H = 15
HM.CELL_GAP = 2
HM.LABEL_W = 34     -- the row labels' column
HM.AXIS_H = 14      -- the band under the grid that holds the column labels
HM.SECTION_GAP = 16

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

--- A step's alpha over the bar color: a faint stub for step 0, then climbing to full.
--- @param level number
--- @param steps number|nil
--- @return number
function HM.Alpha(level, steps)
    steps = steps or HM.STEPS
    if level <= 0 then return 0.08 end
    return 0.2 + 0.8 * level / steps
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

local function paintCell(ctx, f) ctx.barFill(f.fill, ctx.colors.bar, f._alpha) end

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

local function paintLabel(ctx, f) ctx.paint(f.text, ctx.colors.muted) end

local function makeLabel(ctx, parent)
    local f = CreateFrame("Frame", nil, parent)
    f.text = ctx.text(f, ctx.fonts.axis, "RIGHT")
    f.text:SetAllPoints(f)
    f.text:SetWordWrap(false)
    f._reskin = paintLabel
    paintLabel(ctx, f)
    return f
end

local function placeLabel(ctx, pool, parent, text, x, y, w, h, justify)
    local f = ctx:acquire(pool, makeLabel, parent)
    f:SetParent(parent)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    f:SetSize(w, h)
    f.text:SetJustifyH(justify)
    f.text:SetText(text)
    f:Show()
    return f
end

--- Draw `grid` at the cursor under `header` (a section heading the context made), across `w` with
--- `pad` margins. grid: { rows = { label... }, cols = n, colLabel = fn(c) -> string|nil (the axis
--- labels under the grid; nil leaves a column unlabeled), count = fn(r, c) -> number, max = number
--- (the largest count), info = fn(r, c, n) -> the hover (a string, or lines: a title then strings) }.
--- Columns are numbered from 1. `pool` names the cells' pool and `pool .. "Labels"` the labels'.
--- @return number cursor under the section, table cells (row-major, the first row first)
function HM.Render(ctx, pool, header, grid, y, w, pad)
    local nRows, nCols = #grid.rows, grid.cols
    if nRows == 0 or nCols == 0 then header:Hide(); return y, {} end
    y = ctx:placeHeader(header, y, pad)
    local content = ctx.content
    local cellW = HM.CellWidth(w - pad * 2, nCols)
    local pitchX, pitchY = cellW + HM.CELL_GAP, HM.CELL_H + HM.CELL_GAP
    local x0 = pad + HM.LABEL_W
    local cellPool, labelPool = ctx:Pool(pool), ctx:Pool(pool .. "Labels")
    local cells = {}
    for r = 1, nRows do
        local top = y - (r - 1) * pitchY
        placeLabel(ctx, labelPool, content, grid.rows[r], pad, top, HM.LABEL_W - 4, HM.CELL_H, "RIGHT")
        for c = 1, nCols do
            local n = grid.count(r, c) or 0
            local f = ctx:acquire(cellPool, makeCell, content)
            f:SetParent(content)
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", content, "TOPLEFT", x0 + (c - 1) * pitchX, top)
            f:SetSize(cellW, HM.CELL_H)
            f._alpha = HM.Alpha(HM.Shade(n, grid.max))
            paintCell(ctx, f)
            f._tip = grid.info and grid.info(r, c, n) or tostring(n)
            f:Show()
            cells[#cells + 1] = f
        end
    end
    local axisY = y - nRows * pitchY
    for c = 1, nCols do
        local text = grid.colLabel and grid.colLabel(c)
        if text then
            placeLabel(ctx, labelPool, content, text, x0 + (c - 1) * pitchX, axisY - 2, pitchX * 3, HM.AXIS_H - 2,
                "LEFT")
        end
    end
    return axisY - HM.AXIS_H - HM.SECTION_GAP, cells
end
