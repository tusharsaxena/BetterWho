local _, NS = ...
-- modules/Insights.lua — NS.Insights, the Insights tab's figures (BW-INS, spec §7; approved in
-- inputs/mockups/history-insights.html, built like Ka0s Loot History's Insights tab). Pure over the
-- store: it draws nothing (modules/InsightsTab.lua draws).
--
-- THE TALLY. Every figure follows the tab's filter bar, which is a view of modules/HistoryView.lua's
-- (the tab "insights": its own live and saved view, the same matcher as the History tab). A tally
-- (I.NewTally) takes the walker's chunks (NS.Store.Walker's: whole people, newest first), fills each
-- sighting's person fields exactly as the History tab's gather does (NS.HistoryView.Enrich: the menus
-- offer everything stored), and counts the sightings the view keeps (NS.HistoryView.Matcher), every one
-- of them, where the History list shows a person once. It holds counters only, never the rows, so a large history costs one pass and a few
-- small tables. I.NewFigures runs a tally over NS.Store.Walker, a step at a time
-- (NS.Store.CHUNK_MS each); I.Compute runs one in a single call (the suites, the perf scenario).
--
-- PER PERSON. The groups with you, the inspect and the first seen time belong to the person, not to a
-- sighting, so a filter keeps those of the people it keeps a sighting of.
--
-- THE FIGURES (I.Compute's and I.NewFigures' result):
--   tiles     sightings, players, guilds (distinct non-blank guilds), newThisWeek (players first
--             seen in the 7 days before `now`), inspected (players with an inspect), grouped (players
--             you grouped with), hour { hour, n } (the busiest hour of the day), mostSeen { key, name, n }
--   sections  class (players by their class), level (players by the band of their newest kept
--             level, NS.HistoryView.Band), source (sightings, as a share), groupPlayers (your groups
--             with each player), groupGuilds (the same summed by the guild they are in now), zone
--             (sightings), guild (players seen in it), race (players), tree (inspected players by the
--             tree with most points on WoW Forever, by specialization on Retail), days (players first
--             seen on each of the last DAYS days, oldest first), by (sightings by your own character):
--             I.Rows answers each as bar rows, largest first, TOP_N at most (GROUP_N for the groups;
--             level in level order, highest first)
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
I.GROUP_N = 10     -- the two grouped sections' longest list
I.DAYS = 14        -- the days the new players section covers, today among them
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

-- Whether grouped player `a` ranks above `b`: more groups, then the name first in order, then the key.
local function groupedBefore(a, b)
    if a.n ~= b.n then return a.n > b.n end
    if a.lower ~= b.lower then return a.lower < b.lower end
    return a.key < b.key
end

-- A player's groups with you: the tile, the GROUP_N most grouped (kept in order as the tally goes) and
-- their guild's sum.
local function noteGroups(acc, key, p, person)
    local n = person.groups and #person.groups or 0
    if n == 0 then return end
    acc.grouped = acc.grouped + 1
    local row = { key = key, name = p.name or key, class = p.class, n = n }
    row.lower = row.name:lower()
    local top, i = acc.groupTop, #acc.groupTop
    while i > 0 and groupedBefore(row, top[i]) do i = i - 1 end
    if i < I.GROUP_N then
        table.insert(top, i + 1, row)
        top[I.GROUP_N + 1] = nil
    end
    if blank(person.guild) then return end
    acc.groupGuilds[person.guild] = (acc.groupGuilds[person.guild] or 0) + n
    bump(acc.groupMembers, person.guild)
end

-- The tree with the most points, the first of a tie; nil with none.
local function topTree(trees)
    local best
    for _, tree in ipairs(trees or {}) do
        if (tree.points or 0) > (best and best.points or 0) then best = tree end
    end
    return best
end

-- An inspected player: the tile, and what they play. WoW Forever's spec id is class-wide, so the tree
-- with the most points names it there; Retail's most spent tree is the class's own, so the spec does.
local function noteInspect(acc, p, person)
    local ins = person.inspect
    if not ins then return end
    acc.inspected = acc.inspected + 1
    local name
    if acc.forever then
        local tree = topTree(ins.trees)
        name = tree and tree.name
    else
        name = NS.Compat.SpecName(ins.spec) or (ins.trees and ins.trees[2] and ins.trees[2].name)
    end
    if blank(name) then return end
    local key = (p.class or "") .. ":" .. name
    if not acc.treeInfo[key] then acc.treeInfo[key] = { name = name, class = p.class } end
    bump(acc.trees, key)
end

-- When a player was first seen: this week's tile, and the day of the last DAYS it falls on.
local function noteFirstSeen(acc, first)
    if not first then return end
    if first >= acc.weekAgo then acc.newThisWeek = acc.newThisWeek + 1 end
    if first < acc.dayStarts[1] then return end
    for i = I.DAYS, 1, -1 do
        if first >= acc.dayStarts[i] then
            acc.days[i] = acc.days[i] + 1
            return
        end
    end
end

-- What belongs to the person, counted once, at the first of their sightings the view keeps.
local function notePerson(acc, s, p)
    bump(acc.classes, s.class or "")
    bump(acc.races, s.race or "")
    noteLevel(acc, p.level)
    local person = NS.Store.Person(s.key)
    if not person then return end
    noteFirstSeen(acc, person.firstSeen)
    noteInspect(acc, p, person)
    noteGroups(acc, s.key, p, person)
end

-- The first sighting of a person a chunk holds is their newest: its level is the one the level
-- section counts. The per player sections and the most seen tile are counted here, as the tally goes
-- (BW-PERF: their layout at 150,000 sightings walked 30,000 players in one frame).
local function notePlayer(acc, s)
    local p = acc.players[s.key]
    if not p then
        p = { n = 0, name = s.name, class = s.class, level = s.level }
        acc.players[s.key] = p
        acc.playerCount = acc.playerCount + 1
        notePerson(acc, s, p)
    end
    p.n = p.n + 1
    noteMostSeen(acc, s.key, p)
    if p.level == nil and s.level ~= nil then
        p.level = s.level
        noteLevel(acc, p.level)
    end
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
    if not blank(s.by) then bump(acc.bys, s.by) end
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
    local hour, hourN = busiest(acc.hours, function(h) return ("%02d"):format(h) end)
    local seenKey, seenN = acc.bestKey, acc.best and acc.best.n
    return {
        total = acc.total, people = acc.people, shown = acc.shown, players = acc.playerCount,
        options = acc.options,
        tiles = {
            sightings = acc.shown, players = acc.playerCount, guilds = guilds, newThisWeek = acc.newThisWeek,
            inspected = acc.inspected, grouped = acc.grouped,
            hour = hour and { hour = hour, n = hourN } or nil,
            mostSeen = seenKey and { key = seenKey, name = acc.players[seenKey].name or seenKey, n = seenN } or nil,
        },
        playerList = acc.players, zones = acc.zones, sources = acc.sources, guildPlayers = acc.guildPlayers,
        heat = acc.heat, classes = acc.classes, levels = acc.levels, bands = acc.bands,
        guildCounts = acc.guildCounts, cap = acc.cap, races = acc.races, bys = acc.bys, trees = acc.trees,
        treeInfo = acc.treeInfo, groupTop = acc.groupTop, groupGuilds = acc.groupGuilds,
        groupMembers = acc.groupMembers, days = acc.days, dayStarts = acc.dayStarts,
    }
end

-- The starts of the last DAYS days in local time, oldest first, and a zero count for each. Stepped back
-- from noon, so a clock change never lands on the day before or after.
local function newDays(now)
    local starts, counts = {}, {}
    local noon = date("*t", now)
    noon.hour, noon.min, noon.sec, noon.isdst = 12, 0, 0, nil
    noon = time(noon)
    for i = 1, I.DAYS do
        starts[i], counts[i] = NS.Shared.DayStart(noon - (I.DAYS - i) * 86400), 0
    end
    return starts, counts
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
    local dayStarts, days = newDays(now)
    local acc = {
        total = 0, people = 0, shown = 0, playerCount = 0, newThisWeek = 0, inspected = 0, grouped = 0,
        weekAgo = now - WEEK, seen = {}, players = {}, guildPlayers = {}, zones = {}, sources = {},
        hours = {}, heat = newHeat(), options = HV.NewOptions(),
        classes = {}, levels = {}, bands = {}, guildCounts = {}, cap = cap,
        races = {}, bys = {}, trees = {}, treeInfo = {}, groupTop = {}, groupGuilds = {}, groupMembers = {},
        days = days, dayStarts = dayStarts, forever = NS.Compat.ForClient({ "forever" }),
    }
    local tally = {}
    function tally.Add(chunk)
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

--- The figures for `view` at `now`, in steps: `job.Step(budgetMs)` tallies the next sightings (nil: all of them)
--- and answers whether the walk is done; `job.Result()` answers the figures once it is.
--- @param view table
--- @param now number|nil
--- @return table { Step, Result }
function I.NewFigures(view, now)
    -- the walk reuses its rows: the tally keeps counters only, never a row (BW-PERF)
    local tally, walker = I.NewTally(view, now), NS.Store.Walker(nil, true)
    return {
        Step = function(budgetMs)
            local _, done = walker.Process(budgetMs, tally.Add)
            return done
        end,
        Result = tally.Result,
    }
end

-- ── the tiles ───────────────────────────────────────────────────────────────────────────────

local function thousands(n)
    local s = tostring(math.floor(n or 0))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""))
end
I.Thousands = thousands

-- What each tile counts, its hover: over the sightings the filters keep.
local TILE_TIP = {
    sightings   = { L["Sightings"], L["Every time you saw someone, as far as the filters keep it."] },
    players     = { L["Players"], L["How many different players you saw."] },
    guilds      = { L["Guilds"], L["How many different guilds those players were in."] },
    newThisWeek = { L["New this week"], L["Those of the players you first saw in the last 7 days."] },
    inspected   = { L["Inspected"], L["Those of the players you have inspected."] },
    grouped     = { L["Grouped with"], L["Those of the players you have been in a group with."] },
    hour        = { L["Busiest hour"], L["The hour of the day with the most sightings."] },
    mostSeen    = { L["Most seen"], L["The player you have seen the most times."] },
}

--- The eight tiles, in the mockup's order: { key, value, caption, tip } with the words on show.
--- @param r table a result
--- @return table[]
function I.Tiles(r)
    local t = r.tiles
    local hour, seen = t.hour, t.mostSeen
    return {
        { key = "sightings", value = thousands(t.sightings), caption = L["sightings"], tip = TILE_TIP.sightings },
        { key = "players", value = thousands(t.players), caption = L["players"], tip = TILE_TIP.players },
        { key = "guilds", value = thousands(t.guilds), caption = L["guilds"], tip = TILE_TIP.guilds },
        { key = "newThisWeek", value = thousands(t.newThisWeek), caption = L["new this week"], tip = TILE_TIP.newThisWeek },
        { key = "inspected", value = thousands(t.inspected), caption = L["inspected"], tip = TILE_TIP.inspected },
        { key = "grouped", value = thousands(t.grouped), caption = L["grouped with"], tip = TILE_TIP.grouped },
        { key = "hour", value = hour and L["%02d:00"]:format(hour.hour) or I.NONE, caption = L["busiest hour"],
            tip = hour and { I.HourLabel(hour.hour), NS.Tip.Fact(L["Sightings"], thousands(hour.n)) } or TILE_TIP.hour },
        { key = "mostSeen", value = seen and seen.name or I.NONE,
            caption = seen and L["most seen, %s×"]:format(thousands(seen.n)) or L["most seen"],
            tip = TILE_TIP.mostSeen, openKey = seen and seen.key, n = seen and seen.n },
    }
end

-- ── the sections ────────────────────────────────────────────────────────────────────────────

I.SECTIONS = { "class", "level", "source", "groupPlayers", "groupGuilds", "zone", "guild", "race", "tree", "days",
    "by" }
local SECTION_TITLE = {
    class = L["Players by class"], level = L["Players by level"], source = L["By source"],
    groupPlayers = L["Most grouped players (top 10)"], groupGuilds = L["Most grouped guilds (top 10)"],
    zone = L["Top zones"], guild = L["Top guilds (players seen)"], race = L["Players by race"],
    tree = L["Most played talent trees (inspected)"], days = L["New players per day (last 14 days)"],
    by = L["Sightings by your character"],
}
-- What a section says with nothing to draw.
local SECTION_EMPTY = {
    groupPlayers = L["Players you group with appear here."],
    groupGuilds = L["Guilds of the players you group with appear here."],
    tree = L["Players you inspect appear here."],
    days = L["No new players in the last 14 days."],
}

--- A section's heading.
--- @param section string one of I.SECTIONS
--- @return string
function I.SectionTitle(section)
    if section == "tree" and NS.Compat.ForClient({ "retail" }) then return L["Most played specs (inspected)"] end
    return SECTION_TITLE[section]
end

--- The line a section shows in place of its bars when it has none.
--- @param section string
--- @return string
function I.SectionEmpty(section) return SECTION_EMPTY[section] or L["Nothing to show."] end

-- A source's place in the palette, the same whatever its rank.
local SOURCE_SLOT = { target = 1, who = 2, inspect = 3, mouseover = 4, nameplate = 5, group = 7 }

-- A level band's place in the palette, by its low end: the cap first, then each ten under it.
local function levelSlot(lo, cap)
    if lo >= cap then return 1 end
    return 2 + math.floor((cap - 1) / 10) - math.floor(lo / 10)
end

local function classLabel(token)
    if token == "" then return L["Unknown"] end
    return NS.Compat.ClassName(token) or token
end

local function classColor(token)
    local cr, cg, cb = NS.Compat.ClassColor(token ~= "" and token or nil)
    return cr and { cr, cg, cb } or nil
end

local function orUnknown(k) return k == "" and L["Unknown"] or k end

local function largestFirst(a, b)
    if a.n ~= b.n then return a.n > b.n end
    if a.lower ~= b.lower then return a.lower < b.lower end
    return tostring(a.key) < tostring(b.key)
end

-- `counts` as { key, n, label, lower } in `order`, and the largest count.
local function ranked(counts, labelOf, order)
    local list, n, top = {}, 0, 0
    for k, c in pairs(counts) do
        local label = labelOf(k)
        n = n + 1
        list[n] = { key = k, n = c, label = label, lower = label:lower() }
        if c > top then top = c end
    end
    table.sort(list, order or largestFirst)
    return list, top
end

local function none() return nil end

-- A bar's hover: its label, in the bar's color where that says a class, and its figure under what it counts.
local function barTip(label, value, unit, color)
    return { color and NS.Tip.Tint(label, color) or label, NS.Tip.Fact(unit or L["Players"], value) }
end

-- Counts as bar rows: largest first (a tie: the label first), TOP_N at most, the largest filling the
-- track. `as` = { label = fn(key), value = fn(n), color = fn(key), slot = fn(key),
-- unit = what is counted (players), tip = fn(key, label, n), order, limit }, each optional.
local function toRows(counts, as)
    local valueOf, colorOf, slotOf = as.value or thousands, as.color or none, as.slot or none
    local list, top = ranked(counts, as.label or tostring, as.order)
    local rows = {}
    for i = 1, math.min(#list, as.limit or I.TOP_N) do
        local x = list[i]
        local value, color = valueOf(x.n), colorOf(x.key)
        rows[i] = { key = x.key, label = x.label, n = x.n, value = value, frac = x.n / top, color = color,
            slot = slotOf(x.key), tip = as.tip and as.tip(x.key, x.label, x.n) or barTip(x.label, value, as.unit, color) }
    end
    return rows
end

local ROWS = {}

function ROWS.class(r) return toRows(r.classes, { label = classLabel, color = classColor }) end

function ROWS.level(r)
    local bands = r.bands
    return toRows(r.levels, { slot = function(k) return levelSlot(bands[k], r.cap) end,
        order = function(a, b) return bands[a.key] > bands[b.key] end })
end

function ROWS.source(r)
    return toRows(r.sources, {
        unit = L["Sightings"],
        label = function(k) return NS.HistoryView.SOURCE_LABEL[k] or k end,
        slot = function(k) return SOURCE_SLOT[k] end,
        value = function(n) return ("%d%%"):format(math.floor(n * 100 / math.max(1, r.shown) + 0.5)) end,
    })
end

function ROWS.groupPlayers(r)
    local rows, top = {}, r.groupTop[1] and r.groupTop[1].n or 0
    for i, g in ipairs(r.groupTop) do
        rows[i] = { key = g.key, label = g.name, n = g.n, value = thousands(g.n), frac = g.n / top,
            color = classColor(g.class or ""), openKey = g.key,
            tip = { NS.Tip.Person(g.name, g.class), NS.Tip.Fact(L["Grouped with you"], NS.Shared.Times(g.n)),
                NS.Tip.Hint(L["Click to open their card on the History tab."]) } }
    end
    return rows
end

function ROWS.groupGuilds(r)
    return toRows(r.groupGuilds, { limit = I.GROUP_N, tip = function(k, label, n)
        return { label, NS.Tip.Fact(L["Players you grouped with"], tostring(r.groupMembers[k])),
            NS.Tip.Fact(L["Their groups with you, added up"], tostring(n)) }
    end })
end

function ROWS.zone(r) return toRows(r.zones, { unit = L["Sightings"] }) end

function ROWS.guild(r) return toRows(r.guildCounts, {}) end

function ROWS.race(r) return toRows(r.races, { label = orUnknown }) end

function ROWS.tree(r)
    local info = r.treeInfo
    return toRows(r.trees, {
        label = function(k)
            local x = info[k]
            return x.class and L["%s (%s)"]:format(x.name, classLabel(x.class)) or x.name
        end,
        color = function(k) return classColor(info[k].class or "") end,
    })
end

function ROWS.by(r)
    return toRows(r.bys, { label = NS.HistoryView.CharName, unit = L["Sightings"],
        color = function(k) return classColor(NS.Store.CharClass(k) or "") end })
end

function ROWS.days(r)
    local rows, top = {}, 0
    for _, n in ipairs(r.days) do top = math.max(top, n) end
    if top == 0 then return rows end
    for i, n in ipairs(r.days) do
        local label = date("%d-%b", r.dayStarts[i])
        rows[i] = { key = r.dayStarts[i], label = label, n = n, value = thousands(n), frac = n / top,
            tip = { label, NS.Tip.Fact(L["New players"], tostring(n)) } }
    end
    return rows
end

--- One section's bar rows (LibKa0s-Charts-1.0's renderBarSection shape, plus `key`, `n`, `slot`, the
--- palette place a level band or a source keeps whatever its rank, and `openKey`, the person a click
--- opens). `days` answers a row a day, oldest first. Empty for a section with nothing to draw.
--- @param r table a result
--- @param section string one of I.SECTIONS
--- @return table[]
function I.Rows(r, section)
    local rows = ROWS[section]
    return rows and rows(r) or {}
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
            rows[#rows + 1] = { section = I.SectionTitle(section), label = bar.label, value = bar.value }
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
