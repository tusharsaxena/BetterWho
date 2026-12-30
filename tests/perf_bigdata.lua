-- tests/perf_bigdata.lua — the 150k-sighting scenarios (BW-PERF, spec §6.5, plan Review Focus 5), run
-- by tests/perf.lua after its window checks and judged by the same budget run (tests/_kit/perf_budget.lua,
-- performance-§13). OUTSIDE the green gate, like tests/perf.lua.
--
-- THE DATABASES are built through NS.Store.Attach (never the player's BetterWhoDB), deterministically
-- (a Park-Miller generator with a fixed seed), with NS.Store.Pack so the packed strings are the
-- store's own:
--   full   30,000 people x 5 sightings = 150,000, every one inside Keep sightings for (the steady
--          state at the global cap: what History, Insights, the walkers and the load read)
--   aged   the "first login after a long break" database (Review Focus 5): 24,000 people with five
--          sightings over the last 180 days (about half past Keep sightings for) and 6,000 people last
--          seen 370 to 500 days ago (past Keep people for; one in a hundred keeps a note), 150,000
--   over   32,000 people x 5 = 160,000 inside the window, so the prune's second phase trims the
--          people to the people cap, then a fresh pass the sightings to what the budget of constants
--          leaves (Store.CONSTANT_BUDGET, below the global cap with this many people)
--
-- THE SCENARIOS (the plan's names; each prints its budget: lines):
--   nameplate_burst_capital  300 NAME_PLATE_UNIT_ADDED in a capital over the full database, one
--                            frame (16 ms), new, deduped in the same second, then a second later; plus one
--                            event alone (5 ms). The scenario holds the clock. *In capital
--                            cities* is Everyone for it: its default records none
--   load_150k                a fresh instance's OnInitialize + OnEnable over the full database as
--                            BetterWhoDB, and its first record (50 ms, the load budget)
--   prune_150k_chunked       NS.Store.Prune over the aged database at Capture.PRUNE_MS a slice,
--                            the first slice (the key snapshot) included; and over the over database
--   history_render_150k      the History tab opened on the full database (the first paint), then
--                            its read a step a frame; the stale re-read's duty
--   insights_compute_150k    the Insights tab opened (first paint), its tally a step a frame, its
--                            layout once landed; NS.Insights.Compute in one call is recorded (the
--                            suites' path, never a frame's)
--   guilds_read_150k         the Guilds tab opened (first paint), its tally of the person summaries
--                            a step a frame, a repaint over 1,500 guilds (the tab's open item)
--   guilds_noguild_150k      No guild clicked: the recruiting view (9,000 unguilded) and No guild's
--                            detail read a step a frame (BetterWho#2; each was one call of 40 to 109 ms)
--   walkers                  the key snapshots Store.Walker, PeopleWalker and StatsWalker take, each
--                            one step (5 ms)
--
-- CEILINGS (P.CEILINGS below) hold the deterministic figures; wall clock is judged against the budget
-- times the kit's machine factor (2), the largest step or iteration, never the mean.

local P = {}

-- The ceilings (bytes gross with the collector stopped, client API calls, steps). Measured 2026-12-25 on
-- both client profiles, two runs each. Work that does not depend on the clock (the burst, the
-- snapshots, the prune's bytes, the load, the repaints, the layout) is pinned at the larger figure plus
-- about 2%; a read's step count and the bytes and calls its steps make follow the step budget and the
-- machine, so those are pinned with room (about 25%, steps about 50%) and catch a runaway, not a drift.
-- guildsNoGuild (BetterWho#2, 2026-12-25): No guild's recruiting view and detail read in steps, measured
-- four times on each profile (bytes 24.17 MB, calls 53 to 79, steps 31 to 50) and pinned with a read's room.
-- prune and pruneCap re-pinned for the people cap (BetterWho#3, 2026-12-25): the day histogram (45,032 bytes)
-- and, with both caps over, the fresh second pass's key snapshot (86,760 bytes, 97 to 102 slices).
-- prune and pruneCap re-pinned 2026-12-30, plus 2%: sightings are kept for 90 days, no longer 30, so the databases
-- spread over the longer window and the pass counts them in three times the hours (2,160 buckets, a table of 4,096
-- slots where 720 took 1,024). 45,304 to 175,864 bytes, and 88,376 to 341,432 with the second pass's own.
-- pruneCap re-pinned again 2026-12-30, plus 2%, for the budget of constants (Store.CONSTANT_BUDGET): the over database's
-- second pass now has sightings to trim, so it sorts its 2,136 hours, which it had no need to while the people cap alone
-- brought it under 150,000 (341,432 to 407,032 bytes). prune kept its ceiling (175,864 to 176,504). No slice is longer.
-- insightsRead re-pinned with them: the tally asks `date` once per quarter hour the history holds (8,544 over 89 days,
-- 2,784 over 29), so 5,760 more calls and their tables: 9,809 calls and 33,490,588 bytes, pinned as before.
-- burstNew, burstDeduped and burstOne re-pinned 2026-12-26 (the UX redesign's X1): each nameplate now reads
-- the title and the faction too (two calls), and those fields carry a person, and the table a unit is read
-- into, past sixteen (640 bytes each). burstNearby, new with it, is the inspect's row for the same event.
-- The History rows re-pinned 2026-12-26 (one row a player): the walk reuses its rows and only a player's newest
-- match is kept, so a read fell from 163.4 MB to 34.9 MB; the open rose (2,525,905 bytes, 202 calls), its bar
-- and list having two more menus and columns, and a repaint paints the two more menus (1,540).
-- historyOpen re-pinned 2026-12-26 (BetterWho#6): the Rating menu and column (2,557,073 bytes, 214 calls), plus 3%.
-- insightsLayout re-pinned 2026-12-26 (the second feedback round): six more sections, the heatmap's legend and a
-- first draw of their pooled bars (4,276,419 bytes, 1,673 calls), plus 2%.
-- guildsOpen and load re-pinned 2026-12-26 (the UX redesign and the second feedback round), plus 2%: the Guilds
-- tab opens with 60 frames where it had 53, the Grouped and Usual zone columns among them (1,075,557 / 1,076,661
-- bytes, 342 / 338 calls); a fresh install's load shows the window over the sample world for the skin picker, and
-- both grew (5,531,566 / 5,553,784 bytes; tests/perf.lua, windowOpen and testModeToggle). The roster it builds
-- over the 30,000 people is the same 1,835,400 bytes.
-- guildsOpen re-pinned 2026-12-26 by 8,200 bytes: the second key binding's button is one more frame, and at that count
-- the mock's own list of frames (tests/_kit/mock_paint.lua) doubles inside this open, 8,192 bytes at once; any one
-- frame more does it, and the tab itself allocates what it did (the calls are unchanged).
-- load re-pinned again 2026-12-26, plus 2%: the sample world under the skin picker has statistics, ranks and layouts
-- (6,165,786 / 5,905,915 bytes; tests/perf.lua, testModeToggle). insightsOpen too: most of its calls are one date
-- for each quarter hour the first step meets, a number that moves with the time of the run (1,665 to 1,693 calls,
-- 3,713,653 to 3,733,477 bytes over the day's runs).
-- burstNew and load re-pinned 2026-12-26 (BetterWho#5), plus 2%: a new player near you starts an encounter, a table
-- of four and its places in three maps (modules/StoreEncounter.lua; 1,474,577 bytes, no call more), and a fresh
-- load, the sample world's sightings among it, 6,307,389 / 6,047,518 bytes.
-- guildsOpen re-pinned 2026-12-26 (feedback 3), plus 2%: 1,099,004 bytes, 338 calls. The tab does what it did
-- (1,097,180 with the same code): Lua's one growth of its call stack, 1,824 bytes, now falls in this check, since
-- unitTipHover's warm-up takes it out of that one.
-- pruneCap's steps re-pinned 2026-12-27: a slice ends on the clock, so the count follows how busy the machine is (96 to
-- 117 on a quiet one, 214 beside thirteen copies of the scenario, the same code and the same bytes). Three times the slowest quiet run: it
-- catches a pass that never gets on, and the bytes and calls catch the rest.
-- The reads re-pinned 2026-12-27 (the tabs read through LibKa0s-Stepper-1.0, modules/Reads.lua), measured on Retail /
-- WoW Forever. Two things moved, and no read does more work of its own:
--   * the first step left the open for the frame after it. The opens fell: historyOpen 2,551,541 to 695,650 / 694,705
--     bytes (219 / 215 calls, five more for the loading state's frame), insightsOpen 3,729,556 to 640,902 / 642,006
--     (1,695 to 248 / 244 calls), guildsOpen 1,106,092 to 949,060 / 950,164 (347 / 343 calls): the larger plus 2%.
--     The same bytes and calls now count in the read: insightsRead 25,922,506 to 28,323,354 / 28,398,938 bytes,
--     pinned at the larger plus 2%, and about 1,450 calls, one date for each quarter hour met.
--   * a frame of a read makes three calls (InCombatLockdown, GetTime, C_Timer.NewTimer) where it made one
--     (C_Timer.After). A read's calls are pinned at three for each step its steps ceiling allows, plus its own:
--     historyRead 3 x 570 (1,005 / 1,002 measured), insightsRead 3 x 600 and 2,816 (3,890 / 3,863), guildsRead 3 x 130
--     (259 / 259), guildsNoGuild 3 x 75 and 53 (155 / 146); each plus 2%. guildsRead's bytes, 4,450,457 to 4,673,481
--     / 4,673,481, are the first step's and the mock's timer handles; the larger plus 2%.
-- guildsOpen and load re-pinned 2026-12-27 (feedback 6), plus 2%: the hovers over the guild's name, its line and its classes,
--     985,037 bytes and 350 calls; a load has the window with its hovers under the skin picker, 6,483,058 bytes.
-- burstLater, new 2026-12-29, and burstDeduped's calls, plus 2%: the burst holds the clock (nameplateBurst). In the same
--     second 992,829 bytes and 5,100 calls, 192,000 of the bytes the first pass over 300 new people alone, whose
--     tables grow; a second later 829,629 bytes and 5,700 calls, two more calls and 98 bytes a player.
P.CEILINGS = {
    burstNew       = { bytes = 1504000, api = 5820 },
    burstDeduped   = { bytes = 1013000, api = 5210 },
    burstLater     = { bytes = 846300, api = 5820 },
    burstOne       = { bytes = 3520, api = 20 },
    burstNearby    = { bytes = 77500, api = 615 },
    walker         = { bytes = 800, api = 0 },
    peopleWalker   = { bytes = 400, api = 0 },
    stats          = { bytes = 1000, api = 0 },
    historyOpen    = { bytes = 709600, api = 224 },
    historyRead    = { bytes = 43700000, api = 1745, steps = 570 },
    historyRepaint = { bytes = 1600, api = 5 },
    insightsOpen   = { bytes = 654900, api = 253 },
    insightsRead   = { bytes = 34200000, api = 10580, steps = 600 },
    insightsLayout = { bytes = 4362000, api = 1707 },
    guildsOpen     = { bytes = 1004800, api = 357 },
    guildsRead     = { bytes = 4767000, api = 400, steps = 130 },
    guildsRepaint  = { bytes = 1000, api = 1 },
    guildsNoGuild  = { bytes = 30200000, api = 284, steps = 75 },
    prune          = { bytes = 179400, api = 3, steps = 70 },
    pruneCap       = { bytes = 415200, api = 3, steps = 350 },
    load           = { bytes = 6612800 },   -- 6 KB more with the defaults, the event and the guild look of who is kept (modules/StoreKeep.lua)
}

local DAY = 86400

-- ── the generator ───────────────────────────────────────────────────────────────────────────

local function rng(seed)
    local x = seed
    return function(n)
        x = (x * 16807) % 2147483647
        return (x % n) + 1
    end
end

local LETTERS = "abcdefghijklmnopqrstuvwxyz"

-- A unique, fold-stable name for person `i`: a capital and five lower-case letters.
local function nameOf(i)
    local out, n = {}, i
    for _ = 1, 5 do
        local d = n % 26
        out[#out + 1] = LETTERS:sub(d + 1, d + 1)
        n = math.floor(n / 26)
    end
    return "B" .. table.concat(out)
end

local function list(prefix, n)
    local out = {}
    for i = 1, n do out[i] = prefix .. " " .. nameOf(i) end
    return out
end

--- Build a database root. `spec`: { now, groups = {{ people, span = {fromDays, toDays}, note? }...} }:
--- each group's people get five sightings spread between `fromDays` and `toDays` before `now`.
--- Answers the root (attached while it is built, the previous root put back after).
function P.Build(NS, spec)
    local Store, Compat = NS.Store, NS.Compat
    local root = {}
    local before = Store.Attach(root)
    Store.EnsureTables(root)
    local r = rng(spec.seed or 20261225)
    local zones, subs, guilds = list("Zone", 120), list("Sub", 300), list("Guild", 1500)
    local realms, by = list("Realm", 20), { "Ownone", "Owntwo", "Ownthree", "Ownfour" }
    local classes, races, cap = Compat.Classes(), Compat.Races(), Compat.MaxLevel()
    local sources = { "who", "nameplate", "target", "mouseover", "group", "inspect" }
    local i = 0
    for _, g in ipairs(spec.groups) do
        for _ = 1, g.people do
            i = i + 1
            local name, realm = nameOf(i), realms[r(#realms)]
            local key = Store.Key(name, realm)
            local level = r(cap)
            local guild = r(10) <= 3 and "" or guilds[r(#guilds)]
            local from, to = g.span[1] * DAY, g.span[2] * DAY
            local times = {}
            for k = 1, 5 do times[k] = spec.now - to - r(math.max(1, from - to)) end
            table.sort(times)
            local p = { key = key, name = name, realm = realm, class = classes[r(#classes)],
                race = races[r(#races)], sex = r(2) + 1, level = level, guild = guild, firstSeen = times[1],
                firstLevel = level, lastSeen = times[5], levels = { { times[1], level } },
                guilds = { { times[1], guild } }, seen = 5, guid = "Player-1-" .. i }
            if g.note and r(100) == 1 then p.note = "kept" end
            local sl = {}
            for k = 1, 5 do
                local zone = zones[r(#zones)]
                p.lastZone = zone
                sl[k] = Store.Pack{ t = times[k], zone = zone, subzone = subs[r(#subs)], level = level,
                    guild = guild, source = sources[r(#sources)], by = by[r(#by)] }
            end
            root.people[key], root.sightings[key], root.guids[p.guid] = p, sl, key
        end
    end
    Store.RosterStats()   -- the key roster, as the load's Store.Warm builds it (load_150k times that)
    Store.Attach(before)
    P.Settle()
    return root
end

--- Settle the heap before a check. A collect that frees millions of small objects (a build, a 150k
--- read's rows) leaves them in the C allocator's free lists, and the first large allocation after it
--- consolidates every one (glibc's malloc_consolidate): 65 ms headless for a 30,000-key snapshot that
--- costs 3 ms otherwise. The client's Lua allocator is not glibc's. Every budget check starts with a
--- collect, so each big-data check settles first (its setup or start): one collect and one large
--- allocation, so the check's own collect frees almost nothing and its timed work pays nothing.
function P.Settle()
    collectgarbage("collect")
    local warm = {}
    for i = 1, 65536 do warm[i] = i end
    return #warm
end

-- ── the scenarios ───────────────────────────────────────────────────────────────────────────

-- Fire every queued timer once (one "frame"); answers how many ran.
local function frame(mocks) return mocks.__fireTimers() end

local function nameplateBurst(ctx, full)
    local NS, mocks, B = ctx.NS, ctx.mocks, ctx.B
    local before = NS.Store.Attach(full)
    local ctxz = mocks.__context
    local savedZone, savedSub = ctxz.zone, ctxz.subZone
    ctxz.zone, ctxz.subZone = "Orgrimmar", "Valley of Strength"
    local cap = NS.db.profile.capture
    local savedCities = cap.cities
    cap.cities = "all"
    -- 300 players a frame, each new: Store.Record's new-person path, the interning and the message
    local function units(tag)
        for n = 1, 300 do
            mocks.__units["nameplate" .. n] = { name = "Np" .. tag .. nameOf(n), realm = "Realm Burst",
                guid = "Player-" .. tag .. "-" .. n, level = 70, class = "Warrior", classToken = "WARRIOR",
                race = "Orc", sex = 2, guild = "Guild Burst", visible = true }
        end
    end
    local function burst()
        for n = 1, 300 do NS.addon:OnCaptureNameplate("NAME_PLATE_UNIT_ADDED", "nameplate" .. n) end
    end
    -- The scenario holds the clock. On the real one a second can turn between two passes, and each last seen then
    -- moves and is told (PERSON_UPDATED), or the computer's clock is set back a second or two under the run, and each
    -- sighting is then an earlier one: the deduped row read 992,829 to 1,285,876 bytes for the same work. The real
    -- clock is still asked, so its call is counted.
    local Capture, at = NS.Capture, ctx.now
    local realNow = Capture.now
    Capture.now = function()
        realNow()
        return at
    end
    -- an untimed burst first, so the measured one is the handler's steady cost
    units("warm")
    burst()
    units("burst")
    B:frame("nameplate_burst_capital_new", burst, { setup = P.Settle, ceilings = ctx.C.burstNew })
    B:frame("nameplate_burst_capital_deduped", burst, { iters = 5, setup = P.Settle, ceilings = ctx.C.burstDeduped })
    -- the same 300 once more, a second later each time: nothing is stored, but each last seen moves and is told
    B:frame("nameplate_burst_capital_later", burst, { iters = 5, setup = function()
        at = at + 1
        P.Settle()
    end, ceilings = ctx.C.burstLater })
    -- the inspect's row for the same 300 plates: each noted, the oldest note pushed out
    B:frame("nameplate_burst_nearby", function()
        for n = 1, 300 do NS.addon:OnInspectNameplate("NAME_PLATE_UNIT_ADDED", "nameplate" .. n) end
    end, { iters = 5, setup = function()
        NS.Inspect.Reset()
        P.Settle()
    end, ceilings = ctx.C.burstNearby })
    NS.Inspect.Reset()
    -- the event budget (5 ms): one nameplate alone, deduped, a second later each time
    B:check("step", "nameplate_event", function()
        NS.addon:OnCaptureNameplate("NAME_PLATE_UNIT_ADDED", "nameplate1")
    end, { iters = 50, setup = function()
        at = at + 1
        P.Settle()
    end, ceilings = ctx.C.burstOne })
    Capture.now = realNow
    -- the burst's people out again, so the other scenarios read the full database as built
    for _, tag in ipairs({ "warm", "burst" }) do
        for n = 1, 300 do
            local key = NS.Store.Key("Np" .. tag .. nameOf(n), "Realm Burst")
            full.people[key], full.sightings[key], full.guids["Player-" .. tag .. "-" .. n] = nil, nil, nil
        end
    end
    for n = 1, 300 do mocks.__units["nameplate" .. n] = nil end
    ctxz.zone, ctxz.subZone = savedZone, savedSub
    cap.cities = savedCities
    NS.Store.Attach(before)
end

local function load150k(ctx, full)
    local B = ctx.B
    local iNS, m
    B:check("frame", "load_150k", function()
        iNS.addon:OnInitialize()
        iNS.addon:OnEnable()
        iNS.Store.Record{ name = "Loadnew", realm = "Realm Load", level = 10, zone = "Zone Bbaaaa",
            source = "who", t = ctx.now }
    end, { budget = 50, ceilings = ctx.C.load, setup = function()
        m, iNS = ctx.buildMocks(), {}
        _G.BetterWhoDB, _G.BetterWhoPerfDB = { global = full }, nil
        full.schemaVersion = ctx.NS.SCHEMA_VERSION
        ctx.Loader.loadAll(ctx.Loader.libKa0sFiles(), iNS, m)
        ctx.Loader.loadAll(ctx.Loader.tocFiles("BetterWho.toc"), iNS, m)
        P.Settle()
    end })
    -- the record above is the load's only write: take it back out so the other scenarios read 150k
    full.people[iNS.Store.Key("Loadnew", "Realm Load")] = nil
    full.sightings[iNS.Store.Key("Loadnew", "Realm Load")] = nil
end

local function prune150k(ctx)
    local NS, B = ctx.NS, ctx.B
    local aged = P.Build(NS, { now = ctx.now, groups = {
        { people = 24000, span = { 180, 0 } }, { people = 6000, span = { 500, 370 }, note = true } } })
    local before = NS.Store.Attach(aged)
    local slice = NS.Capture.PRUNE_MS
    B:stepped("prune_150k_chunked", function()
        return NS.Store.Prune(ctx.now, slice)
    end,
        { start = P.Settle, ceilings = ctx.C.prune })
    local s = NS.Store.Stats()
    print(("  prune_150k_chunked: %d people, %d sightings left"):format(s.people, s.sightings))
    local over = P.Build(NS, { now = ctx.now, groups = { { people = 32000, span = { 89, 0 } } } })
    NS.Store.Attach(over)
    B:stepped("prune_160k_global_cap", function() return NS.Store.Prune(ctx.now, slice) end,
        { start = P.Settle, ceilings = ctx.C.pruneCap })
    s = NS.Store.Stats()
    print(("  prune_160k_global_cap: %d sightings left (cap %d)"):format(s.sightings, NS.Store.GLOBAL_CAP))
    ctx.check("prune_160k_global_cap: the global cap holds", s.sightings <= NS.Store.GLOBAL_CAP)
    -- 32,000 people over the people cap (BetterWho#3): the least recently met go in the same second phase
    ctx.check("prune_160k_global_cap: the people cap holds", s.people <= NS.Store.PEOPLE_CAP, tostring(s.people))
    -- what the file takes, the kept sightings and four constants a person: red under the two caps alone (269,000)
    local takes = s.sightings + 4 * s.people
    ctx.check("prune_160k_global_cap: the budget of constants holds", takes <= NS.Store.CONSTANT_BUDGET
        and takes > NS.Store.CONSTANT_BUDGET - 10000, tostring(takes))
    NS.Store.Attach(before)
end

local function walkers(ctx, full)
    local NS, B = ctx.NS, ctx.B
    local before = NS.Store.Attach(full)
    B:check("step", "walker_snapshot", function() NS.Store.Walker(nil) end, { iters = 5, setup = P.Settle, ceilings = ctx.C.walker })
    B:check("step", "peoplewalker_snapshot", function() NS.Store.PeopleWalker() end,
        { iters = 5, setup = P.Settle, ceilings = ctx.C.peopleWalker })
    B:check("step", "statswalker_snapshot", function() NS.Store.StatsWalker() end,
        { iters = 5, setup = P.Settle, ceilings = ctx.C.stats })
    NS.Store.Attach(before)
end

-- Step a tab's read to its end, a "frame" at a time, as a step check; answers the record.
local function stepTab(ctx, name, loading, ceilings)
    local mocks = ctx.mocks
    return ctx.B:stepped(name, function()
        frame(mocks)
        return not loading()
    end, { start = P.Settle, ceilings = ceilings })
end

local function history150k(ctx, full)
    local NS, mocks, B = ctx.NS, ctx.mocks, ctx.B
    local before = NS.Store.Attach(full)
    NS.Window.Hide()
    frame(mocks)
    local HT = NS.HistoryTab
    B:open("history_render_150k_open", function() NS.MainWindow.Open("history") end,
        { setup = P.Settle, ceilings = ctx.C.historyOpen })
    local read = stepTab(ctx, "history_render_150k", HT.Loading, ctx.C.historyRead)
    ctx.check("history_render_150k: every sighting read", HT.Result() and HT.Result().total == 150000,
        tostring(HT.Result() and HT.Result().total))
    ctx.check("history_render_150k: one row a player", HT.Result() and #HT.Result().rows == 30000,
        tostring(HT.Result() and #HT.Result().rows))
    B:repaint("history_render_150k_repaint", function() NS.Window.Render() end,
        { iters = 20, setup = P.Settle, ceilings = ctx.C.historyRepaint })
    ctx.readMs.history = read.totalMs
    NS.Window.Hide()
    NS.Store.Attach(before)
end

local function insights150k(ctx, full)
    local NS, mocks, B = ctx.NS, ctx.mocks, ctx.B
    local before = NS.Store.Attach(full)
    NS.Window.Hide()
    frame(mocks)
    local IT = NS.InsightsTab
    B:open("insights_compute_150k_open", function() NS.MainWindow.Open("insights") end,
        { setup = P.Settle, ceilings = ctx.C.insightsOpen })
    local read = stepTab(ctx, "insights_compute_150k", IT.Loading, ctx.C.insightsRead)
    ctx.check("insights_compute_150k: every sighting tallied", IT.Result() and IT.Result().total == 150000)
    -- the first paint after the tally lands: the cards, the charts and the heatmap laid out
    B:frame("insights_layout_150k", function() IT.MarkLayout(); NS.Window.Render() end,
        { iters = 5, setup = P.Settle, ceilings = ctx.C.insightsLayout })
    ctx.readMs.insights = read.totalMs
    NS.Window.Hide()
    -- the one-call tally (the suites' path; recorded, never a frame's)
    collectgarbage("collect")
    local t0 = os.clock()
    NS.Insights.Compute(NS.HistoryView.View("insights"), ctx.now)
    print(("  insights_compute_150k_onecall: %.1f ms (one call, not a frame's work)"):format((os.clock() - t0) * 1000))
    NS.Store.Attach(before)
end

local function guilds150k(ctx, full)
    local NS, mocks, B = ctx.NS, ctx.mocks, ctx.B
    local before = NS.Store.Attach(full)
    NS.Window.Hide()
    frame(mocks)
    local GT = NS.GuildsTab
    B:open("guilds_read_150k_open", function() NS.MainWindow.Open("guilds") end,
        { setup = P.Settle, ceilings = ctx.C.guildsOpen })
    stepTab(ctx, "guilds_read_150k", GT.Loading, ctx.C.guildsRead)
    ctx.check("guilds_read_150k: every person tallied", GT.Result() ~= nil)
    B:repaint("guilds_read_150k_repaint", function() NS.Window.Render() end,
        { iters = 20, setup = P.Settle, ceilings = ctx.C.guildsRepaint })
    -- No guild clicked: the recruiting view and No guild's detail, each read a step a frame (BetterWho#2)
    local unguilded = 0
    for _, p in pairs(full.people) do if p.guild == "" then unguilded = unguilded + 1 end end
    local clicked = false
    ctx.B:stepped("guilds_noguild_150k", function()
        if not clicked then
            clicked = true
            GT.Select(NS.Guilds.NO_GUILD)
            NS.Window.Render()
        end
        frame(mocks)
        return not GT.Loading()
    end, { start = P.Settle, ceilings = ctx.C.guildsNoGuild })
    NS.Window.Render()
    local drawn = GT.Drawn()
    ctx.check("guilds_noguild_150k: every unguilded player read", drawn and drawn.pane.total == unguilded,
        tostring(drawn and drawn.pane.total) .. " of " .. unguilded)
    ctx.check("guilds_noguild_150k: No guild's detail landed", drawn and drawn.detail and drawn.detail.detail ~= nil
        and drawn.detail.detail.noGuild == true)
    NS.Window.Hide()
    NS.Store.Attach(before)
end

--- Run every scenario. `ctx`: { NS, mocks, B, Loader, buildMocks, check, C (the ceilings) }.
function P.Run(ctx)
    ctx.C = ctx.C or P.CEILINGS
    ctx.now = os.time()
    ctx.readMs = {}
    -- Store's step budgets read debugprofilestop: the mock's is held still for the suites, so here
    -- it reads the real clock (set after the call counter wrapped the mocks, so it is not counted).
    ctx.mocks.debugprofilestop = function() return os.clock() * 1000 end
    -- The login's prune timer (modules/Capture.lua) would run its slices on whichever database is
    -- attached each time a scenario fires the timers: the scenarios time one piece of work at a time.
    ctx.NS.addon:CancelAllTimers()
    local t0 = os.clock()
    local full = P.Build(ctx.NS, { now = ctx.now, groups = { { people = 30000, span = { 89, 0 } } } })
    print(("  built the full database (150,000 sightings) in %.0f ms"):format((os.clock() - t0) * 1000))
    nameplateBurst(ctx, full)
    walkers(ctx, full)
    history150k(ctx, full)
    insights150k(ctx, full)
    guilds150k(ctx, full)
    prune150k(ctx)
    load150k(ctx, full)
    return ctx.readMs
end

return P
