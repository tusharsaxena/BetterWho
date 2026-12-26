local _, NS = ...
-- modules/Statistics.lua: NS.Statistics, what the cards and the statistics window draw of someone's stored
-- statistics (NS.Store.Statistics). Pure but for the client's own statistic names; it writes nothing.
--
-- The rows and their order are defaults/Statistics.lua's. A figure the read did not have is no row, and nor is
-- a zero. A won count goes with its played one on one row, "41 / 77 · 53%". Every stored id that is no row's
-- is a boss's kills: its name is the client's ("Onyxia kills (Onyxia's Lair)"), cut into the boss and the place.

NS.Statistics = NS.Statistics or {}
local Statistics = NS.Statistics

local L = NS.L

-- The card's lines, the best first: gold, kills, battlegrounds, then whatever else is known.
local SUMMARY = { 328, 588, 840, 932, 1197, 98, 319, 107 }
Statistics.SUMMARY_ROWS = 3

--- This client's statistics (defaults/Statistics.lua), Retail's for a client that is neither.
--- @return table
function Statistics.Config()
    return NS.STATISTICS[NS.Compat.ClientKey()] or NS.STATISTICS.retail
end

local function thousands(n)
    local out = ("%d"):format(n):reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""))
end

local COIN = { { 10000, L["%sg"] }, { 100, L["%ss"] }, { 1, L["%sc"] } }

-- Copper as the card's short form (gold alone from one gold up) and in full.
local function money(copper)
    local all = {}
    for _, c in ipairs(COIN) do
        local n = math.floor(copper / c[1])
        copper = copper - n * c[1]
        if n > 0 then all[#all + 1] = c[2]:format(thousands(n)) end
    end
    return all[1], table.concat(all, " ")
end

-- A pair's text: the won ones of all, with their share, and how many were lost.
local function pairText(won, all)
    won = won or 0
    if all < won then return thousands(won) end
    return L["%s / %s · %d%%"]:format(thousands(won), thousands(all), math.floor(won * 100 / all + 0.5)),
        L["%s lost"]:format(thousands(all - won))
end

-- One row of the list as { label, text, tip }, or nil when it is blank.
local function drawn(row, values)
    local n = values[row.id]
    local all = row.played and values[row.played]
    if row.lost and (n or values[row.lost]) then all = (n or 0) + (values[row.lost] or 0) end
    local r = { label = row.label }
    if all then
        r.text, r.tip = pairText(n, all)
    elseif not n then
        return nil
    elseif row.money then
        r.text, r.tip = money(n)
    else
        r.text = thousands(n)
    end
    return r
end

--- A boss statistic's title as the boss and the place: "Onyxia kills (Onyxia's Lair)" is Onyxia, Onyxia's Lair.
--- A title with no place keeps its whole name.
--- @param title string
--- @return string name, string|nil place
function Statistics.BossTitle(title)
    title = title:gsub("\239\188\136", "("):gsub("\239\188\137", ")")   -- the full-width brackets
    local name, place = title:match("^(.-)%s*%(([^()]+)%)%s*$")
    if not name or name == "" then name, place = title, nil end
    return (name:gsub("%s+[Kk]ills$", "")), place
end

local function byKills(a, b)
    if a.n ~= b.n then return a.n > b.n end
    if a.name ~= b.name then return a.name < b.name end
    return (a.place or "") < (b.place or "")
end

-- The boss kills among `values`: every id no row reads. One the client cannot name is left out.
local function bossRows(config, values)
    local taken, out = {}, {}
    for _, row in ipairs(config.rows) do
        taken[row.id] = true
        if row.played or row.lost then taken[row.played or row.lost] = true end
    end
    for id, n in pairs(values) do
        local title = not taken[id] and NS.Compat.StatisticName(id)
        if title then
            local name, place = Statistics.BossTitle(title)
            out[#out + 1] = { name = name, place = place, n = n }
        end
    end
    table.sort(out, byKills)
    return out
end

--- Someone's statistics as they are drawn, or nil with nothing to show: { t, character, combat, instances,
--- skills, bosses, summary }. Each list but `bosses` is { { label, text, tip? } } and may be empty; `bosses` is
--- { { name, place?, n } }, the most killed first; `summary` is up to three of the rows, for the card.
--- @param key string
--- @return table|nil
function Statistics.For(key)
    local stored = NS.Store.Statistics(key)
    if not stored then return nil end
    local config, byID = Statistics.Config(), {}
    local out = { t = stored.t, character = {}, combat = {}, instances = {}, skills = {}, summary = {} }
    for _, row in ipairs(config.rows) do
        local r = drawn(row, stored.values)
        if r then
            local list = out[row.section]
            list[#list + 1], byID[row.id] = r, r
        end
    end
    for _, id in ipairs(SUMMARY) do
        if byID[id] and #out.summary < Statistics.SUMMARY_ROWS then out.summary[#out.summary + 1] = byID[id] end
    end
    out.bosses = bossRows(config, stored.values)
    if next(byID) == nil and #out.bosses == 0 then return nil end
    return out
end
