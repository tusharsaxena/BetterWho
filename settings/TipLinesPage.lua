local _, NS = ...
-- settings/TipLinesPage.lua: the list on the Tooltip page (settings/Pages.lua) of the lines the unit tooltip can show: a
-- handle to drag a line to another place, its name, and *Always*, *With Shift* or *Never*. What is stored and how is
-- modules/TipLines.lua's.
--
-- THE SECTIONS are headings between the rows, fixed: a line is dragged inside its own.
--
-- THE ROWS are real frames of LibKa0s-Widgets-1.0's drag list (NS.MakeReorderPool), made once a session on a host this
-- file owns. Each render of the page puts the host on a fresh placeholder, and the placeholder's release takes it off
-- again (options-ui-§19). A drag in flight ends as a render begins. The two stored tables are schema rows with no
-- control of their own (`skipRender`); a write to either from anywhere repaints the list through the page's refreshers.
--
-- WoW Forever lists no Raider.IO score, which it has none of; the line keeps its place for Retail.

local H  = NS.Helpers
local L  = NS.L
local PR = NS.PageRows

local ROW_H, GAP, HEAD_H, NAME_X, MENU_W, MENU_X = 40, 4, 28, 8, 150, 10
local PANEL = { panel = true }
local MODE_TEXT = { always = L["Always"], shift = L["With Shift"], never = L["Never"] }

local page   -- { ctx, host, list, rows, heads }: the session's one list
local shown  -- what stands on the list from the top, a section or a line's id each, read again before each paint

-- The lines in their order, each section's name before the first of them.
local function listed()
    local out, last = {}, nil
    for _, id in ipairs(NS.TipLines.Shown()) do
        local section = NS.TipLines.Line(id).section
        if section ~= last then out[#out + 1] = { section = section } end
        out[#out + 1], last = { id = id }, section
    end
    return out
end

local function heightOf(list)
    local h = 0
    for _, e in ipairs(list) do h = h + (e.section and HEAD_H or ROW_H) + GAP end
    return h
end

local function makeHead(row)
    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.name:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 2, 3)
    page.heads[#page.heads + 1] = row
end

local function bindHead(row, i)
    row.name:SetText(NS.TipLines.SECTION[shown[i].section])
    NS.Skin.Text(row.name, "text.heading", PANEL)
end

local function off() return NS.GetSetting("tooltip.enabled") == false end

local function makeMenu(row)
    local menu = H.AceGUI:Create("Dropdown")
    if NS.SkinPaintAce then NS.SkinPaintAce(menu) end
    menu:SetLabel("")
    menu:SetList(MODE_TEXT, NS.TipLines.MODES)
    menu.frame:SetParent(row)
    menu.frame:ClearAllPoints()
    menu.frame:SetPoint("RIGHT", row, "RIGHT", -MENU_X, 0)
    menu:SetWidth(MENU_W)
    menu.frame:Show()
    menu:SetCallback("OnValueChanged", function(_, _, mode)
        if row.id then NS.TipLines.SetWhen(row.id, mode) end
        PR.PaintLines()
    end)
    return menu
end

local function makeRow(row)
    local gutter = NS.ReorderGutter() + NAME_X
    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    row.sub = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    for _, fs in ipairs({ row.name, row.sub }) do
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(false)
    end
    row.gutter, row.menu = gutter, makeMenu(row)
    page.rows[#page.rows + 1] = row
end

-- The name alone in the middle, or over what it means.
local function place(row, both)
    local right = -(MENU_W + 2 * MENU_X)
    row.name:ClearAllPoints()
    row.name:SetPoint("LEFT", row, "LEFT", row.gutter, both and 7 or 0)
    row.name:SetPoint("RIGHT", row, "RIGHT", right, both and 7 or 0)
    row.sub:ClearAllPoints()
    row.sub:SetPoint("LEFT", row, "LEFT", row.gutter, -8)
    row.sub:SetPoint("RIGHT", row, "RIGHT", right, -8)
    row.sub:SetShown(both)
end

local function bindRow(row, i)
    local id, idle = shown[i].id, off()
    local line, mode = NS.TipLines.Line(id), NS.TipLines.When(id)
    local dim = idle or mode == "never"
    row.id = id
    row.name:SetText(line.label)
    row.sub:SetText(line.sub or "")
    place(row, line.sub ~= nil)
    NS.Skin.Text(row.name, dim and "text.disabled" or "text.body", PANEL)
    NS.Skin.Text(row.sub, dim and "text.disabled" or "text.muted", PANEL)
    row.menu:SetValue(mode)
    row.menu:SetDisabled(idle)
    return { draggable = not idle, dimmed = dim, ghostText = line.label }
end

--- Paint the list again from what is stored, while it is on the page.
function PR.PaintLines()
    if not (page and page.list and page.host:IsShown()) then return end
    shown = listed()
    page.list:Refresh()
end

-- The session's list on its host, made the first time the page is drawn.
local function listOf(ctx)
    if page then return page end
    page = { ctx = ctx, host = CreateFrame("Frame", nil, ctx.panel), rows = {}, heads = {} }
    page.list = NS.MakeReorderPool(page.host, {
        stride = ROW_H,
        gap = GAP,
        handleIcon = NS.Icon("segment"),   -- the panel wears no skin, and without one the list has the client's arrow
        handleTooltip = L["Drag to change the order"],
        count = function() return #shown end,
        kindOf = function(i) return shown[i].section and "head" or "line" end,
        kinds = {
            head = { fixed = true, height = HEAD_H, create = makeHead, bind = bindHead },
            line = { create = makeRow, bind = bindRow },
        },
        onMove = function(from, to)
            NS.TipLines.Move(from, to)
            PR.PaintLines()
        end,
    })
    return page
end

--- End a drag in flight: before the page is drawn again, or left.
function PR.CancelLines()
    if page and page.list then page.list:Cancel() end
end

--- The lines' list, after the Tooltip page's rows.
--- @param ctx table
function PR.LinesList(ctx)
    local scroll = H.EnsureScroll(ctx)
    if not scroll then return end
    shown = listed()
    H.TextRow(ctx, L["Drag a line by its handle to move it within its section, and choose when it shows. A line with nothing to show is left out. With Shift: only while you hold Shift."],
        { gapBelow = true })
    local box = H.AceGUI:Create("SimpleGroup")
    box:SetLayout(nil)
    box:SetFullWidth(true)
    box:SetHeight(heightOf(shown) + 8)
    scroll:AddChild(box)
    local host = listOf(ctx).host
    host:SetParent(box.frame)
    host:ClearAllPoints()
    host:SetAllPoints(box.frame)
    host:Show()
    NS.SkinOnRelease(box, function(w)
        if host:GetParent() ~= w.frame then return end   -- a later render has it
        host:Hide()
        host:SetParent(ctx.panel)
        host:ClearAllPoints()
    end)
    ctx.refreshers[#ctx.refreshers + 1] = PR.PaintLines
    PR.PaintLines()
end

--- The list's rows, for the suites.
--- @return table[]
function PR.LineRows() return page and page.rows or {} end

--- The list's headings, for the suites.
--- @return table[]
function PR.LineHeads() return page and page.heads or {} end

-- A skin switch: the menus are held for the session, so no render paints them.
NS.SkinPaint(PR, function()
    for _, row in ipairs(page and page.rows or {}) do
        if NS.SkinPaintAce then NS.SkinPaintAce(row.menu) end
    end
    PR.PaintLines()
end)
