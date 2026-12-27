local _, NS = ...
-- modules/HistoryView.lua — NS.HistoryView, the model under the History tab's filter bar (BW-HIST,
-- spec §7): a VIEW (the grouping, the sort and the filters), each tab's live view and its saved one
-- with Loot History's Save / Reset / Clear, the gather that reads the players the view keeps, the
-- order and grouping of what it gathered, and the export table. Pure over NS.Store; it draws nothing
-- (modules/HistoryTab.lua draws). Kept apart from the tab so the Insights tab (BW-INS), whose figures
-- follow the same filter bar, reads the same views and the same matcher.
--
-- A VIEW is { groupBy, sort, desc, date, source, zone, class, level = {lo, hi}, guild, noGuild, by,
-- seen, info, rating, search }. `groupBy` is none, guild, zone, day or source; `sort` one of HV.SORTS; `date` all,
-- today, 7d or 30d; `source` a store source name; `class` a class token; `by` a "seen by" character
-- key; `search` free text matched (case folded, plain) against the player's name, the guild, the
-- zone and the sub-zone; `seen` how often the player was seen over their whole life in the store: a
-- least count (2, 5, 10, 20) or "once"; `info` "yes" for a player with an inspect, "no" for one without;
-- `rating` the least number of stars the player gave them (5 to 1) or "none" for someone not rated.
-- A nil filter is Any. The stock view is everyone, the last seen first.
-- A view saved while the tab still had Date, Time and Sub-zone columns opens on the column that took
-- each in (OLD_SORT), in the same direction; one grouped by player, which heads every row now that a
-- player is one row, opens ungrouped.
--
-- THE VIEWS PER TAB (Loot History's semantics, its docs/browser.md "Saved views"). Each tab ("history",
-- "insights") has a LIVE view, session-only, opened on its saved view or the stock one. **Save** keeps
-- the live view in `profile.savedViews[tab]`; **Reset** deletes the tab's saved view and puts the
-- stock view live; **Clear** puts the saved view (or the stock one when none is saved) live and keeps
-- the slot. Only a saved view outlives the session. Test mode is a preview: Save refuses and writes
-- nothing. None of the three touches another tab's view.
--
-- THE GATHER (HV.NewGather) walks every sighting through NS.Store.Walker, a step at a time, and keeps
-- ONE ROW A PLAYER: their newest sighting the view's filters pass, { t, key, zone, subzone, level, guild,
-- source, by, name, race, class, seen, info, rating, up, n }. `seen` is NS.Store.SeenCount's figure, `info` when
-- the player was inspected (nil: never), `n` how many of their sightings the filters pass. `up` is the
-- level-up mark: a known level above the person's previous sighting with a known level (read before the
-- filters, so a filter never hides the step that makes it). The gather also counts every sighting and
-- person it walked and collects what each filter can offer (the zones, classes, guilds, "seen by"
-- characters, sources and level bands present), so a filter's menu offers everything stored, not only
-- what the other filters left. A filter change is a new gather; a sort or grouping change re-orders the
-- rows in hand (HV.Order, HV.Items). The Insights tab counts every sighting: its tally
-- (modules/Insights.lua) runs its own walk through HV.Matcher and HV.Enrich, never this gather.
--
-- THE ORDER AND THE GROUPS RUN IN STEPS TOO (BW-VFY-M5). HV.NewOrder is a stable merge sort over the
-- rows' sort values read once each, and HV.NewItems builds the group heads and the items; both answer
-- a job whose Step(budgetMs) stops at the budget or HV.STEP_OPS operations, so a 150k history is
-- sorted and grouped over many frames, never in one. HV.Order and HV.Items are the same jobs run to
-- their end in one call, for the suites and small lists.
--
-- LOAD ORDER. After modules/Store.lua (NS.Store at call time) and before modules/HistoryTab.lua, which
-- reads it at call time. No file-scope dependency.

NS.HistoryView = NS.HistoryView or {}
local HV = NS.HistoryView
local L = NS.L

local DAY = 86400

-- The most operations (comparisons, moves, rows read) one step of HV.NewOrder or HV.NewItems makes,
-- whatever its time budget: the cap a step meets when the clock is coarse.
HV.STEP_OPS = 20000
-- How often, in operations, a step reads the clock.
local CLOCK_EVERY = 128

local function clock()
    return debugprofilestop and debugprofilestop() or os.clock() * 1000
end
--- The millisecond clock the steps read (debugprofilestop, os.clock without it).
HV.Clock = clock

-- Whether a step started at `start` with `budgetMs` (nil: no limit) and `ops` done must stop.
local function spent(start, budgetMs, ops)
    return budgetMs ~= nil and (ops >= HV.STEP_OPS or clock() - start >= budgetMs)
end

-- The same, reading the clock only every CLOCK_EVERY operations (the inner loops).
local function spentEvery(start, budgetMs, ops)
    return budgetMs ~= nil and (ops >= HV.STEP_OPS or (ops % CLOCK_EVERY == 0 and clock() - start >= budgetMs))
end

HV.TABS = { history = true, insights = true }
HV.GROUPS = { "none", "guild", "zone", "day", "source" }
HV.GROUP_LABEL = { none = L["None"], guild = L["Guild"], zone = L["Zone"], day = L["Day"],
    source = L["Source"] }
HV.DATES = { "all", "today", "7d", "30d" }
HV.DATE_LABEL = { all = L["Any time"], today = L["Today"], ["7d"] = L["Last 7 days"], ["30d"] = L["Last 30 days"] }
HV.SOURCES = { "who", "nameplate", "target", "mouseover", "group", "inspect" }
HV.SOURCE_LABEL = { who = L["/who"], nameplate = L["Nameplate"], target = L["Target"], mouseover = L["Mouseover"],
    group = L["Group"], inspect = L["Inspect"] }
-- What the seen, info and rating filters take, in menu order, and each value's words.
HV.SEEN = { "once", 2, 5, 10, 20 }
HV.SEEN_LABEL = { once = L["Once"] }
for _, n in ipairs(HV.SEEN) do
    if type(n) == "number" then HV.SEEN_LABEL[n] = L["%d+"]:format(n) end
end
HV.INFO = { "yes", "no" }
HV.INFO_LABEL = { yes = L["Inspected"], no = L["Not inspected"] }
HV.RATING = { 5, 4, 3, 2, 1, "none" }
HV.RATING_LABEL = { [5] = L["%d stars"]:format(5), none = L["Not rated"] }
for n = 1, 4 do HV.RATING_LABEL[n] = L["%d and up"]:format(n) end
-- The sortable columns; `when` is the sighting's time, `info` the inspect's.
HV.SORTS = { "when", "player", "level", "race", "class", "guild", "zone", "rating", "seen", "info",
    "source", "by" }
-- The columns whose first click puts the largest first: the most seen, the newest inspect, the most stars.
local DESC_FIRST = { seen = true, info = true, rating = true }
-- A saved sort whose column is gone, and the one that holds it now.
local OLD_SORT = { date = "when", time = "when", subzone = "zone" }
HV.FILTERS = { "date", "source", "zone", "class", "level", "guild", "noGuild", "by", "seen", "info",
    "rating", "search" }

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

--- The stock view: everyone, the last seen first, ungrouped.
--- @return table
function HV.Stock()
    return { groupBy = "none", sort = "when", desc = true, date = "all", search = "" }
end

-- A stored view made safe: an unknown grouping, sort or date reads as the stock one.
local function sane(v)
    local out, stock = copy(type(v) == "table" and v or {}), HV.Stock()
    if not HV.GROUP_LABEL[out.groupBy] then out.groupBy = stock.groupBy end
    out.sort = OLD_SORT[out.sort] or out.sort
    if not SORT_SET[out.sort] then out.sort, out.desc = stock.sort, stock.desc end
    out.desc = out.desc == true
    if not DATE_SET[out.date] then out.date = stock.date end
    if type(out.search) ~= "string" then out.search = "" end
    if type(out.level) ~= "table" or type(out.level[1]) ~= "number" or type(out.level[2]) ~= "number" then
        out.level = nil
    end
    if not HV.SEEN_LABEL[out.seen] then out.seen = nil end
    if not HV.INFO_LABEL[out.info] then out.info = nil end
    if not HV.RATING_LABEL[out.rating] then out.rating = nil end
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

-- HV.Set for `groupBy` and `sort`: answers whether the value was taken.
local function setOrder(tab, v, field, value, desc)
    if field == "groupBy" then
        if not HV.GROUP_LABEL[value] then return false end
        v.groupBy = value
    else
        if not SORT_SET[value] then return false end
        if desc == nil then
            if v.sort == value then desc = not v.desc else desc = DESC_FIRST[value] == true end
        end
        v.sort, v.desc = value, desc == true
    end
    bump(tab, "order")
    return true
end

-- A filter's value as the view keeps it, and whether it is one the field takes; `same` when a search
-- text is unchanged (nothing to do).
local function filterValue(v, field, value)
    if field == "date" then
        value = value or "all"
        return value, DATE_SET[value] ~= nil
    elseif field == "search" then
        value = type(value) == "string" and value or ""
        return value, true, value == v.search
    elseif value == false or value == nil then
        return nil, true
    elseif field == "seen" then
        return value, HV.SEEN_LABEL[value] ~= nil
    elseif field == "info" then
        return value, HV.INFO_LABEL[value] ~= nil
    elseif field == "rating" then
        return value, HV.RATING_LABEL[value] ~= nil
    end
    return value, true
end

--- Set one field of the tab's live view: a filter (HV.FILTERS, nil for Any), `groupBy`, `sort` (a
--- new column ascending, seen, info and rating descending, the same column turned round; `desc` given wins) or
--- `desc`. A guild and "no guild" replace each other. An unknown field or value changes nothing.
--- @param tab string
--- @param field string
--- @param value any
--- @param desc boolean|nil (sort only)
--- @return boolean
function HV.Set(tab, field, value, desc)
    local v = HV.View(tab)
    if field == "groupBy" or field == "sort" then return setOrder(tab, v, field, value, desc) end
    if not FILTER_SET[field] then return false end
    local ok, same
    value, ok, same = filterValue(v, field, value)
    if not ok then return false end
    if same then return true end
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

--- The earliest time the view's date filter keeps (0 for any time).
--- @param view table
--- @param now number
--- @return number
function HV.Cutoff(view, now)
    local d = view.date
    if d == "today" then return NS.Shared.DayStart(now) end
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

-- The lifetime count and the inspect.
local function knownOk(row, view)
    local want = view.seen
    if want == "once" then
        if (row.seen or 0) > 1 then return false end
    elseif want and (row.seen or 0) < want then
        return false
    end
    return view.info == nil or (view.info == "yes") == (row.info ~= nil)
end

-- The stars: at least `want`, or "none".
local function ratingOk(row, want)
    if not want then return true end
    if want == "none" then return row.rating == nil end
    return row.rating ~= nil and row.rating >= want
end

local function searchOk(row, needle)
    if needle == "" then return true end
    return contains(row.name, needle) or contains(row.guild, needle) or contains(row.zone, needle)
        or contains(row.subzone, needle)
end

--- A predicate over enriched sightings (HV.Enrich) for `view` at `now`: `accept(row)` answers whether the view's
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
        if not levelOk(row, view.level) or not guildOk(row, view) or not knownOk(row, view)
            or not ratingOk(row, view.rating) then
            return false
        end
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

-- Mark each sighting's level-up (`s.up`) in a walker chunk: the chunk holds whole people, each newest
-- first, so walking it backwards meets each person's sightings oldest first.
local function markUps(chunk)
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

-- The fields a sighting takes from its person's summary.
local function personFields(s, p)
    s.name = p and p.name or s.key:match("^[^%-]+") or s.key
    s.race, s.class = p and p.race, p and p.class
    -- `seen` is Store.SeenCount's figure, read off the person already in hand
    s.seen = p and p.seen or 0
    s.info = p and p.inspect and (p.inspect.t or 0) or nil
    s.rating = p and p.rating and NS.Store.RatingOf(p) or nil
end

--- Fill a walked sighting's person fields (name, race, class, seen, info, rating) and note what each filter can offer
--- into `opts` (HV.NewOptions). The Insights tab's tally enriches its sightings the same way.
--- @param s table
--- @param opts table
--- @param cap number the level cap
function HV.Enrich(s, opts, cap)
    personFields(s, NS.Store.Person(s.key))
    note(opts, "zone", s.zone)
    -- each label is made only for a value not yet noted (BW-PERF: a level band's pair was a new
    -- table per sighting, 150,000 a read)
    if s.class and not opts.class[s.class] then note(opts, "class", s.class, NS.Compat.ClassName(s.class) or s.class) end
    note(opts, "guild", s.guild)
    if s.by and not opts.by[s.by] then note(opts, "by", s.by, HV.CharName(s.by)) end
    note(opts, "source", s.source, HV.SOURCE_LABEL[s.source])
    if type(s.level) == "number" then
        local lo, hi = HV.Band(s.level, cap)
        local band = lo .. "-" .. hi
        if not opts.level[band] then note(opts, "level", band, { lo, hi }) end
    end
end

-- A row of its own for a kept sighting of a reused walk, made at its final size.
local function keepRow(s)
    return { t = s.t, key = s.key, zone = s.zone, subzone = s.subzone, level = s.level, guild = s.guild,
        source = s.source, by = s.by, name = s.name, race = s.race, class = s.class, seen = s.seen,
        info = s.info, rating = s.rating, up = s.up, n = 1 }
end

--- A gather of the players `view` keeps at `now`, one row each (THE GATHER): `job.Step(budgetMs)` walks
--- one step (nil: to the end) and answers whether it is done; `job.Result()` answers { rows, total,
--- people, players, sightings, options } once done (rows unordered: HV.Order them; `total` and `people`
--- count everything walked, `players` the rows and `sightings` the sightings the filters pass;
--- `options[dim]` maps each value present to its label).
--- @param view table
--- @param now number|nil
--- @return table
function HV.NewGather(view, now)
    local accept = HV.Matcher(view, now)
    -- the walk reuses its rows (BW-PERF): only a player's newest match is copied out of it
    local walker = NS.Store.Walker(nil, true)
    local rows, total, people, sightings = {}, 0, 0, 0
    local opts = HV.NewOptions()
    local done, cap = false, NS.Compat.MaxLevel()
    -- the person being walked and their row: a chunk holds whole people, each newest first
    local key, row
    local function take(chunk)
        markUps(chunk)
        for _, s in ipairs(chunk) do
            total = total + 1
            if s.key ~= key then key, row, people = s.key, nil, people + 1 end
            HV.Enrich(s, opts, cap)
            if accept(s) then
                sightings = sightings + 1
                if row then
                    row.n = row.n + 1
                else
                    row = keepRow(s)
                    rows[#rows + 1] = row
                end
            end
        end
    end
    local job = {}
    -- the walk and the work on its chunk share the step's budget (NS.Store's walker.Process, BW-PERF)
    function job.Step(budgetMs)
        if done then return true end
        local _, finished = walker.Process(budgetMs, take)
        done = finished
        return done
    end
    function job.Done() return done end
    function job.Result()
        if not done then return nil end
        return { rows = rows, total = total, people = people, players = #rows, sightings = sightings, options = opts }
    end
    return job
end

--- `key`'s row for `view` at `now`, as a gather makes it: their newest sighting the filters keep, with `n` how
--- many they keep. Nil for none. One person's sightings are read, so it is safe in a fight.
--- @param view table
--- @param key string
--- @param now number|nil
--- @return table|nil
function HV.PersonRow(view, key, now)
    local accept, opts, cap = HV.Matcher(view, now), HV.NewOptions(), NS.Compat.MaxLevel()
    local seen, row = {}, nil
    for s in NS.Store.Sightings(key) do
        s.key = key
        seen[#seen + 1] = s
    end
    markUps(seen)
    for _, s in ipairs(seen) do
        HV.Enrich(s, opts, cap)
        if accept(s) then
            if row then row.n = row.n + 1 else row = keepRow(s) end
        end
    end
    return row
end

-- The filters whose menu is fixed: the values in menu order, and their words.
local FIXED = { seen = { HV.SEEN, HV.SEEN_LABEL }, info = { HV.INFO, HV.INFO_LABEL },
    rating = { HV.RATING, HV.RATING_LABEL } }

--- The words of a value of a fixed filter (seen, info, rating), or nil for any other.
--- @param dim string
--- @param value any
--- @return string|nil
function HV.FixedLabel(dim, value)
    return FIXED[dim] and FIXED[dim][2][value] or nil
end

--- What a filter's menu offers from a gather's `options`: { value, label } in label order (level
--- bands in level order). The seen, info and rating filters offer the same whatever is stored.
--- @param options table a gather result's `options`
--- @param dim string zone, class, guild, by, source, level, seen, info or rating
--- @return table[]
function HV.Options(options, dim)
    local out = {}
    if FIXED[dim] then
        for i, value in ipairs(FIXED[dim][1]) do out[i] = { value = value, label = HV.FixedLabel(dim, value) } end
        return out
    end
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
    if col == "when" then return row.t end
    if col == "player" then return row.name and row.name:lower() end
    if col == "by" then return row.by and HV.CharName(row.by):lower() end
    if col == "source" then return row.source and HV.SOURCE_LABEL[row.source] end
    local v = row[col]
    if blank(v) then return nil end
    return type(v) == "string" and v:lower() or v
end

-- The run a merge sort starts from, sorted by insertion.
local RUN = 12

--- A stable merge sort of the positions 1..n under `less(i, j)`, in steps: `job.Step(budgetMs)` sorts
--- on until the budget or HV.STEP_OPS operations are spent (nil: to the end) and answers whether it is
--- done; `job.Result()` answers the positions in order once done.
--- @param n number
--- @param less function
--- @return table { Step, Result }
function HV.NewSort(n, less)
    local a, b = {}, {}
    local phase, pos = "fill", 1
    local width, lo, i, j, k, mid, hi = RUN, 1, nil, nil, nil, nil, nil
    local job = {}
    -- each phase answers the ops count and whether the step's budget ran out inside it
    local function fill(start, budgetMs, ops)
        while pos <= n do
            a[pos], pos, ops = pos, pos + 1, ops + 1
            if spentEvery(start, budgetMs, ops) then return ops, true end
        end
        phase, pos = "runs", 1
        return ops, false
    end
    local function insertionRun(last, ops)
        for x = pos + 1, last do
            local v, y = a[x], x - 1
            while y >= pos and less(v, a[y]) do
                a[y + 1], y, ops = a[y], y - 1, ops + 1
            end
            a[y + 1], ops = v, ops + 1
        end
        return ops
    end
    local function runs(start, budgetMs, ops)
        while pos <= n do
            local last = math.min(pos + RUN - 1, n)
            ops = insertionRun(last, ops)
            pos = last + 1
            if spent(start, budgetMs, ops) then return ops, true end
        end
        phase = "merge"
        return ops, false
    end
    local function nextPair()
        if lo > n then
            a, b, width, lo = b, a, width * 2, 1
        else
            mid, hi = math.min(lo + width - 1, n), math.min(lo + 2 * width - 1, n)
            i, j, k = lo, mid + 1, lo
        end
    end
    local function mergePair(start, budgetMs, ops)
        local src, dst, ci, cj, ck, cm, ch = a, b, i, j, k, mid, hi
        while ck <= ch do
            if ci <= cm and (cj > ch or not less(src[cj], src[ci])) then
                dst[ck], ci = src[ci], ci + 1
            else
                dst[ck], cj = src[cj], cj + 1
            end
            ck, ops = ck + 1, ops + 1
            if ck <= ch and spentEvery(start, budgetMs, ops) then
                i, j, k = ci, cj, ck
                return ops, true
            end
        end
        lo, k = ch + 1, nil
        return ops, false
    end
    function job.Step(budgetMs)
        local start, ops, out = clock(), 0, false
        if phase == "fill" then ops, out = fill(start, budgetMs, ops) end
        if out then return false end
        if phase == "runs" then ops, out = runs(start, budgetMs, ops) end
        if out then return false end
        while width < n do
            if not k then nextPair() end
            if k then
                ops, out = mergePair(start, budgetMs, ops)
                if out then return false end
            end
        end
        phase = "done"
        return true
    end
    function job.Result() return phase == "done" and a or nil end
    return job
end

--- The rows in the view's order (its column and direction; a blank last either way; ties newest
--- first, then by key), in steps: `job.Step(budgetMs)` answers whether it is done, `job.Result()` a
--- new list of the rows in order once done. The rows in hand are never moved, so they can stay on show
--- until the job lands. Each row's sort value is read once.
--- @param rows table
--- @param view table { sort, desc }
--- @return table { Step, Result }
function HV.NewOrder(rows, view)
    local col, desc, n = view.sort, view.desc == true, #rows
    local vals, pos, out, sorter, perm = {}, 1, {}, nil, nil
    -- Whether row x goes before row y: the column, a blank value last either way, ties newest first
    -- then key.
    local function less(x, y)
        local va, vb = vals[x], vals[y]
        if va ~= vb then
            if va == nil or vb == nil then return vb == nil end
            if desc then return va > vb end
            return va < vb
        end
        local a, b = rows[x], rows[y]
        if a.t ~= b.t then return (a.t or 0) > (b.t or 0) end
        return (a.key or "") < (b.key or "")
    end
    local done = false
    local job = {}
    function job.Step(budgetMs)
        if done then return true end
        local start, ops = clock(), 0
        while pos <= n and not sorter do
            vals[pos], pos, ops = sortValue(rows[pos], col), pos + 1, ops + 1
            if spentEvery(start, budgetMs, ops) then return false end
        end
        if not sorter then sorter, pos = HV.NewSort(n, less), 1 end
        if not perm then
            if not sorter.Step(budgetMs and math.max(0, budgetMs - (clock() - start))) then return false end
            perm = sorter.Result()
        end
        while pos <= n do
            out[pos], pos, ops = rows[perm[pos]], pos + 1, ops + 1
            if pos <= n and spentEvery(start, budgetMs, ops) then return false end
        end
        done = true
        return true
    end
    function job.Result() return done and out or nil end
    return job
end

--- Sort `rows` in place by the view's column and direction, in one call (HV.NewOrder run to its end).
--- @param rows table
--- @param view table
--- @return table rows
function HV.Order(rows, view)
    local job = HV.NewOrder(rows, view)
    job.Step(nil)
    local out = job.Result()
    for i = 1, #out do rows[i] = out[i] end
    return rows
end

local function day(t) return date("%d-%b-%Y", t) end

-- A row's group key and label under grouping `g`; nil key for the blank group.
local function groupOf(row, g)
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

--- 48210 -> "48,210".
--- @param n number|nil
--- @return string
function HV.Thousands(n)
    local s = tostring(math.floor(n or 0))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""))
end

--- Players, then sightings, as a group head and the footer count them: "3,683 players · 4,441 sightings".
--- @param players number
--- @param sightings number
--- @return string
function HV.CountText(players, sightings)
    return (players == 1 and L["1 player"] or L["%s players"]:format(HV.Thousands(players))) .. " · "
        .. (sightings == 1 and L["1 sighting"] or L["%s sightings"]:format(HV.Thousands(sightings)))
end

-- A row's group key and label under grouping `g`, as groupOf answers them. The day grouping keeps
-- them per quarter hour on `acc` (every UTC offset is a whole number of quarter hours, so a quarter
-- hour never straddles a local midnight): a day's rows format their date a few times, not once each.
local function groupOfCached(acc, r, g)
    if g ~= "day" then return groupOf(r, g) end
    local q = math.floor((r.t or 0) / 900)
    local hit = acc.days[q]
    if not hit then
        hit = { groupOf(r, g) }
        acc.days[q] = hit
    end
    return hit[1], hit[2]
end

-- One row into its group (made on its first row), adding up the group's sightings as it goes.
local function bucket(acc, r, g)
    local key, label = groupOfCached(acc, r, g)
    local grp
    if key then
        grp = acc.byKey[key]
        if not grp then
            grp = { key = key, label = label, sortLabel = label:lower(), rows = {}, n = 0 }
            acc.byKey[key] = grp
            acc.order[#acc.order + 1] = grp
        end
    else
        grp = acc.blank
        if not grp then
            grp = { key = "", label = GROUP_BLANK[g] or L["Unknown"], rows = {}, n = 0 }
            acc.blank = grp
        end
    end
    grp.rows[#grp.rows + 1] = r
    grp.n = grp.n + (r.n or 1)
end

-- Whether group `a` heads before group `b`: days newest first, the rest in label order.
local function groupLess(g, groups)
    if g == "day" then
        return function(x, y) return groups[x].key > groups[y].key end
    end
    return function(x, y)
        local a, b = groups[x], groups[y]
        if a.sortLabel ~= b.sortLabel then return a.sortLabel < b.sortLabel end
        return a.key < b.key
    end
end

--- The display items for ordered `rows` (one a player) under the view's grouping, in steps: `job.Step(budgetMs)`
--- answers whether it is done, `job.Result()` the items once done (see HV.Items).
--- @param rows table
--- @param view table
--- @param collapsed table|nil [groupKey] = true
--- @return table { Step, Result }
function HV.NewItems(rows, view, collapsed)
    local g = view.groupBy
    local grouped = g ~= nil and g ~= "none"
    local out, pos, done = {}, 1, false
    local acc = { byKey = {}, order = {}, blank = nil, days = {} }
    local phase = grouped and "bucket" or "emit"
    local sorter, groups, gi, ri = nil, nil, 1, 1
    local job = {}
    -- Emit the groups' heads and rows from (gi, ri) on; false when the step is spent first.
    local function emit(start, budgetMs, ops)
        while gi <= #groups do
            local grp = groups[gi]
            if ri == 1 then
                local shut = collapsed and collapsed[grp.key] == true
                out[#out + 1] = { kind = "group", key = grp.key, collapsed = shut,
                    label = grp.label .. " · " .. HV.CountText(#grp.rows, grp.n) }
                ops = ops + 1
                if shut then ri = #grp.rows + 1 end
            end
            while ri <= #grp.rows do
                out[#out + 1], ri, ops = { kind = "row", row = grp.rows[ri] }, ri + 1, ops + 1
                if spentEvery(start, budgetMs, ops) then return false end
            end
            gi, ri = gi + 1, 1
            if spent(start, budgetMs, ops) and gi <= #groups then return false end
        end
        return true
    end
    -- The ungrouped items: one per row, in order; false when the step is spent first.
    local function flat(start, budgetMs, ops)
        while pos <= #rows do
            out[pos], pos, ops = { kind = "row", row = rows[pos] }, pos + 1, ops + 1
            if pos <= #rows and spentEvery(start, budgetMs, ops) then return false end
        end
        return true
    end
    -- Bucket the rows into groups; false (and the ops spent) when the step is spent first.
    local function bucketAll(start, budgetMs, ops)
        while pos <= #rows do
            bucket(acc, rows[pos], g)
            pos, ops = pos + 1, ops + 1
            if pos <= #rows and spentEvery(start, budgetMs, ops) then return false, ops end
        end
        phase, sorter = "sort", HV.NewSort(#acc.order, groupLess(g, acc.order))
        return true, ops
    end
    -- Sort the groups by label; false when the step is spent first.
    local function sortGroups(start, budgetMs)
        if not sorter.Step(budgetMs and math.max(0, budgetMs - (clock() - start))) then return false end
        groups = {}
        for i, x in ipairs(sorter.Result()) do groups[i] = acc.order[x] end
        if acc.blank then groups[#groups + 1] = acc.blank end
        phase = "emit"
        return true
    end
    local function groupedStep(start, budgetMs, ops)
        local ok = true
        if phase == "bucket" then ok, ops = bucketAll(start, budgetMs, ops) end
        if not ok then return false end
        if phase == "sort" and not sortGroups(start, budgetMs) then return false end
        return emit(start, budgetMs, ops)
    end
    function job.Step(budgetMs)
        if done then return true end
        local start = clock()
        local finished
        if grouped then finished = groupedStep(start, budgetMs, 0) else finished = flat(start, budgetMs, 0) end
        if not finished then return false end
        done = true
        return true
    end
    function job.Result() return done and out or nil end
    return job
end

--- The display items for ordered `rows` under the view's grouping: `{ kind = "row", row }` and, when
--- grouped, `{ kind = "group", key, label, collapsed }` heads, the label ending in its players and their
--- sightings (a collapsed group's rows left out).
--- Groups in label order (days newest first), the blank group last; rows inside keep the sort. In one
--- call (HV.NewItems run to its end).
--- @param rows table
--- @param view table
--- @param collapsed table|nil [groupKey] = true
--- @return table
function HV.Items(rows, view, collapsed)
    local job = HV.NewItems(rows, view, collapsed)
    job.Step(nil)
    return job.Result()
end

-- ── the inspect ─────────────────────────────────────────────────────────────────────────────

-- Add to `out` one point with those of the parts given that there are: each { there, words, words after another }.
local function addPoint(out, ...)
    local parts = {}
    for i = 1, select("#", ...) do
        local part = (select(i, ...))
        if part[1] then parts[#parts + 1] = part[parts[1] and 3 or 2] end
    end
    if parts[1] then out[#out + 1] = NS.Tip.Point(table.concat(parts, ", ")) end
end

--- What is known of an inspected `person` and since when, as a tooltip's lines (NS.Tip): "Inspected: 26 Dec 2026", under
--- it "Gear, item level 62" and "Talents, PvP, statistics". Nil without an inspect.
--- @param person table|nil
--- @return table[]|nil
function HV.InfoLines(person)
    local ins = person and person.inspect
    if not ins then return nil end
    local out = { NS.Tip.Fact(L["Inspected"], ins.t and date("%d %b %Y", ins.t) or L["Unknown"]) }
    local ilvl = math.floor((ins.ilvl or 0) + 0.5)
    addPoint(out, { ins.items and next(ins.items) ~= nil, L["Gear"], L["Gear"] },
        { ins.ilvl, L["Item level %d"]:format(ilvl), L["item level %d"]:format(ilvl) })
    addPoint(out, { ins.trees or ins.talents, L["Talents"], L["Talents"] }, { ins.pvp, L["PvP"], L["PvP"] },
        { person.stats, L["Statistics"], L["statistics"] })
    return out
end

-- ── the export ───────────────────────────────────────────────────────────────────────────────

local function className(row) return row.class and (NS.Compat.ClassName(row.class) or row.class) or "" end

--- The height of a list row's stars.
HV.STAR = 12

--- The row cells by column key, plain text: the export's, and the tab's (`when` is the tab's alone, the
--- export keeping date and time apart).
HV.CELL = {
    when    = function(r) return date("%d %b %H:%M", r.t) end,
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
    rating  = function(r) return NS.Stars.Text(r.rating, HV.STAR) end,
    seen    = function(r) return L["%d×"]:format(r.seen or 0) end,
}

local EXPORT_COLUMNS = {
    { "date", L["Date"] }, { "time", L["Time"] }, { "player", L["Player"] }, { "level", L["Level"] },
    { "up", L["Level up"] }, { "race", L["Race"] }, { "class", L["Class"] }, { "guild", L["Guild"] },
    { "zone", L["Zone"] }, { "subzone", L["Sub-zone"] }, { "source", L["Source"] }, { "by", L["Seen by"] },
    { "rating", L["Rating"] }, { "seen", L["Seen"] }, { "info", L["Inspected"] },
}

local function isoDay(t) return date("%Y-%m-%d", t) end

-- The export's own way with a column: a date as year-month-day, so a spreadsheet sorts it, and a count or a
-- rating as a bare number.
local EXPORT_CELL = {
    date = function(r) return isoDay(r.t) end,
    up   = function(r) return r.up and L["yes"] or "" end,
    rating = function(r) return r.rating and tostring(r.rating) or "" end,
    seen = function(r) return tostring(r.seen or 0) end,
    info = function(r) return r.info and isoDay(r.info) or "" end,
}

--- An Export table (LibKa0s-Export-1.0's shape) over `rows`, as the list has them: one row a
--- player, at the sighting it shows, their stars, how often they were seen and the day of their inspect.
--- @param rows table
--- @param title string
--- @return table { title, columns, rows }
function HV.ExportTable(rows, title)
    local columns = {}
    for i, c in ipairs(EXPORT_COLUMNS) do
        columns[i] = { key = c[1], label = c[2], export = EXPORT_CELL[c[1]] or HV.CELL[c[1]] }
    end
    return { title = title, columns = columns, rows = rows }
end
