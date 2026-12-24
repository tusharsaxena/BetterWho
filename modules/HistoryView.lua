local _, NS = ...
-- modules/HistoryView.lua — NS.HistoryView, the model under the History tab's filter bar (BW-HIST,
-- spec §7): a VIEW (the grouping, the sort and the filters), each tab's live view and its saved one
-- with Loot History's Save / Reset / Clear, the gather that reads the sightings the view keeps, the
-- order and grouping of what it gathered, and the export table. Pure over NS.Store; it draws nothing
-- (modules/HistoryTab.lua draws). Kept apart from the tab so the Insights tab (BW-INS), whose figures
-- follow the same filter bar, reads the same views and the same matcher.
--
-- A VIEW is { groupBy, sort, desc, date, source, zone, class, level = {lo, hi}, guild, noGuild, by,
-- search }. `groupBy` is none, player, guild, zone, day or source; `sort` one of HV.SORTS; `date` all,
-- today, 7d or 30d; `source` a store source name; `class` a class token; `by` a "seen by" character
-- key; `search` free text matched (case folded, plain) against the player's name, the guild, the
-- zone and the sub-zone. A nil filter is Any. The stock view is every sighting, newest first.
--
-- THE VIEWS PER TAB (Loot History's semantics, its docs/browser.md "Saved views"). Each tab ("history",
-- "insights") has a LIVE view, session-only, opened on its saved view or the stock one. **Save** keeps
-- the live view in `profile.savedViews[tab]`; **Reset** deletes the tab's saved view and puts the
-- stock view live; **Clear** puts the saved view (or the stock one when none is saved) live and keeps
-- the slot. Only a saved view outlives the session. Test mode is a preview: Save refuses and writes
-- nothing. None of the three touches another tab's view.
--
-- THE GATHER (HV.NewGather) walks every sighting through NS.Store.Walker, a step at a time, and keeps
-- the ones the view's filters pass, each a row { t, key, zone, subzone, level, guild, source, by,
-- name, race, class, up }. `up` is the level-up mark: a known level above the person's previous
-- sighting with a known level (read before the filters, so a filter never hides the step that makes
-- it). The gather also counts every sighting and person it walked and collects what each filter can
-- offer (the zones, classes, guilds, "seen by" characters, sources and level bands present), so a
-- filter's menu offers everything stored, not only what the other filters left. A filter change is a
-- new gather; a sort or grouping change re-orders the rows in hand (HV.Order, HV.Items).
--
-- LOAD ORDER. After modules/Store.lua (NS.Store at call time) and before modules/HistoryTab.lua, which
-- reads it at call time. No file-scope dependency.

NS.HistoryView = NS.HistoryView or {}
local HV = NS.HistoryView
local L = NS.L

local DAY = 86400

HV.TABS = { history = true, insights = true }
HV.GROUPS = { "none", "player", "guild", "zone", "day", "source" }
HV.GROUP_LABEL = { none = L["None"], player = L["Player"], guild = L["Guild"], zone = L["Zone"], day = L["Day"],
    source = L["Source"] }
HV.DATES = { "all", "today", "7d", "30d" }
HV.DATE_LABEL = { all = L["Any time"], today = L["Today"], ["7d"] = L["Last 7 days"], ["30d"] = L["Last 30 days"] }
HV.SOURCES = { "who", "nameplate", "target", "mouseover", "group", "inspect" }
HV.SOURCE_LABEL = { who = L["/who"], nameplate = L["Nameplate"], target = L["Target"], mouseover = L["Mouseover"],
    group = L["Group"], inspect = L["Inspect"] }
-- The sortable columns; date and time both sort by when.
HV.SORTS = { "date", "time", "player", "level", "race", "class", "guild", "zone", "subzone", "source", "by" }
HV.FILTERS = { "date", "source", "zone", "class", "level", "guild", "noGuild", "by", "search" }

local SORT_SET, FILTER_SET, DATE_SET = {}, {}, {}
for _, k in ipairs(HV.SORTS) do SORT_SET[k] = true end
for _, k in ipairs(HV.FILTERS) do FILTER_SET[k] = true end
for _, k in ipairs(HV.DATES) do DATE_SET[k] = true end

local live = {}        -- [tab] = the live view
local versions = {}    -- [tab] = { filter = n, order = n }: one more on each change of that kind

-- ── views ────────────────────────────────────────────────────────────────────────────────────

local function copy(v)
    if type(v) ~= "table" then return v end
    local out = {}
    for k, x in pairs(v) do out[k] = copy(x) end
    return out
end

--- The stock view: every sighting, newest first, ungrouped.
--- @return table
function HV.Stock()
    return { groupBy = "none", sort = "date", desc = true, date = "all", search = "" }
end

-- A stored view made safe: an unknown grouping, sort or date reads as the stock one.
local function sane(v)
    local out, stock = copy(type(v) == "table" and v or {}), HV.Stock()
    if not HV.GROUP_LABEL[out.groupBy] then out.groupBy = stock.groupBy end
    if not SORT_SET[out.sort] then out.sort, out.desc = stock.sort, stock.desc end
    out.desc = out.desc == true
    if not DATE_SET[out.date] then out.date = stock.date end
    if type(out.search) ~= "string" then out.search = "" end
    if type(out.level) ~= "table" or type(out.level[1]) ~= "number" or type(out.level[2]) ~= "number" then
        out.level = nil
    end
    return out
end

local function profile() return NS.db and NS.db.profile end

local function slots(create)
    local p = profile()
    if not p then return nil end
    if create and type(p.savedViews) ~= "table" then p.savedViews = {} end
    return type(p.savedViews) == "table" and p.savedViews or nil
end

local function versionOf(tab)
    local v = versions[tab]
    if not v then
        v = { filter = 0, order = 0 }
        versions[tab] = v
    end
    return v
end

local function bump(tab, kind)
    local v = versionOf(tab)
    v[kind] = v[kind] + 1
    if kind == "filter" then v.order = v.order + 1 end
end

--- The tab's saved view (a copy), or nil.
--- @param tab string
--- @return table|nil
function HV.Saved(tab)
    local s = slots(false)
    return s and s[tab] and sane(s[tab]) or nil
end

--- The tab's live view (the table itself: read it, change it through HV.Set). Opened on the saved
--- view, else the stock one.
--- @param tab string
--- @return table
function HV.View(tab)
    local v = live[tab]
    if not v then
        v = HV.Saved(tab) or HV.Stock()
        live[tab] = v
    end
    return v
end

--- The tab's change counters: `filter` (a new gather is due) and `order` (a re-order is due; also
--- moved by every filter change).
--- @param tab string
--- @return table { filter, order }
function HV.Version(tab)
    local v = versionOf(tab)
    return { filter = v.filter, order = v.order }
end

local function put(tab, view)
    live[tab] = view
    bump(tab, "filter")
end

--- Set one field of the tab's live view: a filter (HV.FILTERS, nil for Any), `groupBy`, `sort` (a
--- new column ascending, the same column turned round; `desc` given wins) or `desc`. A guild and "no
--- guild" replace each other. An unknown field or value changes nothing.
--- @param tab string
--- @param field string
--- @param value any
--- @param desc boolean|nil (sort only)
--- @return boolean
function HV.Set(tab, field, value, desc)
    local v = HV.View(tab)
    if field == "groupBy" then
        if not HV.GROUP_LABEL[value] then return false end
        v.groupBy = value
        bump(tab, "order")
        return true
    elseif field == "sort" then
        if not SORT_SET[value] then return false end
        if desc == nil then desc = v.sort == value and not v.desc or false end
        v.sort, v.desc = value, desc == true
        bump(tab, "order")
        return true
    end
    if not FILTER_SET[field] then return false end
    if field == "date" then
        value = value or "all"
        if not DATE_SET[value] then return false end
    elseif field == "search" then
        value = type(value) == "string" and value or ""
        if value == v.search then return true end
    elseif value == false then
        value = nil
    end
    v[field] = copy(value)
    if field == "noGuild" and value then v.guild = nil end
    if field == "guild" and value then v.noGuild = nil end
    bump(tab, "filter")
    return true
end

--- Whether any filter narrows the tab's live view.
--- @param tab string
--- @return boolean
function HV.Filtered(tab)
    local v = HV.View(tab)
    for _, k in ipairs(HV.FILTERS) do
        local x = v[k]
        if k == "date" then
            if x ~= "all" then return true end
        elseif k == "search" then
            if x ~= "" then return true end
        elseif x ~= nil then
            return true
        end
    end
    return false
end

--- Save: the tab's live view becomes its saved view. Refused in test mode (a preview writes nothing).
--- @param tab string
--- @return boolean saved, string|nil why ("test")
function HV.Save(tab)
    if NS.IsTestMode and NS.IsTestMode() then return false, "test" end
    local s = slots(true)
    if not s then return false end
    s[tab] = copy(HV.View(tab))
    return true
end

--- Reset: delete the tab's saved view (dropping `savedViews` when its last slot empties) and put the
--- stock view live. In test mode nothing is deleted; the stock view still goes live.
--- @param tab string
function HV.Reset(tab)
    if not (NS.IsTestMode and NS.IsTestMode()) then
        local s, p = slots(false), profile()
        if s then
            s[tab] = nil
            if next(s) == nil and p then p.savedViews = nil end
        end
    end
    put(tab, HV.Stock())
end

--- Clear: the tab's filters, grouping and sort back to its saved view, or the stock view when it has
--- none. The saved slot is kept.
--- @param tab string
function HV.Clear(tab)
    put(tab, HV.Saved(tab) or HV.Stock())
end

--- Forget every live view (a profile change, the suites): each tab reopens on its saved view.
function HV.ForgetLive()
    for tab in pairs(live) do
        live[tab] = nil
        bump(tab, "filter")
    end
end

-- ── the matcher ──────────────────────────────────────────────────────────────────────────────

local function blank(x) return x == nil or x == "" end

local function dayStart(now)
    local d = date("*t", now)
    d.hour, d.min, d.sec = 0, 0, 0
    return time(d)
end

--- The earliest time the view's date filter keeps (0 for any time).
--- @param view table
--- @param now number
--- @return number
function HV.Cutoff(view, now)
    local d = view.date
    if d == "today" then return dayStart(now) end
    if d == "7d" then return now - 7 * DAY end
    if d == "30d" then return now - 30 * DAY end
    return 0
end

local function contains(hay, needle)
    return type(hay) == "string" and hay:lower():find(needle, 1, true) ~= nil
end

local function guildOk(row, view)
    if view.noGuild then return blank(row.guild) end
    return view.guild == nil or row.guild == view.guild
end

local function levelOk(row, band)
    if not band then return true end
    local lv = row.level
    return type(lv) == "number" and lv >= band[1] and lv <= band[2]
end

local function searchOk(row, needle)
    if needle == "" then return true end
    return contains(row.name, needle) or contains(row.guild, needle) or contains(row.zone, needle)
        or contains(row.subzone, needle)
end

--- A predicate over gathered rows for `view` at `now`: `accept(row)` answers whether the view's
--- filters keep it. The Insights tab (BW-INS) runs its figures through the same predicate.
--- @param view table
--- @param now number|nil
--- @return function
function HV.Matcher(view, now)
    local cutoff = HV.Cutoff(view, now or time())
    local needle = (view.search or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    return function(row)
        if (row.t or 0) < cutoff then return false end
        if view.source and row.source ~= view.source then return false end
        if view.zone and row.zone ~= view.zone then return false end
        if view.class and row.class ~= view.class then return false end
        if view.by and row.by ~= view.by then return false end
        if not levelOk(row, view.level) or not guildOk(row, view) then return false end
        return searchOk(row, needle)
    end
end

-- ── the gather ───────────────────────────────────────────────────────────────────────────────

--- The level band a level falls in: each ten (1-9, 10-19, ...) and the level cap on its own.
--- @param lv number
--- @param cap number|nil the level cap (asked of NS.Compat when nil)
--- @return number lo, number hi
function HV.Band(lv, cap)
    cap = cap or NS.Compat.MaxLevel()
    if lv >= cap then return cap, cap end
    local lo = math.max(1, lv - lv % 10)
    return lo, math.min(lo - lo % 10 + 9, cap - 1)
end

--- Mark each sighting's level-up (`s.up`) in a walker chunk: the chunk holds whole people, each
--- newest first, so walking it backwards meets each person's sightings oldest first. The Insights
--- tab's tally marks its chunks the same way.
--- @param chunk table
function HV.MarkUps(chunk)
    local key, prev
    for i = #chunk, 1, -1 do
        local s = chunk[i]
        if s.key ~= key then key, prev = s.key, nil end
        s.up = (s.level ~= nil and prev ~= nil and s.level > prev) or nil
        if s.level then prev = s.level end
    end
end

local function note(opts, dim, value, label)
    if blank(value) then return end
    local set = opts[dim]
    if not set[value] then set[value] = label or value end
end

--- Fresh option sets for HV.Enrich: { zone, class, guild, by, source, level }.
--- @return table
function HV.NewOptions()
    return { zone = {}, class = {}, guild = {}, by = {}, source = {}, level = {} }
end

--- Fill a walked sighting's person fields (name, race, class) and note what each filter can offer
--- into `opts` (HV.NewOptions). The Insights tab's tally enriches its sightings the same way.
--- @param s table
--- @param opts table
--- @param cap number the level cap
function HV.Enrich(s, opts, cap)
    local p = NS.Store.Person(s.key)
    s.name = p and p.name or s.key:match("^[^%-]+") or s.key
    s.race, s.class = p and p.race, p and p.class
    note(opts, "zone", s.zone)
    note(opts, "class", s.class, NS.Compat.ClassName(s.class) or s.class)
    note(opts, "guild", s.guild)
    note(opts, "by", s.by, HV.CharName(s.by))
    note(opts, "source", s.source, HV.SOURCE_LABEL[s.source])
    if type(s.level) == "number" then
        local lo, hi = HV.Band(s.level, cap)
        note(opts, "level", lo .. "-" .. hi, { lo, hi })
    end
end

--- A gather of the sightings `view` keeps at `now`: `job.Step(budgetMs)` walks one step (nil: to the
--- end) and answers whether it is done; `job.Result()` answers { rows, total, people, players,
--- options } once done (rows unordered: HV.Order them; `total` and `people` count everything walked,
--- `players` the people among the rows; `options[dim]` maps each value present to its label).
--- @param view table
--- @param now number|nil
--- @return table
function HV.NewGather(view, now)
    local accept = HV.Matcher(view, now)
    local walker = NS.Store.Walker(nil)
    local rows, seen, kept = {}, {}, {}
    local total, people, players = 0, 0, 0
    local opts = HV.NewOptions()
    local done, cap = false, NS.Compat.MaxLevel()
    local job = {}
    function job.Step(budgetMs)
        if done then return true end
        local chunk, finished = walker.Step(budgetMs)
        HV.MarkUps(chunk)
        for _, s in ipairs(chunk) do
            total = total + 1
            if not seen[s.key] then seen[s.key], people = true, people + 1 end
            HV.Enrich(s, opts, cap)
            if accept(s) then
                rows[#rows + 1] = s
                if not kept[s.key] then kept[s.key], players = true, players + 1 end
            end
        end
        done = finished
        return done
    end
    function job.Done() return done end
    function job.Result()
        if not done then return nil end
        return { rows = rows, total = total, people = people, players = players, options = opts }
    end
    return job
end

--- What a filter's menu offers from a gather's `options`: { value, label } in label order (level
--- bands in level order).
--- @param options table a gather result's `options`
--- @param dim string zone, class, guild, by, source or level
--- @return table[]
function HV.Options(options, dim)
    local out = {}
    for value, label in pairs(options and options[dim] or {}) do
        if dim == "level" then
            out[#out + 1] = { value = label, label = label[1] == label[2] and tostring(label[1]) or value,
                order = label[1] }
        else
            out[#out + 1] = { value = value, label = label }
        end
    end
    if dim == "level" then
        table.sort(out, function(a, b) return a.order < b.order end)
    else
        table.sort(out, function(a, b) return a.label:lower() < b.label:lower() end)
    end
    return out
end

-- ── the order and the groups ─────────────────────────────────────────────────────────────────

--- A "seen by" character key shown as its name (the realm left off).
--- @param by string|nil
--- @return string
function HV.CharName(by)
    if type(by) ~= "string" then return "" end
    return by:match("^[^%-]+") or by
end

local function sortValue(row, col)
    if col == "date" or col == "time" then return row.t end
    if col == "player" then return row.name and row.name:lower() end
    if col == "by" then return row.by and HV.CharName(row.by):lower() end
    if col == "source" then return row.source and HV.SOURCE_LABEL[row.source] end
    local v = row[col]
    if blank(v) then return nil end
    return type(v) == "string" and v:lower() or v
end

-- Whether `a` goes before `b`: the column, a blank value last either way, ties newest first then key.
local function before(a, b, col, desc)
    local va, vb = sortValue(a, col), sortValue(b, col)
    if va ~= vb then
        if va == nil or vb == nil then return vb == nil end
        if desc then return va > vb end
        return va < vb
    end
    if a.t ~= b.t then return (a.t or 0) > (b.t or 0) end
    return (a.key or "") < (b.key or "")
end

--- Sort `rows` in place by the view's column and direction.
--- @param rows table
--- @param view table
--- @return table rows
function HV.Order(rows, view)
    local col, desc = view.sort, view.desc
    table.sort(rows, function(a, b) return before(a, b, col, desc) end)
    return rows
end

local function day(t) return date("%d-%b-%Y", t) end

-- A row's group key and label under grouping `g`; nil key for the blank group.
local function groupOf(row, g)
    if g == "player" then return row.key, row.name end
    if g == "day" then return date("%Y-%m-%d", row.t), day(row.t) end
    if g == "source" then
        if not row.source then return nil end
        return row.source, HV.SOURCE_LABEL[row.source] or row.source
    end
    local v = row[g]
    if blank(v) then return nil end
    return v, v
end

local GROUP_BLANK = { guild = L["No guild"], zone = L["Unknown zone"], source = L["Unknown source"] }

local function count(n, one, many) return n == 1 and one or many:format(n) end

--- A group head's summary: "Name · 6 sightings · first 4 months ago · 41 to 60" for a player (first
--- seen and the level span from their summary), "Label · N sightings · M players" otherwise.
--- @param g string the grouping
--- @param key string|nil the group's key
--- @param label string
--- @param list table the group's rows
--- @param now number
--- @return string
function HV.GroupLabel(g, key, label, list, now)
    local parts = { label, count(#list, L["1 sighting"], L["%d sightings"]) }
    if g == "player" then
        local p = NS.Store.Person(key)
        local first = p and p.firstSeen
        if not first then
            for _, r in ipairs(list) do first = math.min(first or r.t, r.t) end
        end
        local age = NS.CardData.Age(first, now)
        if age then parts[#parts + 1] = L["first %s"]:format(age) end
        local lo, hi = p and p.firstLevel, p and p.level
        if lo and hi and lo ~= hi then parts[#parts + 1] = L["%d to %d"]:format(lo, hi) end
    else
        local keys, n = {}, 0
        for _, r in ipairs(list) do
            if not keys[r.key] then keys[r.key], n = true, n + 1 end
        end
        parts[#parts + 1] = count(n, L["1 player"], L["%d players"])
    end
    return table.concat(parts, " · ")
end

local function groupHeads(rows, g, collapsed, now)
    local byKey, order, blanks = {}, {}, {}
    for _, r in ipairs(rows) do
        local key, label = groupOf(r, g)
        if key then
            local grp = byKey[key]
            if not grp then
                grp = { key = key, label = label, rows = {} }
                byKey[key] = grp
                order[#order + 1] = grp
            end
            grp.rows[#grp.rows + 1] = r
        else
            blanks[#blanks + 1] = r
        end
    end
    if g == "day" then
        table.sort(order, function(a, b) return a.key > b.key end)
    else
        table.sort(order, function(a, b)
            local la, lb = a.label:lower(), b.label:lower()
            if la ~= lb then return la < lb end
            return a.key < b.key
        end)
    end
    if #blanks > 0 then order[#order + 1] = { key = "", label = GROUP_BLANK[g] or L["Unknown"], rows = blanks } end
    local out = {}
    for _, grp in ipairs(order) do
        local shut = collapsed and collapsed[grp.key] == true
        out[#out + 1] = { kind = "group", key = grp.key, collapsed = shut,
            label = HV.GroupLabel(g, grp.key ~= "" and grp.key or nil, grp.label, grp.rows, now) }
        if not shut then
            for _, r in ipairs(grp.rows) do out[#out + 1] = { kind = "row", row = r } end
        end
    end
    return out
end

--- The display items for ordered `rows` under the view's grouping: `{ kind = "row", row }` and, when
--- grouped, `{ kind = "group", key, label, collapsed }` heads (a collapsed group's rows left out).
--- Groups in label order (days newest first), the blank group last; rows inside keep the sort.
--- @param rows table
--- @param view table
--- @param collapsed table|nil [groupKey] = true
--- @param now number|nil
--- @return table
function HV.Items(rows, view, collapsed, now)
    local g = view.groupBy
    if g and g ~= "none" then return groupHeads(rows, g, collapsed, now or time()) end
    local items = {}
    for i, r in ipairs(rows) do items[i] = { kind = "row", row = r } end
    return items
end

-- ── the export ───────────────────────────────────────────────────────────────────────────────

local function className(row) return row.class and (NS.Compat.ClassName(row.class) or row.class) or "" end

--- The row cells the tab and the export share, by column key.
HV.CELL = {
    date    = function(r) return day(r.t) end,
    time    = function(r) return date("%H:%M", r.t) end,
    player  = function(r) return r.name or "" end,
    level   = function(r) return r.level and tostring(r.level) or "" end,
    race    = function(r) return r.race or "" end,
    class   = className,
    guild   = function(r) return r.guild or "" end,
    zone    = function(r) return r.zone or "" end,
    subzone = function(r) return r.subzone or "" end,
    source  = function(r) return r.source and HV.SOURCE_LABEL[r.source] or "" end,
    by      = function(r) return HV.CharName(r.by) end,
}

local EXPORT_COLUMNS = {
    { "date", L["Date"] }, { "time", L["Time"] }, { "player", L["Player"] }, { "level", L["Level"] },
    { "up", L["Level up"] }, { "race", L["Race"] }, { "class", L["Class"] }, { "guild", L["Guild"] },
    { "zone", L["Zone"] }, { "subzone", L["Sub-zone"] }, { "source", L["Source"] }, { "by", L["Seen by"] },
}

--- An Export table (LibKa0s-Export-1.0's shape) over `rows`: one row a sighting, the date as
--- year-month-day so a spreadsheet sorts it.
--- @param rows table
--- @param title string
--- @return table { title, columns, rows }
function HV.ExportTable(rows, title)
    local columns = {}
    for i, c in ipairs(EXPORT_COLUMNS) do
        local key = c[1]
        local fn = HV.CELL[key]
        if key == "date" then fn = function(r) return date("%Y-%m-%d", r.t) end end
        if key == "up" then fn = function(r) return r.up and L["yes"] or "" end end
        columns[i] = { key = key, label = c[2], export = fn }
    end
    return { title = title, columns = columns, rows = rows }
end
