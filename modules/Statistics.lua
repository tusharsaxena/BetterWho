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
-- THE SHEET (Statistics.Sheet) is what the statistics window alone draws: WoW Forever's reputation, gear, collection,
-- duels and battlegrounds, every row of them always there. A read that asked for a figure and got none is a 0, since the
-- client writes no 0 of its own; one by an older list than the figure's `since` never asked, and it reads "not known".
--
-- THE ORDER of the boss kills is the places': where that file gives them a level the highest first, equal ones by
-- name, else the place with the most kills first. A place's bosses stand together, the most killed first.
--
-- ONCE A CARD. The summary has none of what the cards' other sections say: the boss kills and the dungeons and raids
-- entered are PvE's (`pve`), the skills Professions', the battlegrounds and the honorable kills PvP's (`battlegrounds`,
-- `honorable`, modules/CardData.lua). The statistics window has all of them.

NS.Statistics = NS.Statistics or {}
local Statistics = NS.Statistics

local L = NS.L

-- The card's lines in order: gold, quests, all kills, creatures killed.
local SUMMARY = { 328, 98, 1197, 107 }
local HONORABLE, BATTLEGROUNDS = 588, 840
-- A PvE row's tooltip names this many bosses.
Statistics.TOP_BOSSES = 5
-- What a hover says of no kills: the client hides some (defaults/Statistics.lua).
Statistics.NONE_TIP = L["0 can also mean that the game did not show this player's kills."]
Statistics.ZERO_TIP = L["0 can also mean that the game did not show this figure."]

--- This client's statistics (defaults/Statistics.lua), Retail's for a client that is neither.
--- @return table
function Statistics.Config()
    return NS.STATISTICS[NS.Compat.ClientKey()] or NS.STATISTICS.retail
end

--- Take out of `values` ({ [id] = n }, the client's own figures of one read, changed in place) what the client adds to a
--- statistic (the config's `adds`). Nothing left is no figure, and one below the other's has none of it in it. Once per
--- read: a second time would take it out again.
--- @param values table
--- @return boolean whether a figure changed
function Statistics.Untangle(values)
    local changed = false
    for id, other in pairs(Statistics.Config().adds or {}) do
        local n, added = values[id], values[other]
        if n and added and added > 0 and n >= added then
            values[id], changed = n > added and n - added or nil, true
        end
    end
    return changed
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

-- The tooltip of `won` fights and `lost` ones, under the row's `label`.
local function fightTip(label, won, lost)
    local all, Fact = won + lost, NS.Tip.Fact
    local share = all > 0 and L["%s of %s (%d%%)"]:format(thousands(won), thousands(all), math.floor(won * 100 / all + 0.5))
    return { title = label, Fact(L["Won"], share or thousands(won), "sem.good"), Fact(L["Lost"], thousands(lost), "sem.bad") }
end

-- A pair's text: the won ones of all, with their share, and its tooltip.
local function pairText(label, won, all)
    won = won or 0
    if all < won then return thousands(won) end
    return L["%s / %s · %d%%"]:format(thousands(won), thousands(all), math.floor(won * 100 / all + 0.5)),
        fightTip(label, won, all - won)
end

-- The sections the window alone draws (THE SHEET).
local SHEET = { reputation = true, gear = true, collection = true, duels = true, battlegrounds = true }

-- One row of the list as { label, text, tip, n, icon }, or nil when it is blank.
local function drawn(row, values)
    local n = values[row.id]
    local all = row.played and values[row.played]
    if row.lost and (n or values[row.lost]) then all = (n or 0) + (values[row.lost] or 0) end
    local r = { label = row.card or row.label, n = n, icon = row.icon }
    if all then
        r.text, r.tip = pairText(r.label, n, all)
    elseif not n then
        return nil
    elseif row.money then
        local text, full = money(n)
        r.text, r.tip = text, full ~= text and { NS.Tip.Fact(r.label, full) } or nil
    else
        r.text = thousands(n)
    end
    return r
end

--- The rank a profession's skill `n` is of and the highest skill there is; nothing on a client without ranks.
--- @param n number|nil
--- @return string|nil rank, number|nil highest
function Statistics.Rank(n)
    local ranks = Statistics.Config().ranks
    if not (ranks and n) then return nil end
    local last = ranks[#ranks]
    for _, r in ipairs(ranks) do
        if n <= r[1] then return r[2], last[1] end
    end
    return last[2], last[1]
end

--- A boss statistic's title as the boss and the place: "Onyxia kills (Onyxia's Lair)" is Onyxia, Onyxia's Lair.
--- A title with no place keeps its whole name.
--- @param title string
--- @return string name, string|nil place
function Statistics.BossTitle(title)
    title = title:gsub("\239\188\136", "("):gsub("\239\188\137", ")")   -- the full-width brackets; glyph: data
    local name, place = title:match("^(.-)%s*%(([^()]+)%)%s*$")
    if not name or name == "" then name, place = title, nil end
    return (name:gsub("%s+[Kk]ills$", "")), place
end

-- ── the bosses ───────────────────────────────────────────────────────────────────────────────

-- A client's statistics -> { ids = its rows' ids in order, taken = { [id] = true } of them, kinds = { [id] = kind },
-- places = { [id] = its place's entry in `kinds` } }.
local listed = setmetatable({}, { __mode = "k" })

-- Every id `config`'s rows read, each once, as a list and as a set.
local function rowIDs(config)
    local ids, taken = {}, {}
    local function add(id)
        if id and not taken[id] then ids[#ids + 1], taken[id] = id, true end
    end
    for _, row in ipairs(config.rows) do
        add(row.id)
        add(row.played or row.lost)
        add(row.of)
        for _, c in ipairs(row.counts or {}) do add(c.id) end
    end
    return ids, taken
end

local function listOf(config)
    if listed[config] then return listed[config] end
    local out = { kinds = {}, places = {} }
    out.ids, out.taken = rowIDs(config)
    for kind, entries in pairs(config.bosses.kinds) do
        for _, entry in ipairs(entries) do
            if entry.level then
                for _, id in ipairs(entry) do out.kinds[id], out.places[id] = kind, entry end
            else
                for id = entry[1], entry[2] do out.kinds[id] = kind end
            end
        end
    end
    listed[config] = out
    return out
end

--- The ids `config`'s (this client's by default) rows read, each once, the bosses' not among them. Read it, never write it.
--- @param config table|nil
--- @return number[]
function Statistics.IDs(config) return listOf(config or Statistics.Config()).ids end

--- Every boss statistic `config` (this client's by default) names, { [id] = kind }. Read it, never write it.
--- @param config table|nil
--- @return table
function Statistics.Bosses(config) return listOf(config or Statistics.Config()).kinds end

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

-- The boss kills among `values`: every id no row reads. One the client cannot name is left out, and so is one on no
-- list whose title names no place ("Has Died"): an earlier version stored such figures, and they count no boss.
local function bossRows(config, values)
    local out, titled = {}, {}
    local list = listOf(config)
    for id, n in pairs(values) do
        local title = not list.taken[id] and NS.Compat.StatisticName(id)
        local name, place
        if title then name, place = Statistics.BossTitle(title) end
        if name and (place or list.kinds[id]) then
            local b = titled[title]
            if b then
                b.n = math.max(b.n, n)
            else
                local at = list.places[id] or {}
                b = { name = name, place = place, n = n, kind = list.kinds[id] or "other", level = at.level, first = at.first }
                titled[title], out[#out + 1] = b, b
            end
        end
    end
    table.sort(out, byKills)
    return out
end

-- The bosses of `kind` out of `bosses`, in the order the header gives.
local function byPlace(bosses, kind)
    local out, kills = {}, {}
    for _, b in ipairs(bosses) do
        if b.kind == kind then
            local place = b.place or b.name
            out[#out + 1], kills[place] = b, (kills[place] or 0) + b.n
        end
    end
    table.sort(out, function(a, b)
        local pa, pb = a.place or a.name, b.place or b.name
        if pa == pb then return byKills(a, b) end
        if a.level ~= b.level then return (a.level or 0) > (b.level or 0) end
        if a.first ~= b.first then return a.first == true end
        if not a.level and kills[pa] ~= kills[pb] then return kills[pa] > kills[pb] end
        return pa < pb
    end)
    return out
end

local function bossSections(config, bosses)
    local out = {}
    for _, sec in ipairs(config.bosses.sections) do
        local list = byPlace(bosses, sec.kind)
        if #list > 0 or sec.always then out[#out + 1] = { kind = sec.kind, label = sec.label, bosses = list } end
    end
    return out
end

-- ── the PvE section ──────────────────────────────────────────────────────────────────────────

--- "21 bosses", for the bosses someone has killed.
--- @param n number
--- @return string
function Statistics.BossCount(n) return n == 1 and L["1 boss"] or L["%d bosses"]:format(n) end

-- The kills of the bosses of `kind`, the most killed of them as a tooltip's lines, none with no kill, and how many
-- bosses they are of.
local function killsOf(bosses, kind)
    local n, count, lines = 0, 0, { NS.Tip.Head(L["Most killed"]) }
    for _, b in ipairs(bosses) do
        if b.kind == kind then
            n, count = n + b.n, count + 1
            if #lines <= Statistics.TOP_BOSSES then
                lines[#lines + 1] = NS.Tip.Row(b.name, thousands(b.n), b.place)
            end
        end
    end
    return n, n > 0 and lines or { Statistics.NONE_TIP }, count
end

-- `drawnRows`: the rows of the list that were drawn, by id. `asked`: whether the bosses were asked for, so that no
-- kills are a 0 and not merely unknown.
local function pveRows(config, drawnRows, bosses, asked)
    local out = {}
    for _, row in ipairs(config.pve) do
        local entered = drawnRows[row.entered or 0]
        local kills, top, count = killsOf(bosses, row.kills)
        if not row.kills then
            out[#out + 1] = entered
        elseif kills > 0 or (row.always and asked) then
            local tip = NS.Tip.List(entered and NS.Tip.Row(entered.label, entered.text), row.note)
            tip.title = row.label
            for _, line in ipairs(top) do tip[#tip + 1] = line end
            out[#out + 1] = { label = row.label, text = thousands(kills), n = kills, tip = tip,
                tail = count > 0 and " · " .. Statistics.BossCount(count) or nil }
        end
    end
    return out
end

-- Whether `values` has a figure of the window's own sections.
local function hasSheet(config, values)
    for _, row in ipairs(config.rows) do
        if SHEET[row.section] and (values[row.id] or values[row.played or row.lost or 0]) then return true end
    end
    return false
end

-- ── what is drawn ────────────────────────────────────────────────────────────────────────────

local function bySkill(a, b)
    if a.n ~= b.n then return a.n > b.n end
    return a.label < b.label
end

--- Someone's statistics as they are drawn, or nil with nothing to show: { t, character, combat, pvp, instances,
--- primary, secondary, summary, pve, honorable, battlegrounds, sheet, bosses, bossSections }. Each list is
--- { { label, text, tip?, icon? } } and may be empty, but the bosses': `bosses` is { { name, place?, n, kind, level?, first? } },
--- the most killed first, and `bossSections` the same ones as the window lists them, { { kind, label, bosses } }.
--- `primary` and `secondary` are the professions, the highest skill first, `summary` and `pve` the cards' lines, and
--- `honorable` and `battlegrounds` two rows for the cards' PvP, nil while not known. `sheet` says that Statistics.Sheet
--- has a figure to show.
--- @param key string
--- @return table|nil
function Statistics.For(key)
    local stored = NS.Store.Statistics(key)
    if not stored then return nil end
    local config, byID = Statistics.Config(), {}
    local out = { t = stored.t, character = {}, combat = {}, pvp = {}, instances = {}, primary = {}, secondary = {},
        summary = {} }
    for _, row in ipairs(config.rows) do
        local r = (not SHEET[row.section] or row.card) and drawn(row, stored.values)
        local list = out[row.section]
        if r then byID[row.id] = r end
        if r and list then list[#list + 1] = r end
    end
    out.sheet = hasSheet(config, stored.values)
    for _, id in ipairs(SUMMARY) do out.summary[#out.summary + 1] = byID[id] end
    out.honorable, out.battlegrounds = byID[HONORABLE], byID[BATTLEGROUNDS]
    table.sort(out.primary, bySkill)
    table.sort(out.secondary, bySkill)
    for _, r in ipairs(out.primary) do r.tip = L["The highest skill reached. A profession they gave up may still be listed."] end
    out.bosses = bossRows(config, stored.values)
    out.bossSections = bossSections(config, out.bosses)
    out.pve = pveRows(config, byID, out.bosses, (stored.rev or 0) >= config.bosses.since)
    if next(byID) == nil and #out.bosses == 0 and not out.sheet then return nil end
    return out
end

-- ── the statistics window's own sections (THE SHEET) ─────────────────────────────────────────

-- The figure `id` of `row` in `read` (Store.Statistics' answer): 0 for one asked for without an answer, nil for one that
-- read never asked for.
local function figure(read, row, id)
    return read.values[id] or (read.rev or 0) >= (row.since or 0) and 0 or nil
end

-- A row nobody asked about yet.
local function unread(row)
    return { label = row.label, text = L["not known"], muted = true,
        tip = L["Their statistics were last read before Better Who asked for this one. Inspect them again to fill it in."] }
end

-- A count, with the share it is of another one where it is a part (`of`).
local function countRow(row, read)
    local n, all = figure(read, row, row.id), row.of and figure(read, row, row.of)
    if not n then return unread(row) end
    return { label = row.label, n = n, text = thousands(n), muted = n == 0, tip = n == 0 and Statistics.ZERO_TIP or nil,
        share = all and all > 0 and math.min(1, n / all) or nil }
end

-- What else a battleground counted, "12 flags captured", "3 returned"; none with nothing at all.
local function alsoCounted(row, read)
    local parts, sum = {}, 0
    for i, c in ipairs(row.counts or {}) do
        local n = figure(read, row, c.id) or 0
        parts[i], sum = (n == 1 and c.one or c.many):format(thousands(n)), sum + n
    end
    return sum > 0 and parts or {}
end

-- Put the lost ones into `r`, a row of `won` fights, and the share won: 0 and no percentage with none fought.
local function addLost(r, won, lost)
    local all = won + lost
    r.lost, r.share = L["%s lost"]:format(thousands(lost)), all > 0 and won / all or 0
    r.percent = all > 0 and L["%d%%"]:format(math.floor(r.share * 100 + 0.5)) or nil
    r.text = r.won .. " · " .. r.lost .. (r.percent and " · " .. r.percent or "")
end

-- A battleground's tooltip: its fights, then what else it `counted`; `lost` is below 0 where that is not known.
local function foughtTip(label, won, lost, counted, none)
    local tip = lost >= 0 and fightTip(label, won, lost)
        or { title = label, NS.Tip.Fact(L["Won"], thousands(won), "sem.good") }
    for _, words in ipairs(counted) do tip[#tip + 1] = NS.Tip.Line(words) end
    if none and not counted[1] then tip[#tip + 1] = Statistics.ZERO_TIP end
    return tip
end

-- Won and lost; the won ones alone where the client gave fewer played than won.
local function foughtRow(row, read)
    local won, other = figure(read, row, row.id), figure(read, row, row.played or row.lost)
    if not (won or other) then return unread(row) end
    won, other = won or 0, other or 0
    local counted = alsoCounted(row, read)
    local r = { label = row.label, n = won, won = L["%s won"]:format(thousands(won)),
        note = counted[1] and table.concat(counted, " · ") or nil }
    local lost = row.lost and other or other - won
    r.text = r.won
    if lost >= 0 then addLost(r, won, lost) end
    r.tip = foughtTip(r.label, won, lost, counted, won + other == 0)
    return r
end

-- "20 factions met", or nil while not known.
local function metWords(config, read)
    for _, row in ipairs(config.rows) do
        local met = row.of and figure(read, row, row.of)
        if met then return met == 1 and L["1 faction met"] or L["%s factions met"]:format(thousands(met)) end
    end
    return nil
end

--- What the statistics window alone shows of someone (THE SHEET), or nil with no statistics or on a client that has none
--- of it: { reputation, gear, collection, duels, battlegrounds, met }, each a list of { label, text, muted?, tip?, share?,
--- note?, won?, lost?, percent? }; `share` (0 to 1) is its bar, and `won`, `lost` and `percent` are the parts of `text` on a
--- row of fights. `met` counts the factions met.
--- @param key string
--- @return table|nil
function Statistics.Sheet(key)
    local config, read = Statistics.Config(), NS.Store.Statistics(key)
    if not read then return nil end
    local person = NS.Store.Person(key)
    local side = person and person.faction or NS.Compat.UnitFaction("player")
    local out, any = { met = metWords(config, read) }, false
    for _, row in ipairs(config.rows) do
        if SHEET[row.section] and (not row.side or row.side == side) then
            local list = out[row.section] or {}
            list[#list + 1] = ((row.played or row.lost) and foughtRow or countRow)(row, read)
            out[row.section], any = list, true
        end
    end
    return any and out or nil
end
