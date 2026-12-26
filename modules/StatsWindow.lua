local _, NS = ...
-- modules/StatsWindow.lua — NS.StatsWindow, every statistic an inspect read of one player: the window behind
-- both cards' Statistics and PvE, See all (modules/Modal.lua). Character, Combat, PvP, and Dungeons and raids on the
-- left; on the right Professions, the primary ones and the secondary ones each under a line that says so, then the boss
-- kills (name, place, how many), a section for each kind of place (NS.Statistics' `bossSections`, in its order); one
-- column when a side has none. Only lines there are, from CardData.Statistics, but for a kind of place that is always
-- listed, which says it has none; the wheel scrolls a list taller than the window, and its foot says when they were read.
--
-- LOAD ORDER. After modules/Modal.lua, which it makes its window from, and modules/CardData.lua and
-- modules/CardView.lua, its upvalues, at FILE SCOPE; everything else is reached at CALL time.

NS.StatsWindow = NS.StatsWindow or {}
local SW = NS.StatsWindow
local CD, CV = NS.CardData, NS.CardView
local L = NS.L

local WIDTH, HEIGHT = 740, 480
local GAP, FOOT_H, SCROLL_W = 10, 22, 6

local LEFT = { { "character", L["Character"] }, { "combat", L["Combat"] }, { "pvp", L["PvP"] },
    { "instances", L["Dungeons and raids"] } }

local shownKey

local function build(f, body)
    local host = CreateFrame("Frame", nil, body)
    host:SetPoint("TOPLEFT", body, "TOPLEFT", 0, 0)
    host:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", 0, FOOT_H)
    f.scroller, f.sections = CV.Scroller(host), {}
    f.age = CV.Text(body, nil, "text.muted")
    f.age:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", 0, 0)
    f.age:SetJustifyH("RIGHT")
end

-- `words` in the skin's color `token`, as markup.
local function tinted(token, words)
    local r, g, b = NS.SkinColor(token)
    if not r then return words end
    return ("|cff%02x%02x%02x%s|r"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5, words)
end

local function bossRows(bosses)
    local out = {}
    for i, b in ipairs(bosses) do
        local place = b.place and b.place ~= "" and " · " .. b.place or ""
        out[i] = { label = tinted("text.body", b.name) .. place, text = NS.Statistics.Number(b.n), tip = b.name .. place }
    end
    return out
end

-- ── what stands in each column: { id, title, rows, aside? } ──────────────────────────────────

local function leftSections(data)
    local out = {}
    for _, sec in ipairs(LEFT) do
        local rows = data[sec[1]] or {}
        if #rows > 0 then out[#out + 1] = { id = sec[1], title = sec[2], rows = rows } end
    end
    return out
end

local function professionRows(data)
    local out = {}
    for _, kind in ipairs({ { data.primary, L["Primary"] }, { data.secondary, L["Secondary"] } }) do
        for i, r in ipairs(kind[1] or {}) do
            if i == 1 then out[#out + 1] = { label = tinted("text.body", kind[2]) } end
            out[#out + 1] = r
        end
    end
    return out
end

local function rightSections(data)
    local out, skills = {}, professionRows(data)
    if #skills > 0 then out[1] = { id = "professions", title = L["Professions"], rows = skills } end
    for _, sec in ipairs(data.bossSections or {}) do
        local n = #sec.bosses
        out[#out + 1] = { id = sec.kind, title = sec.label,
            rows = n > 0 and bossRows(sec.bosses) or { { label = L["No kills known"], tip = NS.Statistics.NONE_TIP } },
            aside = n > 0 and (n == 1 and L["1 boss"] or L["%d bosses"]:format(n)) or nil }
    end
    return out
end

-- ── the paint ───────────────────────────────────────────────────────────────────────────────

-- The sections of `list` one under the other at `x`; answers their height.
local function paintColumn(f, list, x, width)
    local y = 0
    for _, s in ipairs(list) do
        local sec = f.sections[s.id] or CV.BuildSection(f.scroller.content, s.title)
        f.sections[s.id] = sec
        sec.aside:SetText(s.aside or "")
        local h = CV.PaintPairs(sec, s.rows, width)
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
    local full = WIDTH - 2 * NS.Modal.PAD - SCROLL_W
    local left, right = leftSections(data), rightSections(data)
    local two = #left > 0 and #right > 0
    local width = two and math.floor((full - GAP) / 2) or full
    for _, sec in pairs(f.sections) do sec:Hide() end
    left = paintColumn(f, left, 0, width)
    right = paintColumn(f, right, two and width + GAP or 0, width)
    f.scroller:SetContentHeight(math.max(left, right))
    local age = CD.Age(data.t)
    f.age:SetText(age and L["inspected %s"]:format(age) or "")
end

local window = NS.Modal.New{
    name = "BetterWhoStatistics", width = WIDTH, height = HEIGHT, build = build, paint = paint,
    title = function(key)
        local p = NS.Store.Person(key)
        return L["Statistics of %s"]:format(p and p.name or key)
    end,
}

SW.Open, SW.Close, SW.IsShown, SW.Key, SW.Frame = window.Open, window.Close, window.IsShown, window.Key, window.Frame
