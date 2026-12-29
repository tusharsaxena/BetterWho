local _, NS = ...
-- modules/Guilds.lua — NS.Guilds, the Guilds tab's model (BW-GUILDS, spec §8; approved in
-- inputs/mockups/guilds-saved.html), pure over the store: the tally of every guild seen, the guild list
-- (Guild, Seen, the level-cap count, Active 7 d, Grouped, Usual zone, Last seen), one guild's detail (members seen, first
-- seen, class mix, level spread, usual zones, online-most hours, joined and left in the last 30 days,
-- the members list), the "left" rule, the No guild recruiting view's rows and filters, and its two
-- actions, Whisper and Guild invite. modules/GuildsTab.lua draws it.
--
-- THE TALLY walks the person summaries (NS.Store.PeopleWalker), in steps through G.NewWalk or in one
-- call through G.Compute. Per guild it keeps the members' keys (a person is in the guild their newest
-- known guild says; "" is No guild; a person whose guild was never read is in no list), the guild's
-- first seen (the earliest entry naming it in anyone's guild history), and who joined and who left in
-- the last JOINED_DAYS days. Counts are read at view time from the members' live summaries, so the
-- Seen window and a note or contacted mark added since need no new tally.
--
-- THE "LEFT" RULE (spec §8): a person left a guild when they were last seen in it and later seen in
-- another guild or in none. An unread guild is never a change (the store keeps the last known one), and
-- someone seen back in the guild has not left it. G.LeftAt answers when: the first sighting after their
-- last one in it.
--
-- JOINED (builder's call): a member whose newest guild entry follows a different known one inside the
-- last JOINED_DAYS days. A person first seen already in the guild is not counted: when they joined is
-- not known.
--
-- GROUPED is how many of the members counted in Seen you have grouped with, and the USUAL ZONE the one most
-- of them were last seen in (a tie: the name first in order). Both are read from the person summaries the
-- list's walk already reads, never from the sightings, so the detail's zones, sampled from sightings, can
-- name another.
--
-- THE DETAIL'S ZONES AND HOURS (builder's call): read from each member's newest SAMPLE sightings taken
-- while in the guild, DETAIL_CAP sightings at most in all, so a large guild costs a bounded read. The
-- usual zones are the three most seen there (a member's last zone when no sighting names the guild);
-- the online-most hours are the busiest three-hour window of the day, with "weekends" when Saturday and
-- Sunday hold more than WEEKEND_SHARE of them.
--
-- IN STEPS (BW-PERF, BetterWho#2). The guild list (G.NewList), the recruiting view (G.NewRecruits) and a
-- guild's detail (G.NewDetail) are jobs: `job.Step(budgetMs)` reads on until the budget is spent (nil: to
-- the end) and answers whether the job is done, `job.Result()` answers the rows once it is. Each sorts in
-- steps too (NS.HistoryView.NewSort, a stable merge sort), so at 30,000 people no frame reads a whole view.
-- G.List, G.Recruits and G.Detail are the same jobs run to their end in one call (the suites, the export).
--
-- THE RECRUITING VIEW is No guild's members: filtered by a level band, a set of classes, seen within N
-- days, the contacted mark (hidden unless shown) and a name search, most recently seen first. Whisper
-- opens the chat box with the recruit message (`profile.recruit.message`, `{name}` substituted) typed
-- in and NEVER sends it (NS.Compat.OpenWhisper); Guild invite runs only when the player's rank may
-- invite (NS.Compat.CanGuildInvite). Either marks the person contacted with the date
-- (NS.Store.MarkContacted).
--
-- LOAD ORDER. Conventional: everything it reads (modules/Store.lua, modules/CardData.lua,
-- modules/Insights.lua) is reached at call time.

NS.Guilds = NS.Guilds or {}
local G = NS.Guilds
local L = NS.L

local DAY = 86400
G.NO_GUILD = ""
G.ACTIVE_DAYS = 7
G.JOINED_DAYS = 30
G.SAMPLE = 10
G.DETAIL_CAP = 3000
G.WEEKEND_SHARE = 0.4
G.TOP_ZONES = 3

local function blank(v) return v == nil or v == "" end
local function lower(s) return tostring(s or ""):lower() end

-- ── the "left" rule ─────────────────────────────────────────────────────────────────────────

--- When `p` left `guild`: the time of the first entry after their last one in it, when their current
--- guild is known and another (or none). Nil while they are in it, were never seen in it, or their
--- guild was never read.
--- @param p table a person summary
--- @param guild string
--- @return number|nil
function G.LeftAt(p, guild)
    if type(p) ~= "table" or p.guild == nil or p.guild == guild or blank(guild) then return nil end
    local hist = p.guilds or {}
    for i = #hist, 1, -1 do
        if hist[i][2] == guild then
            local after = hist[i + 1]
            return after and after[1] or nil
        end
    end
    return nil
end

--- The guild `p` was last in before their current one (none counted as a guild too), and when they left
--- it; nil when they were never seen in another guild.
--- @param p table
--- @return string|nil name, number|nil leftAt
function G.LastGuild(p)
    if type(p) ~= "table" or p.guild == nil then return nil end
    local hist = p.guilds or {}
    for i = #hist, 1, -1 do
        local name = hist[i][2]
        if not blank(name) and name ~= p.guild then return name, G.LeftAt(p, name) end
    end
    return nil
end

--- The recruiting view's Last guild cell: "Hordemar (left 3 d ago)", or "never guilded".
--- @param name string|nil
--- @param leftAt number|nil
--- @param now number|nil
--- @return string
function G.LastGuildText(name, leftAt, now)
    if blank(name) then return L["never guilded"] end
    if not leftAt then return name end
    return L["%s (left %s ago)"]:format(name, NS.CardData.Span((now or time()) - leftAt))
end

-- ── the tally ───────────────────────────────────────────────────────────────────────────────

local function entry(acc, name)
    local g = acc.guilds[name]
    if not g then
        g = { name = name, members = {}, joined = 0, left = 0 }
        acc.guilds[name] = g
    end
    return g
end

-- Whether history entry `i` is the person joining their current guild inside the window: the last
-- entry, the current guild, after an entry for another guild.
local function joinedNow(acc, p, hist, i)
    local e = hist[i]
    if i ~= #hist or i <= 1 or e[2] ~= p.guild then return false end
    return hist[i - 1][2] ~= p.guild and e[1] >= acc.since
end

-- First seen per guild, the joined count of the current guild and the left count of every guild the
-- person moved out of inside the window.
local function history(acc, p)
    local hist, gone = p.guilds or {}, {}
    for i, e in ipairs(hist) do
        local g = entry(acc, e[2])
        if not g.first or e[1] < g.first then g.first = e[1] end
        if e[2] ~= p.guild and not blank(e[2]) then gone[e[2]] = true end
        if joinedNow(acc, p, hist, i) then g.joined = g.joined + 1 end
    end
    for name in pairs(gone) do
        local at = G.LeftAt(p, name)
        if at and at >= acc.since then
            local g = entry(acc, name)
            g.left = g.left + 1
        end
    end
end

--- A tally of the people at `now`: `tally.Add(key, person)` takes one person, `tally.Result()`
--- answers { now, players, guilds = { [name] = { name, first, joined, left, members = {key} } } }.
--- @param now number|nil
--- @return table
function G.NewTally(now)
    now = now or time()
    local acc = { now = now, since = now - G.JOINED_DAYS * DAY, players = 0, guilds = {} }
    local tally = {}
    function tally.Add(key, p)
        if p.guild == nil then return end
        acc.players = acc.players + 1
        local g = entry(acc, p.guild)
        g.members[#g.members + 1] = key
        history(acc, p)
    end
    function tally.Result() return { now = acc.now, players = acc.players, guilds = acc.guilds } end
    return tally
end

--- The tally at `now`, in steps: `job.Step(budgetMs)` takes the next people (nil: everyone) and answers whether
--- the walk is done; `job.Result()` answers the tally once it is.
--- @param now number|nil
--- @return table { Step, Result }
function G.NewWalk(now)
    local tally, walker = G.NewTally(now), NS.Store.PeopleWalker()
    return { Step = function(budgetMs) return walker.Step(budgetMs, tally.Add) end, Result = tally.Result }
end

--- The tally at `now`, in one call (every person walked at once).
--- @param now number|nil
--- @return table
function G.Compute(now)
    local job = G.NewWalk(now)
    job.Step(nil)
    return job.Result()
end

-- ── the list ────────────────────────────────────────────────────────────────────────────────

local function cutoffOf(now, within)
    return type(within) == "number" and within > 0 and now - within * DAY or nil
end

-- One guild's row, its counts still to come (countMember).
local function newRow(g)
    local row = { guild = g.name, noGuild = g.name == G.NO_GUILD, first = g.first, joined = g.joined,
        left = g.left, seen = 0, max = 0, active = 0, grouped = 0 }
    row.name = row.noGuild and L["No guild"] or g.name
    row.lower = lower(row.name)
    return row
end

-- Whether `p` is counted for `guild` where they stand: still in it and seen since `cutoff` (the same test the
-- detail's walk makes). Nil for someone forgotten since the tally.
local function isCounted(p, guild, cutoff)
    return p and p.guild == guild and (not cutoff or (p.lastSeen or 0) >= cutoff)
end

-- One member counted on `row`, when they are (isCounted). Their last zone goes into `zones` (usualZone).
local function countMember(row, p, cutoff, cap, activeSince, zones)
    if not isCounted(p, row.guild, cutoff) then return end
    local last = p.lastSeen
    row.seen = row.seen + 1
    if p.level == cap then row.max = row.max + 1 end
    if (last or 0) >= activeSince then row.active = row.active + 1 end
    if last and (not row.last or last > row.last) then row.last = last end
    if p.groups and #p.groups > 0 then row.grouped = row.grouped + 1 end
    if not blank(p.lastZone) then zones[p.lastZone] = (zones[p.lastZone] or 0) + 1 end
end

-- Put the zone `zones` counts most on `row` (a tie: the name first in order) and empty `zones` for the
-- next guild.
local function usualZone(row, zones)
    local best, most
    for zone, n in pairs(zones) do
        if not most or n > most or (n == most and zone < best) then best, most = zone, n end
        zones[zone] = nil
    end
    row.zone, row.zoneLower = best, best and lower(best)
end

local function clock()
    return debugprofilestop and debugprofilestop() or os.clock() * 1000
end

G.SORTS = { name = true, seen = true, max = true, active = true, grouped = true, zone = true, last = true }

-- Two rows by their usual zone, a guild with none last whichever way it runs.
local function beforeZone(a, b, desc)
    local va, vb = a.zoneLower, b.zoneLower
    if va == vb then return a.lower < b.lower end
    if not (va and vb) then return va ~= nil end
    if desc then return va > vb end
    return va < vb
end

local function before(a, b, col, desc)
    if col == "zone" then return beforeZone(a, b, desc) end
    local va, vb
    if col == "name" then va, vb = a.lower, b.lower else va, vb = a[col] or -1, b[col] or -1 end
    if va ~= vb then
        if desc then return va > vb end
        return va < vb
    end
    return a.lower < b.lower
end

--- `rows` (G.List's) in the order of the column `col`, No guild on top: a new table.
--- @param rows table
--- @param col string|nil one of G.SORTS (anything else: the most seen first)
--- @param desc boolean|nil
--- @return table
function G.SortList(rows, col, desc)
    if not G.SORTS[col] then col, desc = "seen", true end
    local out, none = {}, nil
    for _, row in ipairs(rows) do
        if row.noGuild then none = row else out[#out + 1] = row end
    end
    table.sort(out, function(a, b) return before(a, b, col, desc == true) end)
    table.insert(out, 1, none or newRow({ name = G.NO_GUILD, members = {}, joined = 0, left = 0 }))
    return out
end

--- The guild list: No guild on top (always, the recruiting view's way in), then every guild with a
--- member seen inside the window, filtered by name and sorted. `opts` = { now, within (days, nil: any
--- time), text, sort (name|seen|max|active|grouped|zone|last; default seen, most first), desc }. Each row is
--- { guild (the stored name, "" for No guild), name (shown), noGuild, seen, max, active, grouped, zone
--- (nil for none), last, first, joined, left }.
--- @param result table G.Compute's
--- @param opts table|nil
--- @return table rows
function G.List(result, opts)
    local job = G.NewList(result, opts)
    job.Step(nil)
    return job.Result()
end

--- G.List in steps (BW-PERF: every member of every guild read in one frame was 30 ms at 30,000
--- people): `job.Step(budgetMs)` counts the next members (nil: to the end) and answers whether the
--- list is done; `job.Result()` answers G.List's rows once done. The guild names are read when the
--- job is made; each member is read live as the step reaches them. `job.size` is how many it reads at most, as
--- on the two jobs below.
--- @param result table G.Compute's
--- @param opts table|nil
--- @return table { Step, Result, size }
function G.NewList(result, opts)
    opts = opts or {}
    local now, cap = opts.now or result.now or time(), NS.Compat.MaxLevel()
    local cutoff = cutoffOf(now, opts.within)
    local activeSince = now - G.ACTIVE_DAYS * DAY
    local text = not blank(opts.text) and lower(opts.text) or nil
    local guilds, names = result.guilds or {}, {}
    for name in pairs(guilds) do
        if name == G.NO_GUILD or not text or lower(name):find(text, 1, true) then names[#names + 1] = name end
    end
    local Person = NS.Store.Person
    local gi, mi, row, rows, done = 1, 1, nil, {}, false
    local zones = {}   -- the zones of the guild being counted
    local job = { size = result.players }
    function job.Step(budgetMs)
        if done then return true end
        local start, ops = clock(), 0
        while gi <= #names do
            local g = guilds[names[gi]]
            row = row or newRow(g)
            local members = g.members or {}
            while mi <= #members do
                countMember(row, Person(members[mi]), cutoff, cap, activeSince, zones)
                mi, ops = mi + 1, ops + 1
                if budgetMs and ops % 128 == 0 and clock() - start >= budgetMs then return false end
            end
            usualZone(row, zones)
            if row.noGuild or row.seen > 0 then rows[#rows + 1] = row end
            gi, mi, row = gi + 1, 1, nil
        end
        rows = G.SortList(rows, opts.sort, opts.desc)
        done = true
        return true
    end
    function job.Result() return done and rows or nil end
    return job
end

local function plural(n, one, many) return (n == 1 and one or many):format(n) end

--- The list's footer: "612 guilds · 9140 players" (the guilds listed, and everyone counted in them,
--- No guild included).
--- @param rows table G.List's
--- @return string
function G.ListFooter(rows)
    local guilds, players = 0, 0
    for _, r in ipairs(rows or {}) do
        if not r.noGuild then guilds = guilds + 1 end
        players = players + (r.seen or 0)
    end
    return L["%s · %s"]:format(plural(guilds, L["%d guild"], L["%d guilds"]),
        plural(players, L["%d player"], L["%d players"]))
end

-- ── the detail ──────────────────────────────────────────────────────────────────────────────

local function memberRow(m)
    local p = m.p
    local name = p.name or m.key
    return { key = m.key, name = name, lname = lower(name), level = p.level, class = p.class, last = p.lastSeen,
        zone = p.lastZone }
end

local function byLast(a, b)
    if (a.last or 0) ~= (b.last or 0) then return (a.last or 0) > (b.last or 0) end
    return a.lname < b.lname
end

-- Whether a step's budget (nil: none) is spent, reading the clock every 64 operations.
local function over(start, budgetMs, ops)
    return budgetMs ~= nil and ops % 64 == 0 and clock() - start >= budgetMs
end

-- What is left of a step's budget (nil stays nil).
local function rest(start, budgetMs)
    return budgetMs and math.max(0, budgetMs - (clock() - start)) or nil
end

-- `rows` sorted by `less` in steps (NS.HistoryView.NewSort): { Step(budgetMs), Result() }.
local function newSorter(rows, less)
    local sorter = NS.HistoryView.NewSort(#rows, function(i, j) return less(rows[i], rows[j]) end)
    return {
        Step = sorter.Step,
        Result = function()
            local out = {}
            for k, i in ipairs(sorter.Result()) do out[k] = rows[i] end
            return out
        end,
    }
end

local function ranked(countsByName)
    local out = {}
    for name, n in pairs(countsByName) do out[#out + 1] = { name = name, n = n } end
    table.sort(out, function(a, b)
        if a.n ~= b.n then return a.n > b.n end
        return a.name < b.name
    end)
    return out
end

-- The busiest three-hour window over the 24 hours, wrapping past midnight; the earliest wins a tie.
local function busiest(hours, total, weekend)
    if total == 0 then return nil end
    local best, at = -1, 0
    for h = 0, 23 do
        local n = (hours[h] or 0) + (hours[(h + 1) % 24] or 0) + (hours[(h + 2) % 24] or 0)
        if n > best then best, at = n, h end
    end
    return { from = at, to = (at + 3) % 24, weekends = weekend / total > G.WEEKEND_SHARE }
end

-- The usual zones and the online-most hours, from the members' newest sightings in the guild, a member
-- at a time: { Step(budgetMs), Result() -> zones, hours }.
local function newSampler(rows, guild)
    local zones, hours, total, weekend, read, ri = {}, {}, 0, 0, 0, 1
    local function one(row)
        local kept = 0
        for s in NS.Store.Sightings(row.key) do
            if read >= G.DETAIL_CAP or kept >= G.SAMPLE then break end
            read = read + 1
            if s.guild == guild then
                kept = kept + 1
                if s.zone then zones[s.zone] = (zones[s.zone] or 0) + 1 end
                local wday, hour = NS.Insights.HourOf(s.t)
                hours[hour], total = (hours[hour] or 0) + 1, total + 1
                if wday >= 6 then weekend = weekend + 1 end
            end
        end
        if kept == 0 and row.zone then zones[row.zone] = (zones[row.zone] or 0) + 1 end
    end
    local job = {}
    function job.Step(budgetMs)
        local start = clock()
        while ri <= #rows do
            one(rows[ri])
            ri = ri + 1
            if budgetMs and ri % 8 == 0 and clock() - start >= budgetMs then return ri > #rows end
        end
        return true
    end
    function job.Result()
        local top = {}
        for i, z in ipairs(ranked(zones)) do
            if i > G.TOP_ZONES then break end
            top[i] = z.name
        end
        return top, busiest(hours, total, weekend)
    end
    return job
end

-- Count a member's level into the detail's bands: the cap, within 10 of it, or under; nil counts nowhere.
local function countLevel(levels, lv, cap)
    if not lv then return end
    if lv == cap then levels.top = levels.top + 1
    elseif lv >= cap - 10 then levels.near = levels.near + 1
    else levels.under = levels.under + 1 end
end

--- One guild's detail at `now`, its members seen inside the window (`within` days, nil: any time):
--- { guild, name, noGuild, seen, first, joined, left, classes = {{token, n}}, levels = { cap, top, near,
--- under }, zones = {name}, hours = { from, to, weekends }|nil, members = {{key, name, level, class,
--- last, zone}} } (most recently seen first). Nil for a guild the tally never saw. G.NewDetail run to its end.
--- @param result table
--- @param guild string
--- @param now number|nil
--- @param within number|nil
--- @return table|nil
function G.Detail(result, guild, now, within)
    local job = G.NewDetail(result, guild, now, within)
    if not job then return nil end
    job.Step(nil)
    return job.Result()
end

--- G.Detail in steps (BetterWho#2: No guild's detail was 56 to 109 ms in one call at 30,000 people): the
--- members walked, then sorted, then their sightings sampled, each a step at a time. `job.Step(budgetMs)`
--- answers whether it is done; `job.Result()` answers G.Detail's table once done. Nil for a guild the
--- tally never saw.
--- @param result table
--- @param guild string
--- @param now number|nil
--- @param within number|nil
--- @return table|nil { Step, Result }
function G.NewDetail(result, guild, now, within)
    local g = result and result.guilds and result.guilds[guild]
    if not g then return nil end
    now = now or result.now or time()
    local cap, cutoff = NS.Compat.MaxLevel(), cutoffOf(now, within)
    local d = { guild = guild, noGuild = guild == G.NO_GUILD, first = g.first, joined = g.joined, left = g.left,
        levels = { cap = cap, top = 0, near = 0, under = 0 }, members = {} }
    d.name = d.noGuild and L["No guild"] or guild
    local members, Person = g.members or {}, NS.Store.Person
    local classes, rows, mi, phase, sorter, sampler = {}, {}, 1, "walk", nil, nil
    local job = { size = #members }
    local function walk(start, budgetMs)
        local ops = 0
        while mi <= #members do
            local key = members[mi]
            local p = Person(key)
            mi, ops = mi + 1, ops + 1
            if p and p.guild == guild and (not cutoff or (p.lastSeen or 0) >= cutoff) then
                local row = memberRow({ key = key, p = p })
                rows[#rows + 1] = row
                if row.class then classes[row.class] = (classes[row.class] or 0) + 1 end
                countLevel(d.levels, row.level, cap)
            end
            if over(start, budgetMs, ops) then return false end
        end
        return true
    end
    function job.Step(budgetMs)
        if phase == "done" then return true end
        local start = clock()
        if phase == "walk" then
            if not walk(start, budgetMs) then return false end
            phase, sorter = "sort", newSorter(rows, byLast)
        end
        if phase == "sort" then
            if not sorter.Step(rest(start, budgetMs)) then return false end
            d.members, d.seen = sorter.Result(), #rows
            phase, sampler = "sample", newSampler(d.members, guild)
        end
        if not sampler.Step(rest(start, budgetMs)) then return false end
        d.classes = {}
        for i, c in ipairs(ranked(classes)) do d.classes[i] = { token = c.name, n = c.n } end
        d.zones, d.hours = sampler.Result()
        phase = "done"
        return true
    end
    function job.Result() return phase == "done" and d or nil end
    return job
end

--- The detail's level line: "60: 131 · 50 to 59: 38 · under 50: 45".
--- @param levels table G.Detail's `levels`
--- @return string
function G.LevelText(levels)
    local cap = levels.cap
    return L["%d: %d · %d to %d: %d · under %d: %d"]:format(cap, levels.top, cap - 10, cap - 1, levels.near,
        cap - 10, levels.under)
end

--- The detail's hours line: "20:00 to 23:00, weekends", or nil without sightings.
--- @param hours table|nil
--- @return string|nil
function G.HoursText(hours)
    if not hours then return nil end
    local text = L["%02d:00 to %02d:00"]:format(hours.from, hours.to)
    if hours.weekends then text = L["%s, weekends"]:format(text) end
    return text
end

--- The /who search for every member of `guild`: g-"Name".
--- @param guild string
--- @return string
function G.WhoText(guild)
    return ('g-"%s"'):format(tostring(guild or ""))
end

-- ── the recruiting view ─────────────────────────────────────────────────────────────────────

--- The level menu's bands: the cap alone, cap - 5 to the cap, cap - 10 to the cap, and under that.
--- Each { label, value = { lo, hi } }.
--- @return table
function G.LevelBands()
    local cap = NS.Compat.MaxLevel()
    return {
        { label = tostring(cap), value = { cap, cap } },
        { label = L["%d to %d"]:format(cap - 5, cap), value = { cap - 5, cap } },
        { label = L["%d to %d"]:format(cap - 10, cap), value = { cap - 10, cap } },
        { label = L["Under %d"]:format(cap - 10), value = { 1, cap - 11 } },
    }
end

-- Whether `p` passes the level band and class filters (each optional).
local function keepsLevelClass(p, f)
    if f.level and not (p.level and p.level >= f.level[1] and p.level <= f.level[2]) then return false end
    if f.classes and next(f.classes) and not (p.class and f.classes[p.class]) then return false end
    return true
end

local function keeps(p, f, cutoff, text)
    if p.contacted and not f.showContacted then return false end
    if not keepsLevelClass(p, f) then return false end
    if cutoff and (p.lastSeen or 0) < cutoff then return false end
    if text and not lower(p.name):find(text, 1, true) then return false end
    return true
end

--- The recruiting view's rows: No guild's members that `f` keeps, most recently seen first, and how
--- many unguilded players there are in all. `f` = { level = {lo, hi}, classes = {[token] = true},
--- within (days), showContacted, text }, each optional. A row is { key, name, level, class, seen (the
--- lifetime count, NS.Store.SeenCount, as the card shows it), last, zone, lastGuild, leftAt, note, contacted }. G.NewRecruits run to its end.
--- @param result table
--- @param f table|nil
--- @param now number|nil
--- @return table rows, number total
function G.Recruits(result, f, now)
    local job = G.NewRecruits(result, f, now)
    job.Step(nil)
    return job.Result()
end

--- G.Recruits in steps (BetterWho#2: 40 to 67 ms in one call at 30,000 people, 9,000 unguilded): the
--- unguilded walked, then sorted, each a step at a time. `job.Step(budgetMs)` answers whether it is done;
--- `job.Result()` answers G.Recruits' rows and total once done (nil before).
--- @param result table
--- @param f table|nil
--- @param now number|nil
--- @return table { Step, Result }
function G.NewRecruits(result, f, now)
    f = f or {}
    now = now or (result and result.now) or time()
    local g = result and result.guilds and result.guilds[G.NO_GUILD]
    local members, Person = g and g.members or {}, NS.Store.Person
    local cutoff = cutoffOf(now, f.within)
    local text = not blank(f.text) and lower(f.text) or nil
    local rows, total, mi, sorter, out = {}, 0, 1, nil, nil
    local own = NS.Store.OwnKeys()   -- you do not recruit yourself
    local job = { size = #members }
    function job.Step(budgetMs)
        if out then return true end
        local start, ops = clock(), 0
        while mi <= #members do
            local key = members[mi]
            local p = Person(key)
            mi, ops = mi + 1, ops + 1
            if p and p.guild == G.NO_GUILD and not own[key] then
                total = total + 1
                if keeps(p, f, cutoff, text) then
                    local row = memberRow({ key = key, p = p })
                    row.seen = NS.Store.SeenCount(key)
                    row.lastGuild, row.leftAt = G.LastGuild(p)
                    row.note, row.contacted = p.note, p.contacted
                    rows[#rows + 1] = row
                end
            end
            if over(start, budgetMs, ops) then return false end
        end
        sorter = sorter or newSorter(rows, byLast)
        if not sorter.Step(rest(start, budgetMs)) then return false end
        out = sorter.Result()
        return true
    end
    function job.Result()
        if not out then return nil end
        return out, total
    end
    return job
end

--- The recruiting view's footer: "3 of 402 unguilded players match".
--- @param shown number
--- @param total number
--- @return string
function G.RecruitFooter(shown, total)
    return L["%d of %d unguilded players match"]:format(shown or 0, total or 0)
end

--- The recruit message for `key`: `profile.recruit.message` (else the default) with every `{name}`
--- replaced by the player's name.
--- @param key string
--- @return string
function G.RecruitMessage(key)
    local p = NS.db and NS.db.profile
    local msg = p and p.recruit and p.recruit.message
    if type(msg) ~= "string" or msg == "" then msg = NS.defaults.profile.recruit.message end
    local person = NS.Store.Person(key)
    local name = person and person.name or (tostring(key):match("^[^%-]+") or tostring(key))
    return (msg:gsub("{name}", function() return name end))
end

--- Whisper `key` the recruit message: the chat box opens with it typed in, for the player to edit and
--- send; nothing is sent here. Marks them contacted at `now`. MUST run from a click.
--- @param key string
--- @param now number|nil
--- @return boolean opened
function G.Whisper(key, now)
    if type(key) ~= "string" or (NS.TestData and NS.TestData.Refused(key)) then return false end
    if not NS.Compat.OpenWhisper(NS.CardData.ChatName(key), G.RecruitMessage(key)) then return false end
    NS.Store.MarkContacted(key, now or time())
    return true
end

--- Whether the player's guild rank may invite (Guild invite shows only then).
--- @return boolean
function G.CanInvite() return NS.Compat.CanGuildInvite() == true end

--- Invite `key` to the player's guild, when the rank may; marks them contacted at `now`.
--- @param key string
--- @param now number|nil
--- @return boolean invited
function G.Invite(key, now)
    if type(key) ~= "string" or not G.CanInvite() then return false end
    if NS.TestData and NS.TestData.Refused(key) then return false end
    if not NS.Compat.GuildInvite(NS.CardData.ChatName(key)) then return false end
    NS.Store.MarkContacted(key, now or time())
    return true
end
