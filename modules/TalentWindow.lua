local _, NS = ...
-- modules/TalentWindow.lua — NS.TalentWindow, one player's talents as an inspect read them: the window behind
-- both cards' See talents (modules/Modal.lua). The trees side by side, each with its points and its talents
-- in their places, a talent wearing its rank out of its most: an accent edge when full, the good color's
-- when part taken, dimmed at none; the talent's own tooltip on hover. It draws NS.Talents.For's answer.
--
-- NO LAYOUT. Trees with no `nodes` (an inspect from before ranks were kept) show their points alone, and
-- a line saying that the next inspect reads the rest.
--
-- THE FIT. The trees share the width by the talents a row of theirs holds, and a talent's cell is as large as lets every tree's
-- rows and columns fit, up to CELL_MAX: nothing scrolls. Columns and rows are counted from the least one used.
-- Retail's columns are half ones, with no two talents of a row in neighboring ones (`apart`), so a cell there
-- may be wider than its column.
--
-- SHOW IN GAME WINDOW is there where NS.Talents.CanOpenInGame says so (a loadout string is known); in combat
-- it says why not instead, and so it does when the game does not open it.
--
-- LOAD ORDER. After modules/Modal.lua, which it makes its window from, and modules/CardData.lua and
-- modules/CardView.lua, its upvalues, at FILE SCOPE; everything else is reached at CALL time.

NS.TalentWindow = NS.TalentWindow or {}
local TW = NS.TalentWindow
local CD, CV = NS.CardData, NS.CardView
local L = NS.L

local WIDTH, HEIGHT = 760, 480
local GAP, INNER, HEAD_H, FOOT_H = 8, 8, 24, 30
local CELL_MAX, CELL_MIN, CELL_GAP, EDGE, COLS_MIN = 36, 12, 7, 2, 4

local function read(key) return NS.Talents.For(key) end

-- ── the cells ───────────────────────────────────────────────────────────────────────────────

local function newCell(f)
    local b = CreateFrame("Frame", nil, f.body)
    b.edge, b.icon = b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "ARTWORK")
    b.edge:SetAllPoints(b)
    b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", EDGE, -EDGE)
    b.icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -EDGE, EDGE)
    b.over = CreateFrame("Frame", nil, b)   -- over the icon, so the rank is
    b.over:SetAllPoints(b)
    b.over:EnableMouse(false)
    b.rank = CV.Text(b.over)
    b.rank:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -5)
    b.back = b.over:CreateTexture(nil, "BACKGROUND")
    b.back:SetPoint("TOPLEFT", b.rank, "TOPLEFT", -2, 1)
    b.back:SetPoint("BOTTOMRIGHT", b.rank, "BOTTOMRIGHT", 2, -1)
    CV.ItemTip(b, function(self) return self.rankLine end)
    return b
end

-- What a rank reads in: the edge's token, the words'.
local function tokens(rank, max)
    if rank <= 0 then return "panel.border", "text.muted" end
    if rank >= max then return "text.accent", "text.body" end
    return "sem.good", "text.body"
end

local function paintCell(b, node, size)
    local rank, max = node.rank or 0, node.max or 1
    b:SetSize(size, size)
    b.spell, b.rankLine = node.spell, L["Rank %d of %d"]:format(rank, max)
    NS.SetIcon(b.icon, node.icon or NS.Icon("info"))
    b.icon:SetDesaturated(rank <= 0)
    b.icon:SetAlpha(rank <= 0 and 0.45 or 1)
    local edge, words = tokens(rank, max)
    local r, g, bl, a = NS.SkinColor(edge)
    b.edge:SetShown(r ~= nil)
    if r then b.edge:SetColorTexture(r, g, bl, a or 1) end
    r, g, bl = NS.SkinColor("win.bg")
    if r then b.back:SetColorTexture(r, g, bl, 0.9) end
    b.rank:SetText(rank .. "/" .. max)
    NS.Skin.Text(b.rank, words)
    b:Show()
end

-- ── the trees ───────────────────────────────────────────────────────────────────────────────

local function newTree(f)
    local t = CreateFrame("Frame", nil, f.body, "BackdropTemplate")
    NS.Skin.Panel(t, { inset = true })
    t.icon = t:CreateTexture(nil, "ARTWORK")
    t.icon:SetSize(16, 16)
    t.icon:SetPoint("TOPLEFT", t, "TOPLEFT", INNER, -INNER)
    t.points = CV.Text(t, nil, "text.muted")
    t.points:SetPoint("TOPRIGHT", t, "TOPRIGHT", -INNER, -INNER - 2)
    t.name = CV.Text(t, "GameFontNormal", "text.heading")
    return t
end

-- The fewest columns between two talents of one row, or nil with no two in a row.
local function apartOf(nodes)
    local rows, least = {}, nil
    for _, n in ipairs(nodes) do
        rows[n.row] = rows[n.row] or {}
        table.insert(rows[n.row], n.col)
    end
    for _, cols in pairs(rows) do
        table.sort(cols)
        for i = 2, #cols do
            local gap = cols[i] - cols[i - 1]
            if gap > 0 and gap < (least or math.huge) then least = gap end
        end
    end
    return least
end

--- The grid a tree's nodes stand in, pure: { col, row (the least ones used), cols, rows, apart }.
--- @param nodes table[]
--- @return table
function TW.Grid(nodes)
    local g = { cols = COLS_MIN, rows = 1, apart = apartOf(nodes) or 1 }
    local c2, r2
    for _, n in ipairs(nodes) do
        g.col, g.row = math.min(g.col or n.col, n.col), math.min(g.row or n.row, n.row)
        c2, r2 = math.max(c2 or n.col, n.col), math.max(r2 or n.row, n.row)
    end
    if c2 then
        g.cols, g.rows = math.max(COLS_MIN, math.ceil(c2 - g.col) + 1), math.ceil(r2 - g.row) + 1
    end
    return g
end

--- The trees' widths in `width`, the one cell size that lets every grid fit `height`, and each tree's step
--- from a column to the next, pure.
--- @param grids table[] TW.Grid's
--- @param width number
--- @param height number under a tree's heading
--- @return number[] widths, number size, number[] steps
function TW.Fit(grids, width, height)
    local all, widths, steps, size = 0, {}, {}, CELL_MAX
    local function abreast(g) return (g.cols - 1) / g.apart + 1 end   -- the cells a full row holds
    for _, g in ipairs(grids) do all = all + abreast(g) end
    local room = width - (#grids - 1) * GAP
    for i, g in ipairs(grids) do
        widths[i] = math.floor(room * abreast(g) / all)
        local inner = widths[i] - 2 * INNER
        -- the step s holds a cell and its gap `apart` columns on, and cols - 1 steps and a cell fill `inner`
        local across = (inner * g.apart - (g.cols - 1) * CELL_GAP) / (g.cols - 1 + g.apart)
        size = math.min(size, math.floor(across), math.floor((height + CELL_GAP) / g.rows) - CELL_GAP)
    end
    size = math.max(CELL_MIN, size)
    for i, g in ipairs(grids) do
        steps[i] = math.min(size + CELL_GAP, (widths[i] - 2 * INNER - size) / (g.cols - 1))
    end
    return widths, size, steps
end

local function paintHead(t, tree)
    t.icon:SetShown(tree.icon ~= nil)
    if tree.icon then NS.SetIcon(t.icon, tree.icon) end
    t.points:SetText(tostring(tree.points or 0))
    t.name:ClearAllPoints()
    t.name:SetPoint("TOPLEFT", t, "TOPLEFT", INNER + (tree.icon and 22 or 0), -INNER - 1)
    t.name:SetPoint("RIGHT", t.points, "LEFT", -4, 0)
    t.name:SetText(tree.name or "")
end

local function hideFrom(list, n)
    for i = n, #list do list[i]:Hide() end
end

-- `nodes` in their places on the tree `t`, the grid centered in its width; `used` cells are taken already.
-- Answers how many are now.
local function paintNodes(f, t, nodes, g, size, used)
    local left = (t.width - (g.cols - 1) * t.step - size) / 2
    for _, node in ipairs(nodes) do
        used = used + 1
        local b = f.cells[used] or newCell(f)
        f.cells[used] = b
        b:SetFrameLevel(t:GetFrameLevel() + 2)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", t, "TOPLEFT", left + (node.col - g.col) * t.step,
            -(HEAD_H + INNER + (node.row - g.row) * (size + CELL_GAP)))
        paintCell(b, node, size)
    end
    return used
end

-- Every tree and its talents; answers whether any talent was drawn.
local function paintTrees(f, trees)
    local grids, used, x = {}, 0, 0
    for i, tree in ipairs(trees) do grids[i] = TW.Grid(tree.nodes or {}) end
    local widths, size, steps = TW.Fit(grids, WIDTH - 2 * NS.Modal.PAD, f.treesH - HEAD_H - 2 * INNER)
    for i, tree in ipairs(trees) do
        local t = f.trees[i] or newTree(f)
        f.trees[i], t.width, t.step = t, widths[i], steps[i]
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", f.body, "TOPLEFT", x, 0)
        t:SetSize(widths[i], f.treesH)
        t:Show()
        paintHead(t, tree)
        used = paintNodes(f, t, tree.nodes or {}, grids[i], size, used)
        x = x + widths[i] + GAP
    end
    hideFrom(f.trees, #trees + 1)
    hideFrom(f.cells, used + 1)
    return used > 0
end

-- ── the window ──────────────────────────────────────────────────────────────────────────────

local window

local function openInGame()
    if NS.Compat.InCombatLockdown() then
        NS.Print(L["The game's talent window cannot be opened in combat."])
        return
    end
    if not NS.Talents.OpenInGame(window.Key()) then
        NS.Print(L["The game did not open its talent window for this build."])
    end
end

local function build(f, body)
    f.trees, f.cells = {}, {}
    f.treesH = HEIGHT - (tonumber(NS.Skin.Token("title.height")) or 30) - 2 * NS.Modal.PAD - FOOT_H
    f.inGame = NS.UI.Button(body, 150, L["Show in game window"], openInGame,
        { tip = L["Opens the game's own talent window with this build"], tipPlace = "chrome" })
    f.inGame:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", 0, 0)
    f.age = CV.Text(body, nil, "text.muted")
    f.age:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", 0, 5)
    f.age:SetJustifyH("RIGHT")
    local over = CreateFrame("Frame", nil, body)   -- over the trees' panels, so the line is
    over:SetAllPoints(body)
    over:EnableMouse(false)
    over:SetFrameLevel(body:GetFrameLevel() + NS.Constants.LAYERS.LEVEL.CHROME)
    f.note = CV.Text(over, "GameFontHighlight", "text.muted")
    f.note:SetPoint("CENTER", body, "CENTER", 0, 0)
end

local function paint(f, _, key)
    local t = read(key)
    if not (t and t.trees and #t.trees > 0) then return false end
    local whole = paintTrees(f, t.trees)
    f.note:SetText(whole and "" or L["The individual talents are read at the next inspect."])
    f.inGame:SetShown(NS.Talents.CanOpenInGame(key) == true)
    local age = CD.Age(t.t)
    f.age:SetText(age and L["inspected %s"]:format(age) or "")
end

window = NS.Modal.New{
    name = "BetterWhoTalents", width = WIDTH, height = HEIGHT, build = build, paint = paint,
    title = function(key)
        local p, t = NS.Store.Person(key), read(key)
        local name = p and p.name or key
        return t and t.headline and name .. " · " .. t.headline or name
    end,
}

TW.Open, TW.Close, TW.IsShown, TW.Key, TW.Frame = window.Open, window.Close, window.IsShown, window.Key, window.Frame
