local _, NS = ...
-- modules/StoreWalk.lua: the store's walks (NS.Store's file for reading the whole history), each in steps
-- the caller drives: Walker over the sightings, PeopleWalker over the person summaries, StatsWalker for the
-- counts and the size, and Stats, the last in one call. Each takes the roster's keys as its snapshot when it
-- is made (modules/Store.lua, THE ROSTER: no copy).
--
-- LOAD ORDER. After modules/Store.lua, whose seam (Store.__parts) it reads at FILE SCOPE.

local Store = NS.Store
local parts = Store.__parts
local root, clock, snapshotKeys = parts.root, parts.clock, parts.snapshotKeys

-- Whether a step that started at `start` and has walked `walked` entries may take one more: always
-- for a nil budget, else under CHUNK_PEOPLE and inside `budgetMs`.
local function inBudget(budgetMs, walked, start)
    if budgetMs == nil then return true end
    return walked < Store.CHUNK_PEOPLE and clock() - start < budgetMs
end

-- Append `key`'s sightings (newest first) that `filter` keeps to `chunk` after its first `n`, each
-- carrying `.key`; answers the new count. With `pool`, the rows are the pool's, refilled (a reused
-- walk); without, new tables.
local function collect(r, key, filter, chunk, n, pool)
    local p, list = r.people[key], r.sightings[key]
    if not list then return n end
    for i = #list, 1, -1 do
        local s = Store.UnpackInto(list[i], pool and pool[n + 1])
        if s then
            s.key = key
            if not filter or filter(s, p) then
                n = n + 1
                chunk[n] = s
                if pool then pool[n] = s end
            end
        end
    end
    return n
end

-- Run `fn` next frame (C_Timer.After), or now with no timer API.
local function later(fn)
    if C_Timer and C_Timer.After then
        C_Timer.After(0, fn)
    else
        return fn()
    end
end

--- Walk every sighting in steps (one per frame through C_Timer.After, straight through without
--- it): `filter(sighting, person)` keeps a sighting (nil filter keeps all), `chunkFn(list)` gets
--- each step's kept sightings (each carries `.key`), `doneFn(total)` the kept count at the end.
--- Answers a handle whose Cancel() stops the walk.
--- With `reuse`, the chunk and its rows are the walk's own and refilled each step: `chunkFn` reads
--- them and keeps none (Insights' tally, which keeps counters only: BW-PERF, no 150,000 tables).
--- @param filter function|nil
--- @param chunkFn function|nil
--- @param doneFn function|nil
--- @param reuse boolean|nil
--- @return table
function Store.AllSightings(filter, chunkFn, doneFn, reuse)
    local walker, total = Store.Walker(filter, reuse), 0
    local handle = { stopped = false }
    function handle.Cancel() handle.stopped = true end
    local function step()
        if handle.stopped then return end
        local chunk, done = walker.Process(Store.CHUNK_MS, chunkFn)
        total = total + #chunk
        if not done then return later(step) end
        if doneFn then doneFn(total) end
    end
    step()
    return handle
end

--- The walk AllSightings steps, for a caller that drives its own steps (the History tab's gather,
--- the export's stepped build): `walker.Step(budgetMs)` answers the next step's kept sightings (each
--- whole person, newest first, each carrying `.key`) and whether the walk is done. A step stops at
--- CHUNK_PEOPLE people or `budgetMs`; a nil budget walks to the end in one call. The keys are the
--- roster's when the walker is made (THE ROSTER: no copy), and a key gone since is skipped.
---
--- `walker.Process(budgetMs, fn)` is a step whose chunk `fn(chunk)` then works through, the two
--- together inside `budgetMs`: the walk gets the share of the budget the last step's walk took of
--- the whole (WALK_SHARE at first), so a caller's own work on the chunk no longer doubles the step
--- (BW-PERF: History's gather and Insights' tally ran 10 to 70 ms steps at 150,000 sightings). A nil
--- budget walks to the end and hands `fn` everything. Answers the chunk and whether the walk is done.
---
--- With `reuse`, every step answers the same chunk table and the same row tables, refilled: the
--- caller reads a chunk before the next step and keeps no row.
--- @param filter function|nil
--- @param reuse boolean|nil
--- @return table { Step = fn(budgetMs) -> chunk, done, Process = fn(budgetMs, fn) -> chunk, done }
function Store.Walker(filter, reuse)
    local r = root()
    local keys, n = snapshotKeys(r)
    local pos = 1
    local share = Store.WALK_SHARE
    local own, pool = reuse and {} or nil, reuse and {} or nil
    local walker = {}
    function walker.Step(budgetMs)
        local start, chunk, walked, got = clock(), own or {}, 0, 0
        while pos <= n and inBudget(budgetMs, walked, start) do
            got = collect(r, keys[pos], filter, chunk, got, pool)
            pos, walked = pos + 1, walked + 1
        end
        for i = #chunk, got + 1, -1 do chunk[i] = nil end
        return chunk, pos > n
    end
    function walker.Process(budgetMs, fn)
        if budgetMs == nil then
            local chunk, done = walker.Step(nil)
            if fn and #chunk > 0 then fn(chunk) end
            return chunk, done
        end
        local t0 = clock()
        local chunk, done = walker.Step(math.max(Store.WALK_MIN_MS, budgetMs * share))
        local t1 = clock()
        if fn and #chunk > 0 then fn(chunk) end
        local whole = clock() - t0
        if whole > 0 then share = math.max(Store.WALK_MIN_SHARE, math.min(1, (t1 - t0) / whole)) end
        return chunk, done
    end
    return walker
end

--- A walk over the person summaries in steps, for a caller that tallies people rather than sightings
--- (the Guilds tab): `walker.Step(budgetMs, fn)` calls `fn(key, person)` for the next people (the live
--- tables: read them, never write them) and answers whether the walk is done. A step stops at
--- CHUNK_PEOPLE people or `budgetMs`; a nil budget walks to the end in one call. The keys are the
--- roster's when the walker is made (THE ROSTER: no copy), and a person forgotten since is skipped.
--- @return table { Step = fn(budgetMs, fn) -> done }
function Store.PeopleWalker()
    local r = root()
    local keys, n = snapshotKeys(r)
    local pos = 1
    local walker = {}
    function walker.Step(budgetMs, fn)
        local start, walked = clock(), 0
        while pos <= n and inBudget(budgetMs, walked, start) do
            local key = keys[pos]
            local p = r.people[key]
            if p then fn(key, p) end
            pos, walked = pos + 1, walked + 1
        end
        return pos > n
    end
    return walker
end

-- A stored inspect: its fields, each item link, each slot's state, the talent trees and the PvP figures.
local function inspectBytes(ins)
    local bytes = 64 + #(ins.talents or "") + #(ins.ranks or "") + (ins.pvp and 80 or 0)
    for _, tree in ipairs(ins.trees or {}) do bytes = bytes + 64 + #(tree.name or "") end
    for _, link in pairs(ins.items or {}) do bytes = bytes + 16 + #link end
    for _, state in pairs(ins.slots or {}) do bytes = bytes + 16 + #state end
    return bytes
end

local function personBytes(p)
    local bytes = 176 + #(p.note or "") + #(p.title or "") + #(p.guildRank or "") + 24 * (#(p.levels or {}) + #(p.guilds or {}))
    if p.inspect then bytes = bytes + inspectBytes(p.inspect) end
    if p.stats then bytes = bytes + 64 + #p.stats.p end
    bytes = bytes + 96 * #(p.groups or {})
    for _, c in ipairs(p.contacts or {}) do bytes = bytes + #c + 24 end
    return bytes
end

local function listBytes(list, from, to)
    local bytes = 0
    for i = from, to do bytes = bytes + #list[i] + 24 end
    return bytes
end

-- A StatsWalker's three phases over its state `w`, each from `w.pos` while the step's budget lasts;
-- each answers `walked`.
local function sizePeople(w, budgetMs, start, walked)
    local r, keys, n = w.r, w.keys, w.n
    while w.pos <= n and inBudget(budgetMs, walked, start) do
        local p = r.people[keys[w.pos]]
        if p then w.people, w.bytes = w.people + 1, w.bytes + personBytes(p) end
        w.pos, walked = w.pos + 1, walked + 1
    end
    if w.pos > n then w.phase, w.pos = 2, 1 end
    return walked
end

local function sizeSightings(w, budgetMs, start, walked)
    local r, keys, n = w.r, w.keys, w.n
    while w.pos <= n and inBudget(budgetMs, walked, start) do
        local list = r.sightings[keys[w.pos]]
        if list then w.sightings, w.bytes = w.sightings + #list, w.bytes + listBytes(list, 1, #list) end
        w.pos, walked = w.pos + 1, walked + 1
    end
    if w.pos > n then w.phase, w.pos = 3, 1 end
    return walked
end

local function sizeIntern(w, budgetMs, start, walked)
    local lists = w.lists
    while w.pos <= #lists and inBudget(budgetMs, walked, start) do
        local list = lists[w.pos]
        local to = budgetMs == nil and #list or math.min(#list, w.entry + Store.STATS_ENTRIES - 1)
        w.bytes = w.bytes + listBytes(list, w.entry, to)
        w.entry, walked = to + 1, walked + 1
        if w.entry > #list then w.pos, w.entry = w.pos + 1, 1 end
    end
    if w.pos > #lists then w.done = true end
    return walked
end

local function statsStep(w, budgetMs)
    local start, walked = clock(), 0
    if w.phase == 1 then walked = sizePeople(w, budgetMs, start, walked) end
    if w.phase == 2 then walked = sizeSightings(w, budgetMs, start, walked) end
    if w.phase == 3 and not w.done then sizeIntern(w, budgetMs, start, walked) end
    return w.done
end

--- Counts and an estimate of the store's size in bytes, in steps (the History and Insights tabs'
--- footers): `walker.Step(budgetMs)` sizes the next people, sighting lists or intern entries and
--- answers whether it is done; `walker.Result()` answers { people, sightings, bytes } once done. A
--- step stops at CHUNK_PEOPLE people or lists, or STATS_ENTRIES intern entries, or `budgetMs`; a nil
--- budget sizes everything in one call. The keys are the roster's when the walker is made (THE
--- ROSTER: no copy), and a person or list gone since is skipped.
--- @return table { Step = fn(budgetMs) -> done, Result = fn() -> table|nil }
function Store.StatsWalker()
    local r = root()
    local keys, n = snapshotKeys(r)
    local lists = {}
    for _, list in pairs(r.intern) do lists[#lists + 1] = list end
    -- the walk's state rides on the walker (its Step and Result are all a caller reads)
    local w = { r = r, keys = keys, n = n, lists = lists, phase = 1, pos = 1, entry = 1, done = false,
        people = 0, sightings = 0, bytes = 0 }
    w.Step = function(budgetMs) return statsStep(w, budgetMs) end
    w.Result = function()
        if not w.done then return nil end
        return { people = w.people, sightings = w.sightings, bytes = w.bytes }
    end
    return w
end

--- Counts and an estimate of the store's size in bytes: { people, sightings, bytes }, in one call (a
--- StatsWalker run to its end). Walks every list, so it is for the diagnostics and the settings page,
--- never a frame loop: the tabs' footers step a StatsWalker.
--- @return table
function Store.Stats()
    local w = Store.StatsWalker()
    w.Step(nil)
    return w.Result()
end
