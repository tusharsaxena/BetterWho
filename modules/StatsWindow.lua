local _, NS = ...
-- modules/StatsWindow.lua — NS.StatsWindow, every statistic an inspect read of one player: the window behind
-- both cards' Statistics and PvE, See all (modules/Modal.lua). Character, Combat, and Dungeons and raids on the left;
-- on the right Skills, then the boss kills (name, place, how many) of dungeons, of raids, and of bosses in no list yet
-- (defaults/Statistics.lua), a place's bosses together; one column when a side has none. Only lines
-- there are, from CardData.Statistics; the wheel scrolls a list taller than the window, and its foot says when
-- they were read.
--
-- LOAD ORDER. After modules/Modal.lua, which it makes its window from, and modules/CardData.lua and
-- modules/CardView.lua, its upvalues, at FILE SCOPE; everything else is reached at CALL time.

NS.StatsWindow = NS.StatsWindow or {}
local SW = NS.StatsWindow
local CD, CV = NS.CardData, NS.CardView
local L = NS.L

local WIDTH, HEIGHT = 740, 480
local GAP, FOOT_H, SCROLL_W = 10, 22, 6

local COLUMNS = { { "character", "combat", "instances" }, { "skills", "dungeonBosses", "raidBosses", "otherBosses" } }
local TITLE = { character = L["Character"], combat = L["Combat"], instances = L["Dungeons and raids"],
    skills = L["Skills"], dungeonBosses = L["Dungeon bosses"], raidBosses = L["Raid bosses"],
    otherBosses = L["Other bosses"] }
local BOSSES = { dungeonBosses = true, raidBosses = true, otherBosses = true }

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

-- The section `id` with its `rows` at `x`, `y`; answers its height, 0 with none.
local function paintSection(f, id, rows, x, y, width)
    local sec = f.sections[id] or CV.BuildSection(f.scroller.content, TITLE[id])
    f.sections[id] = sec
    sec:SetShown(#rows > 0)
    if #rows == 0 then return 0 end
    if BOSSES[id] then
        sec.aside:SetText(#rows == 1 and L["1 boss"] or L["%d bosses"]:format(#rows))
        rows = bossRows(rows)
    end
    local h = CV.PaintPairs(sec, rows, width)
    sec:ClearAllPoints()
    sec:SetPoint("TOPLEFT", f.scroller.content, "TOPLEFT", x, -y)
    sec:SetSize(width, h)
    return h + GAP
end

local function paintColumn(f, ids, data, x, width)
    local y = 0
    for _, id in ipairs(ids) do y = y + paintSection(f, id, data[id] or {}, x, y, width) end
    return y
end

local function anyIn(ids, data)
    for _, id in ipairs(ids) do if data[id] and #data[id] > 0 then return true end end
    return false
end

local function paint(f, _, key)
    local data = CD.Statistics(key)
    if not data then return false end
    if shownKey ~= key then
        shownKey = key
        f.scroller:ScrollTo(0)
    end
    local full = WIDTH - 2 * NS.Modal.PAD - SCROLL_W
    local two = anyIn(COLUMNS[1], data) and anyIn(COLUMNS[2], data)
    local width = two and math.floor((full - GAP) / 2) or full
    local left = paintColumn(f, COLUMNS[1], data, 0, width)
    local right = paintColumn(f, COLUMNS[2], data, two and width + GAP or 0, width)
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
