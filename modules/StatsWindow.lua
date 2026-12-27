local _, NS = ...
-- modules/StatsWindow.lua — NS.StatsWindow, every statistic an inspect read of one player: the window behind
-- both cards' Statistics, See all (modules/Modal.lua). Three columns: Character, the professions drawn as on the cards,
-- Reputation, Gear and Collection; Combat, PvP, Duels and Battlegrounds; Dungeons and raids, then the boss
-- kills (name, place, how many), a section for each kind of place (NS.Statistics' `bossSections`, in its order). A
-- column with nothing is left out and the others share its width. Reputation, Gear, Collection, Duels and Battlegrounds are
-- NS.Statistics.Sheet's, WoW Forever's alone; on Retail the battlegrounds and the duels are two lines of PvP. A kind of
-- place that is always listed says it has no kills; the wheel scrolls a list taller than the window, and its foot says
-- when they were read.
--
-- A FIGURE'S ROW (paintFigures) is a label and its value, under them a bar where it has a share: of the fights won, or of
-- the factions met; and under that a smaller line for what else a battleground counted. None fought is an empty
-- bar, a figure nobody read yet has none and is muted.
--
-- LOAD ORDER. After modules/Modal.lua, which it makes its window from, and modules/CardData.lua and
-- modules/CardView.lua, its upvalues, at FILE SCOPE; everything else is reached at CALL time.

NS.StatsWindow = NS.StatsWindow or {}
local SW = NS.StatsWindow
local CD, CV = NS.CardData, NS.CardView
local L = NS.L

local WIDTH, HEIGHT = 1060, 640
local GAP, FOOT_H, SCROLL_W = 10, 22, 6
local BAR_H, ROW_GAP = 2, 4   -- a figure's bar, and what is kept free under it

local shownKey

local function build(f, body)
    local host = CreateFrame("Frame", nil, body)
    host:SetPoint("TOPLEFT", body, "TOPLEFT", 0, 0)
    host:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", 0, FOOT_H)
    f.scroller, f.sections = CV.Scroller(host), {}
    f.age = CV.Text(body, nil, "text.muted")
    f.age:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", 0, 0)
    f.age:SetJustifyH("RIGHT")
    CV.Hover(body, f.age)
end

-- `words` in the skin's color `token`, as markup.
local function tinted(token, words) return CV.Tinted(token, words) end

local function bossRows(bosses)
    local out = {}
    for i, b in ipairs(bosses) do
        local place = b.place and b.place ~= "" and tinted("sem.info", " · " .. b.place) or ""
        out[i] = { label = tinted("text.body", b.name) .. place, text = NS.Statistics.Number(b.n),
            tip = NS.Tip.List(NS.Tip.Fact(L["Place"], b.place), NS.Tip.Fact(L["Kills"], NS.Statistics.Number(b.n))) }
        out[i].tip.title = b.name
    end
    return out
end

-- ── what stands in each column: { id, title, rows, aside?, asideTip?, paint? } ─────────────────────────

local function professions(data)
    local s = CD.Professions(data)
    if not s then return nil end
    return { id = "professions", title = L["Professions"], paint = function(sec, width) return CV.PaintProfessions(sec, s, width) end }
end

-- The section `id` of `from` (NS.Statistics.For's answer, or .Sheet's with `paint`), nil with no row.
local function listed(from, id, title, paint, aside)
    local rows = from[id] or {}
    if #rows == 0 then return nil end
    return { id = id, title = title, rows = rows, aside = aside, asideTip = aside and { aside }, paint = paint and function(sec, width) return paint(sec, rows, width) end }
end

-- "21 bosses · 57 kills" over a list of them, the numbers in the body's color, and its tooltip; nil for none.
local function bossAside(bosses)
    local kills = 0
    for _, b in ipairs(bosses) do kills = kills + b.n end
    if kills == 0 then return nil end
    local words = NS.Statistics.BossCount(#bosses) .. " · " .. (kills == 1 and L["1 kill"] or L["%s kills"]:format(NS.Statistics.Number(kills)))
    words = words:gsub("%d[%d,]*", function(n) return tinted("text.body", n) end)
    return words, { NS.Tip.Fact(L["Different bosses"], tostring(#bosses)), NS.Tip.Fact(L["Kills in all"], NS.Statistics.Number(kills)) }
end

local function bossSections(out, data)
    for _, sec in ipairs(data.bossSections or {}) do
        local n = #sec.bosses
        local aside, asideTip = bossAside(sec.bosses)
        out[#out + 1] = { id = sec.kind, title = sec.label,
            rows = n > 0 and bossRows(sec.bosses) or { { label = L["No kills known"], tip = NS.Statistics.NONE_TIP } },
            aside = aside, asideTip = asideTip }
    end
    return out
end

-- What there is of `n` sections, in order.
local function there(n, ...)
    local out = {}
    for i = 1, n do out[#out + 1] = (select(i, ...)) end
    return out
end

-- ── a figure's row: words, a bar under them, a smaller line under that ───────────────────────

local function fill(tex, token)
    local r, g, b, a = NS.SkinColor(token)
    tex:SetShown(r ~= nil)
    if r then tex:SetColorTexture(r, g, b, a) end
end

-- A row's words on hover: its own `tip`, else its name, its value and the smaller line under them.
local function rowTip(r)
    if r.tip then return r.tip end
    local tip = CV.FactTip(r.label, r.v:GetText())
    tip[#tip + 1] = r.words
    return tip
end

local function newFigure(sec)
    local r = CreateFrame("Frame", nil, sec)
    r.k, r.v, r.note = CV.Text(r), CV.Text(r), CV.Text(r, nil, "text.muted")
    r.v:SetJustifyH("RIGHT")
    r.v:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, -1)
    r.k:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -1)
    r.k:SetPoint("TOPRIGHT", r.v, "TOPLEFT", -8, 0)
    r.track, r.fill = r:CreateTexture(nil, "BACKGROUND"), r:CreateTexture(nil, "ARTWORK")
    r.track:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -CV.LINE)
    r.fill:SetPoint("TOPLEFT", r.track, "TOPLEFT", 0, 0)
    NS.UI.KeepPixels(r, r.track, BAR_H)   -- whole screen pixels, as the professions' bars above them
    NS.UI.KeepPixels(r, r.fill, BAR_H)
    r.note:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -(CV.LINE + BAR_H + 1))
    r.note:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, -(CV.LINE + BAR_H + 1))
    NS.Tip.Attach(r, rowTip)
    return r
end

-- "17 won · 9 lost · 65%", the lost ones muted; any other figure as it is.
local function valueWords(e)
    if e.muted then return tinted("text.muted", e.text) end
    if not e.lost then return e.text end
    local lost = tinted("text.muted", "· " .. e.lost .. (e.percent and " ·" or ""))
    return e.won .. " " .. lost .. (e.percent and " " .. e.percent or "")
end

-- `e.share` of the row's width, in the color of the professions' bars.
local function paintShare(r, e, width)
    r.track:SetShown(e.share ~= nil)
    r.fill:SetShown(e.share ~= nil and e.share > 0)
    if not e.share then return end
    r.track:SetWidth(width)
    fill(r.track, "divider")
    if e.share > 0 then
        r.fill:SetWidth(math.max(1, width * e.share))
        fill(r.fill, "text.accent")
    end
end

-- Answers the row's height, the gap under it included.
local function paintFigure(r, e, y, width)
    r.tip, r.label, r.words = e.tip, e.label, e.note
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", r:GetParent(), "TOPLEFT", CV.PAD, -y)
    r.k:SetText(tinted(e.lost and "text.body" or "text.muted", e.label))
    r.v:SetText(valueWords(e))
    r.note:SetShown(e.note ~= nil)
    r.note:SetText(e.note or "")
    paintShare(r, e, width)
    -- the smaller line keeps its place under the bar's where a row has none
    local h = CV.LINE + ((e.share or e.note) and BAR_H + 1 or 0) + (e.note and CV.LINE or 0)
    r:SetSize(width, h)
    r:Show()
    return h + (e.share and ROW_GAP or 0)
end

-- Fill `sec` with a row for each of `list` (NS.Statistics.Sheet's rows). Answers the section's height.
local function paintFigures(sec, list, width)
    local y = CV.TITLE
    sec.figures = sec.figures or {}
    for i, e in ipairs(list) do
        sec.figures[i] = sec.figures[i] or newFigure(sec)
        y = y + paintFigure(sec.figures[i], e, y, width - 2 * CV.PAD)
    end
    for i = #list + 1, #sec.figures do sec.figures[i]:Hide() end
    return y + 6
end

-- ── the paint ───────────────────────────────────────────────────────────────────────────────

-- The columns with something in them, left to right.
local function columnsOf(data, sheet)
    local out = {}
    for _, list in ipairs({
        there(5, listed(data, "character", L["Character"]), professions(data),
            listed(sheet, "reputation", L["Reputation"], paintFigures, sheet.met), listed(sheet, "gear", L["Gear"], paintFigures),
            listed(sheet, "collection", L["Collection"], paintFigures)),
        there(4, listed(data, "combat", L["Combat"]), listed(data, "pvp", L["PvP"]),
            listed(sheet, "duels", L["Duels"], paintFigures), listed(sheet, "battlegrounds", L["Battlegrounds"], paintFigures)),
        bossSections(there(1, listed(data, "instances", L["Dungeons and raids"])), data),
    }) do
        if #list > 0 then out[#out + 1] = list end
    end
    return out
end

-- The sections of `list` one under the other at `x`; answers their height.
local function paintColumn(f, list, x, width)
    local y = 0
    for _, s in ipairs(list) do
        local sec = f.sections[s.id] or CV.BuildSection(f.scroller.content, s.title)
        f.sections[s.id] = sec
        CV.PaintAside(sec, s.aside, s.asideTip)
        local h = s.paint and s.paint(sec, width) or CV.PaintPairs(sec, s.rows, width)
        sec:ClearAllPoints()
        sec:SetPoint("TOPLEFT", f.scroller.content, "TOPLEFT", x, -y)
        sec:SetSize(width, h)
        sec:Show()
        y = y + h + GAP
    end
    return y
end

local function paint(f, _, key)
    local data = CD.Statistics(key)
    if not data then return false end
    if shownKey ~= key then
        shownKey = key
        f.scroller:ScrollTo(0)
    end
    local columns = columnsOf(data, NS.Statistics.Sheet(key) or {})
    local full = WIDTH - 2 * NS.Modal.PAD - SCROLL_W
    local width, tallest = math.floor((full - GAP * (#columns - 1)) / math.max(1, #columns)), 0
    for _, sec in pairs(f.sections) do sec:Hide() end
    for i, list in ipairs(columns) do
        tallest = math.max(tallest, paintColumn(f, list, (i - 1) * (width + GAP), width))
    end
    f.scroller:SetContentHeight(tallest)
    CV.PaintFoot(f.age, CD.Age(data.t))
end

local window = NS.Modal.New{
    name = "BetterWhoStatistics", width = WIDTH, height = HEIGHT, build = build, paint = paint,
    title = function(key)
        local p = NS.Store.Person(key)
        return L["Statistics of %s"]:format(p and p.name or key)
    end,
}

SW.Open, SW.Close, SW.IsShown, SW.Key, SW.Frame = window.Open, window.Close, window.IsShown, window.Key, window.Frame
