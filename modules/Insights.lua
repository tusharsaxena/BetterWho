local _, NS = ...
-- modules/Insights.lua — NS.Insights, the Insights tab's figures (BW-INS, spec §7; approved in
-- inputs/mockups/history-insights.html, built like Ka0s Loot History's Insights tab). Pure over the
-- store: it draws nothing (modules/InsightsTab.lua draws).
--
-- THE TALLY. Every figure follows the tab's filter bar, which is a view of modules/HistoryView.lua's
-- (the tab "insights": its own live and saved view, the same matcher as the History tab). A tally
-- (I.NewTally) takes the walker's chunks (NS.Store.Walker's: whole people, newest first), marks each
-- sighting's level-up and fills its person fields exactly as the History tab's gather does
-- (NS.HistoryView.MarkUps, Enrich: the menus offer everything stored), and counts the sightings the
-- view keeps. It holds counters only, never the rows, so a large history costs one pass and a few
-- small tables. I.Run drives a tally through NS.Store.AllSightings, a step a frame
-- (NS.Store.CHUNK_MS each); I.Compute runs one in a single call (the suites, the perf scenario).
--
-- THE FIGURES (I.Compute's and I.Run's result):
--   tiles     sightings, players, guilds (distinct non-blank guilds), newThisWeek (players first
--             seen in the 7 days before `now`), zone { name, n } (the busiest zone), hour { hour, n }
--             (the busiest hour of the day), mostSeen { key, name, n }, dinged (players with a kept
--             level-up sighting; the mark is read before the filters, as on the History tab)
--   sections  class (players by their class), level (players by the band of their newest kept
--             level, NS.HistoryView.Band), zone (sightings), guild (players seen in it), source
--             (sightings, as a share): I.Rows answers each as bar rows, largest first, TOP_N at most
--             (level in level order, highest first)
--   heat      { cells[weekday][hour] = sightings, max }: weekday 1 is Monday, hour 0 to 23, local time
--   total, people    everything the walk met (the footer's "of N")
--   shown, players   the sightings and people the view keeps
--   options          what each filter's menu can offer (NS.HistoryView.Options reads it)
-- A tie goes to the name first in alphabetical order, so a figure never flickers between two.
--
-- LOAD ORDER. After modules/HistoryView.lua and modules/Store.lua, which it reads at call time. No
-- file-scope dependency.

NS.Insights = NS.Insights or {}
local I = NS.Insights
local L = NS.L

local WEEK = 7 * 86400
I.TOP_N = 8
I.NONE = "-"
-- The heatmap's slot memo is keyed by quarter hours: every real time zone offset is a whole number
-- of them, so one quarter hour never straddles two local hours.
local SLOT = 900

I.WEEKDAYS = { L["Monday"], L["Tuesday"], L["Wednesday"], L["Thursday"], L["Friday"], L["Saturday"],
    L["Sunday"] }
I.WEEKDAY_SHORT = { L["Mon"], L["Tue"], L["Wed"], L["Thu"], L["Fri"], L["Sat"], L["Sun"] }

-- ── the heatmap's slots ─────────────────────────────────────────────────────────────────────

local slotMemo, slotCount = {}, 0

--- The weekday (1 Monday to 7 Sunday) and the hour (0 to 23) of `t`, in local time. Memoized per
--- quarter hour, so a large history calls `date` once per quarter hour it holds.
--- @param t number
--- @return number weekday, number hour
function I.HourOf(t)
    local q = math.floor(t / SLOT)
    local hit = slotMemo[q]
    if not hit then
        local d = date("*t", q * SLOT)
        hit = { (d.wday + 5) % 7 + 1, d.hour }
        if slotCount > 20000 then slotMemo, slotCount = {}, 0 end
        slotMemo[q], slotCount = hit, slotCount + 1
    end
    return hit[1], hit[2]
end

--- An hour as the tiles and the heatmap's hover say it: "21:00 to 22:00".
--- @param hour number
--- @return string
function I.HourLabel(hour)
    return L["%02d:00 to %02d:00"]:format(hour, (hour + 1) % 24)
end

-- ── the tally ───────────────────────────────────────────────────────────────────────────────

local function blank(x) return x == nil or x == "" end

local function bump(t, k) t[k] = (t[k] or 0) + 1 end

local function newHeat()
    local cells = {}
    for wd = 1, 7 do
        local row = {}
        for h = 0, 23 do row[h] = 0 end
        cells[wd] = row
    end
    return { cells = cells, max = 0 }
end

-- The player's level counted in the level section: its band's key and low end (BW-PERF: counted as
-- the tally goes, so the layout never walks every player).
local function noteLevel(acc, level)
    if type(level) ~= "number" then return end
    local lo, hi = NS.HistoryView.Band(level, acc.cap)
    local key = lo == hi and tostring(lo) or (lo .. "-" .. hi)
    bump(acc.levels, key)
    acc.bands[key] = lo
end

-- The most seen player so far: the largest count, a tie to the name first in order (the lowered name
-- read once a player, on their first tie).
local function noteMostSeen(acc, key, p)
    local best = acc.best
    if best and (p.n < best.n or (p.n == best.n and key == acc.bestKey)) then return end
    if best and p.n == best.n then
        p.lname = p.lname or (p.name or key):lower()
        best.lname = best.lname or (best.name or acc.bestKey):lower()
        if p.lname >= best.lname then return end
    end
    acc.best, acc.bestKey = p, key
end

-- The first sighting of a person a chunk holds is their newest: its level is the one the level
-- section counts. The class, level and guild sections and the most seen tile are counted here, as
-- the tally goes (BW-PERF: their layout at 150,000 sightings walked 30,000 players in one frame).
local function notePlayer(acc, s)
    local p = acc.players[s.key]
    if not p then
        p = { n = 0, name = s.name, class = s.class, level = s.level }
        acc.players[s.key] = p
        acc.playerCount = acc.playerCount + 1
        bump(acc.classes, s.class or "")
        noteLevel(acc, p.level)
        local person = NS.Store.Person(s.key)
        local first = person and person.firstSeen
        if first and first >= acc.weekAgo then acc.newThisWeek = acc.newThisWeek + 1 end
    end
    p.n = p.n + 1
    noteMostSeen(acc, s.key, p)
    if p.level == nil and s.level ~= nil then
        p.level = s.level
        noteLevel(acc, p.level)
    end
    if s.up and not p.up then p.up, acc.dinged = true, acc.dinged + 1 end
    if not blank(s.guild) then
        local g = acc.guildPlayers[s.guild]
        if not g then
            g = {}
            acc.guildPlayers[s.guild] = g
        end
        if not g[s.key] then
            g[s.key] = true
            bump(acc.guildCounts, s.guild)
        end
    end
end

local function keep(acc, s)
    acc.shown = acc.shown + 1
    notePlayer(acc, s)
    if not blank(s.zone) then bump(acc.zones, s.zone) end
    if s.source then bump(acc.sources, s.source) end
    local wd, hour = I.HourOf(s.t or 0)
    bump(acc.hours, hour)
    local row = acc.heat.cells[wd]
    row[hour] = row[hour] + 1
    if row[hour] > acc.heat.max then acc.heat.max = row[hour] end
end

-- The key with the largest count in `counts` (a tie: the label first in order), and its count.
local function busiest(counts, labelOf)
    local best, bestN, bestLabel
    for k, n in pairs(counts) do
        local label = labelOf and labelOf(k) or tostring(k)
        if not best or n > bestN or (n == bestN and label < bestLabel) then
            best, bestN, bestLabel = k, n, label
        end
    end
    return best, bestN
end

local function finish(acc)
    local guilds = 0
    for _ in pairs(acc.guildPlayers) do guilds = guilds + 1 end
    local zone, zoneN = busiest(acc.zones)
    local hour, hourN = busiest(acc.hours, function(h) return ("%02d"):format(h) end)
    local seenKey, seenN = acc.bestKey, acc.best and acc.best.n
    return {
        total = acc.total, people = acc.people, shown = acc.shown, players = acc.playerCount,
        options = acc.options,
        tiles = {
            sightings = acc.shown, players = acc.playerCount, guilds = guilds, newThisWeek = acc.newThisWeek,
            zone = zone and { name = zone, n = zoneN } or nil,
            hour = hour and { hour = hour, n = hourN } or nil,
            mostSeen = seenKey and { key = seenKey, name = acc.players[seenKey].name or seenKey, n = seenN } or nil,
            dinged = acc.dinged,
        },
        playerList = acc.players, zones = acc.zones, sources = acc.sources, guildPlayers = acc.guildPlayers,
        heat = acc.heat, classes = acc.classes, levels = acc.levels, bands = acc.bands,
        guildCounts = acc.guildCounts,
    }
end

--- A tally of the sightings `view` keeps at `now`: `tally.Add(chunk)` takes one walker chunk (whole
--- people, newest first), `tally.Result()` answers the figures (see the header).
--- @param view table a NS.HistoryView view
--- @param now number|nil
--- @return table
function I.NewTally(view, now)
    now = now or time()
    local accept = NS.HistoryView.Matcher(view, now)
    local HV = NS.HistoryView
    local cap = NS.Compat.MaxLevel()
    local acc = {
        total = 0, people = 0, shown = 0, playerCount = 0, newThisWeek = 0, dinged = 0,
        weekAgo = now - WEEK, seen = {}, players = {}, guildPlayers = {}, zones = {}, sources = {},
        hours = {}, heat = newHeat(), options = HV.NewOptions(),
        classes = {}, levels = {}, bands = {}, guildCounts = {}, cap = cap,
    }
    local tally = {}
    function tally.Add(chunk)
        HV.MarkUps(chunk)
        for _, s in ipairs(chunk) do
            acc.total = acc.total + 1
            if not acc.seen[s.key] then acc.seen[s.key], acc.people = true, acc.people + 1 end
            HV.Enrich(s, acc.options, cap)
            if accept(s) then keep(acc, s) end
        end
    end
    function tally.Result() return finish(acc) end
    return tally
end

--- The figures for `view` at `now`, in one call (every sighting walked at once).
--- @param view table
--- @param now number|nil
--- @return table
function I.Compute(view, now)
    local tally = I.NewTally(view, now)
    tally.Add((NS.Store.Walker(nil).Step(nil)))
    return tally.Result()
end

--- The figures for `view` at `now`, a step a frame through NS.Store.AllSightings; `onDone(result)`
--- once the walk ends. The handle's Cancel() stops it (and `onDone` never runs).
--- @param view table
--- @param now number|nil
--- @param onDone function
--- @return table handle { Cancel }
function I.Run(view, now, onDone)
    local tally = I.NewTally(view, now)
    local handle
    -- the walk reuses its rows: the tally keeps counters only, never a row (BW-PERF)
    handle = NS.Store.AllSightings(nil, tally.Add, function()
        if handle and handle.stopped then return end
        onDone(tally.Result())
    end, true)
    return handle
end

-- ── the tiles ───────────────────────────────────────────────────────────────────────────────

local function thousands(n)
    local s = tostring(math.floor(n or 0))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""))
end
I.Thousands = thousands

--- The eight tiles, in the mockup's order: { key, value, caption, tip } with the words on show.
--- @param r table a result
--- @return table[]
function I.Tiles(r)
    local t = r.tiles
    local zone = t.zone and t.zone.name or I.NONE
    local hour = t.hour and I.HourLabel(t.hour.hour) or I.NONE
    local seen = t.mostSeen and L["%s (%d)"]:format(t.mostSeen.name, t.mostSeen.n) or I.NONE
    local tiles = {
        { key = "sightings", value = thousands(t.sightings), caption = L["sightings"] },
        { key = "players", value = thousands(t.players), caption = L["players"] },
        { key = "guilds", value = thousands(t.guilds), caption = L["guilds"] },
        { key = "newThisWeek", value = thousands(t.newThisWeek), caption = L["new this week"] },
        { key = "zone", value = zone, caption = L["busiest zone"],
            tip = t.zone and L["%s: %s sightings"]:format(zone, thousands(t.zone.n)) },
        { key = "hour", value = hour, caption = L["busiest hour"],
            tip = t.hour and L["%s: %s sightings"]:format(hour, thousands(t.hour.n)) },
        { key = "mostSeen", value = seen, caption = L["most seen"], openKey = t.mostSeen and t.mostSeen.key },
        { key = "dinged", value = thousands(t.dinged), caption = L["dinged while you watched"] },
    }
    return tiles
end

-- ── the sections ────────────────────────────────────────────────────────────────────────────

I.SECTIONS = { "class", "level", "zone", "guild", "source" }
I.SECTION_TITLE = {
    class = L["Players by class"], level = L["Players by level"], zone = L["Top zones"],
    guild = L["Top guilds (players seen)"], source = L["By source"],
}


local function classLabel(token)
    if token == "" then return L["Unknown"] end
    return NS.Compat.ClassName(token) or token
end

local function classColor(token)
    local cr, cg, cb = NS.Compat.ClassColor(token ~= "" and token or nil)
    return cr and { cr, cg, cb } or nil
end

-- Counts as bar rows: largest first (a tie: the label first), TOP_N at most, the largest filling
-- the track.
local function toRows(counts, labelOf, valueOf, colorOf, order)
    local list = {}
    local n = 0
    for k, c in pairs(counts) do
        local label = labelOf(k)
        n = n + 1
        list[n] = { key = k, n = c, label = label, lower = label:lower() }
    end
    table.sort(list, order or function(a, b)
        if a.n ~= b.n then return a.n > b.n end
        return a.lower < b.lower
    end)
    local top = 0
    for _, x in ipairs(list) do if x.n > top then top = x.n end end
    local rows = {}
    for i = 1, math.min(#list, I.TOP_N) do
        local x = list[i]
        local value = valueOf(x.n)
        rows[i] = { key = x.key, label = x.label, n = x.n, value = value, frac = top > 0 and x.n / top or 0,
            color = colorOf and colorOf(x.key) or nil, tip = L["%s: %s"]:format(x.label, value) }
    end
    return rows
end

--- One section's bar rows (LibKa0s-Charts-1.0's renderBarSection shape, plus `key` and `n`):
--- `class`, `level`, `zone`, `guild` or `source`.
--- @param r table a result
--- @param section string
--- @return table[]
function I.Rows(r, section)
    if section == "class" then
        return toRows(r.classes, classLabel, thousands, classColor)
    elseif section == "level" then
        local bands = r.bands
        return toRows(r.levels, tostring, thousands, nil, function(a, b) return bands[a.key] > bands[b.key] end)
    elseif section == "zone" then
        return toRows(r.zones, tostring, thousands)
    elseif section == "guild" then
        return toRows(r.guildCounts, tostring, thousands)
    elseif section == "source" then
        local shown = r.shown
        return toRows(r.sources, function(k) return NS.HistoryView.SOURCE_LABEL[k] or k end, function(n)
            return ("%d%%"):format(math.floor(n * 100 / math.max(1, shown) + 0.5))
        end)
    end
    return {}
end

-- ── the export ──────────────────────────────────────────────────────────────────────────────

--- An Export table (LibKa0s-Export-1.0's shape) of the figures on show: one row a tile, a section
--- bar and a heatmap cell with sightings, each { section, label, value }.
--- @param r table a result
--- @param title string
--- @return table { title, columns, rows }
function I.ExportTable(r, title)
    local rows = {}
    for _, tile in ipairs(I.Tiles(r)) do
        rows[#rows + 1] = { section = L["Tiles"], label = tile.caption, value = tile.value }
    end
    for _, section in ipairs(I.SECTIONS) do
        for _, bar in ipairs(I.Rows(r, section)) do
            rows[#rows + 1] = { section = I.SECTION_TITLE[section], label = bar.label, value = bar.value }
        end
    end
    for wd = 1, 7 do
        for h = 0, 23 do
            local n = r.heat.cells[wd][h]
            if n > 0 then
                rows[#rows + 1] = { section = L["When people are online"],
                    label = I.WEEKDAYS[wd] .. " " .. I.HourLabel(h), value = tostring(n) }
            end
        end
    end
    local function col(key, label) return { key = key, label = label, export = function(x) return x[key] end } end
    return { title = title, rows = rows,
        columns = { col("section", L["Section"]), col("label", L["Label"]), col("value", L["Value"]) } }
end
