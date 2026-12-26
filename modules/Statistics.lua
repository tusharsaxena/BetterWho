local _, NS = ...
-- modules/Statistics.lua: NS.Statistics, what the cards and the statistics window draw of someone's stored
-- statistics (NS.Store.Statistics). Pure but for the client's own statistic names; it writes nothing.
--
-- The rows and their order are defaults/Statistics.lua's. A figure the read did not have is no row, and nor is
-- a zero. A won count goes with its played one on one row, "41 / 77 · 53%". Every stored id that is no row's
-- is a boss's kills: its name is the client's ("Onyxia kills (Onyxia's Lair)"), cut into the boss and the place, and
-- its kind that file's. Two statistics of one title are one boss: the higher count is shown, never their sum, since
-- both may have counted the same kill.
--
-- ONCE A CARD. The summary has none of what the cards' other sections say: the dungeons and raids entered are the PvE
-- section's (`pve`), the honorable kills the PvP section's, where the inspect brings them by itself (Lifetime kills).
-- The statistics window has all of them.

NS.Statistics = NS.Statistics or {}
local Statistics = NS.Statistics

local L = NS.L

-- The card's lines, the best first: gold, battlegrounds, kills, then whatever else is known.
local SUMMARY = { 328, 840, 1197, 98, 319, 107 }
Statistics.SUMMARY_ROWS = 3
-- A PvE row's tooltip names this many bosses.
Statistics.TOP_BOSSES = 5

--- This client's statistics (defaults/Statistics.lua), Retail's for a client that is neither.
--- @return table
function Statistics.Config()
    return NS.STATISTICS[NS.Compat.ClientKey()] or NS.STATISTICS.retail
end

local function thousands(n)
    local out = ("%d"):format(n):reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""))
end

--- A whole number as every figure here is written: "1,204".
--- @param n number
--- @return string
function Statistics.Number(n) return thousands(n) end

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

-- ── the bosses ───────────────────────────────────────────────────────────────────────────────

local kindsOf = setmetatable({}, { __mode = "k" })   -- a client's statistics -> { [id] = kind }

--- Every boss statistic `config` (this client's by default) names, { [id] = kind }. Read it, never write it.
--- @param config table|nil
--- @return table
function Statistics.Bosses(config)
    config = config or Statistics.Config()
    if kindsOf[config] then return kindsOf[config] end
    local out = {}
    for kind, ids in pairs(config.bosses.kinds) do
        for _, id in ipairs(ids) do
            local first, last = id, id
            if type(id) == "table" then first, last = id[1], id[2] end
            for each = first, last do out[each] = kind end
        end
    end
    kindsOf[config] = out
    return out
end

--- The ids of the boss kills in order where `config` (this client's by default) has them all, or nil where the
--- client lists them (`bosses.category`).
--- @param config table|nil
--- @return table|nil
function Statistics.FixedBosses(config)
    config = config or Statistics.Config()
    if config.bosses.category then return nil end
    local out = {}
    for id in pairs(Statistics.Bosses(config)) do out[#out + 1] = id end
    table.sort(out)
    return out
end

local function byKills(a, b)
    if a.n ~= b.n then return a.n > b.n end
    if a.name ~= b.name then return a.name < b.name end
    return (a.place or "") < (b.place or "")
end

-- The boss kills among `values`: every id no row reads. One the client cannot name is left out.
local function bossRows(config, values)
    local taken, out, titled = {}, {}, {}
    local kinds = Statistics.Bosses(config)
    for _, row in ipairs(config.rows) do
        taken[row.id] = true
        if row.played or row.lost then taken[row.played or row.lost] = true end
    end
    for id, n in pairs(values) do
        local title = not taken[id] and NS.Compat.StatisticName(id)
        if title and titled[title] then
            titled[title].n = math.max(titled[title].n, n)
        elseif title then
            local name, place = Statistics.BossTitle(title)
            titled[title] = { name = name, place = place, n = n, kind = kinds[id] or "other" }
            out[#out + 1] = titled[title]
        end
    end
    table.sort(out, byKills)
    return out
end

-- The bosses of `kinds` out of `bosses`, those of one place together, the place with the most kills first.
local function byPlace(bosses, kinds)
    local out, kills = {}, {}
    for _, b in ipairs(bosses) do
        if kinds[b.kind] then
            local place = b.place or b.name
            out[#out + 1], kills[place] = b, (kills[place] or 0) + b.n
        end
    end
    table.sort(out, function(a, b)
        local pa, pb = a.place or a.name, b.place or b.name
        if pa == pb then return byKills(a, b) end
        if kills[pa] ~= kills[pb] then return kills[pa] > kills[pb] end
        return pa < pb
    end)
    return out
end

-- ── the PvE section ──────────────────────────────────────────────────────────────────────────

-- The kills of the bosses of `kind`, and the most killed of them as a tooltip's lines, nil with none.
local function killsOf(bosses, kind)
    local n, lines = 0, { L["Most killed:"] }
    for _, b in ipairs(bosses) do
        if b.kind == kind then
            n = n + b.n
            if #lines <= Statistics.TOP_BOSSES then
                lines[#lines + 1] = L["%s: %s"]:format(b.place and b.name .. " · " .. b.place or b.name, thousands(b.n))
            end
        end
    end
    return n, n > 0 and table.concat(lines, "\n") or nil
end

local function pveRows(config, values, bosses)
    local out = {}
    for _, row in ipairs(config.pve) do
        local entered, words, tips = row.entered and values[row.entered], {}, {}
        local kills, top = killsOf(bosses, row.kills)
        if entered then words[1] = L["%s entered"]:format(thousands(entered)) end
        if kills > 0 then
            words[#words + 1] = kills == 1 and L["1 boss kill"] or L["%s boss kills"]:format(thousands(kills))
        end
        tips[1] = row.tip
        tips[#tips + 1] = top
        if words[1] then
            out[#out + 1] = { label = row.label, text = table.concat(words, " · "), tip = tips[1] and table.concat(tips, "\n") }
        end
    end
    return out
end

local DUNGEON, RAID, OTHER = { dungeon = true }, { raid = true, raid20 = true, raid40 = true }, { other = true }

-- ── what is drawn ────────────────────────────────────────────────────────────────────────────

--- Someone's statistics as they are drawn, or nil with nothing to show: { t, character, combat, instances,
--- skills, bosses, dungeonBosses, raidBosses, otherBosses, pve, summary }. Each list is { { label, text, tip? } } and
--- may be empty, but the bosses': `bosses` is { { name, place?, n, kind } }, the most killed first, and the three
--- after it are the same ones by kind, a place's together. `pve` is the cards' PvE section, `summary` up to three
--- of the other rows for the card.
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
    out.dungeonBosses, out.raidBosses = byPlace(out.bosses, DUNGEON), byPlace(out.bosses, RAID)
    out.otherBosses = byPlace(out.bosses, OTHER)
    out.pve = pveRows(config, stored.values, out.bosses)
    if next(byID) == nil and #out.bosses == 0 then return nil end
    return out
end
