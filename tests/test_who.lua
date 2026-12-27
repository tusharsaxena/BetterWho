-- tests/test_who.lua — modules/WhoQuery.lua and modules/WhoRunner.lua: the /who query parser and
-- formatter, the split planner past the 50 cap and the click-driven runner (spec §4.1, §4.2, BW-WHO).
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, Query, Planner, Runner = NS.Store, NS.WhoQuery, NS.WhoPlanner, NS.WhoRunner

-- ── a fake /who server ──────────────────────────────────────────────────────────────────────────
--
-- `answer(text)` returns the rows a query gets and, optionally, the total that matched. SendWho only
-- records the text and holds the answer; `reply()` puts it in place and fires WHO_LIST_UPDATE, as the
-- server's reply would some time later.

local server

local function row(name, over)
    local r = { fullName = name, fullGuildName = "", level = 60, raceStr = "Orc", classStr = "Warrior",
        filename = "WARRIOR", area = "Durotar", gender = 0 }
    for k, v in pairs(over or {}) do r[k] = v end
    return r
end

local function rowsNamed(prefix, n, over)
    local out = {}
    for i = 1, n do out[i] = row(prefix .. string.char(96 + (i - 1) % 26 + 1) .. math.floor((i - 1) / 26), over) end
    return out
end

local function install(answer)
    server = { sent = {}, toUi = {}, rows = {}, total = 0, pending = nil }
    M.C_FriendList = {
        SendWho = function(text)
            server.sent[#server.sent + 1] = text
            local rows, total = answer(text)
            server.pending = { rows = rows or {}, total = total }
        end,
        SetWhoToUi = function(on) server.toUi[#server.toUi + 1] = on end,
        GetNumWhoResults = function() return #server.rows, server.total end,
        GetWhoInfo = function(i) return server.rows[i] end,
    }
end

local function reply()
    local p = assert(server.pending, "a reply with no query in flight")
    server.pending = nil
    server.rows, server.total = p.rows, p.total or #p.rows
    NS.addon.OnWhoListUpdate(NS.addon, "WHO_LIST_UPDATE")
end

-- Each case: a fresh store, the runner stopped and cleared, the messages it sends collected, the
-- real C_FriendList and the timers put back after.
local function fresh(fn)
    return function()
        local before = Store.Attach({})
        Runner.Stop()
        Runner.Clear()
        local realFL = M.C_FriendList
        local heard = { progress = {}, results = 0, done = {} }
        local target = NS.NewBusTarget()
        target:RegisterMessage(NS.MSG.WHO_PROGRESS, function(_, i, n, found)
            heard.progress[#heard.progress + 1] = { i, n, found }
        end)
        target:RegisterMessage(NS.MSG.WHO_RESULTS, function() heard.results = heard.results + 1 end)
        target:RegisterMessage(NS.MSG.WHO_DONE, function(_, floorHit) heard.done[#heard.done + 1] = floorHit end)
        local ok, err = pcall(fn, heard)
        target:UnregisterAllMessages()
        Runner.Stop()
        Runner.Clear()
        M.C_FriendList = realFL
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function same(a, b, label)
    for _, k in ipairs({ "name", "guild", "class", "race", "zone", "minLevel", "maxLevel", "free" }) do
        assertEqual(a[k], b[k], (label or "") .. " field " .. k)
    end
end

-- ── the query ───────────────────────────────────────────────────────────────────────────────────

test("query_parse_all_prefixes", function()
    local s = Query.Parse([[n-"Dae'gun" g-"Night Watch" c-"Death Knight" r-"Blood Elf" z-"Stormwind City" 10-20 pvp lfg]])
    same(s, { name = "Dae'gun", guild = "Night Watch", class = "Death Knight", race = "Blood Elf",
        zone = "Stormwind City", minLevel = 10, maxLevel = 20, free = "pvp lfg" })
    -- unquoted values, capital prefixes, one level, a reversed range
    s = Query.Parse("N-Bob G-Raiders c-Mage 60")
    same(s, { name = "Bob", guild = "Raiders", class = "Mage", minLevel = 60, maxLevel = 60 })
    s = Query.Parse("r-Gnome 30-12")
    assertEqual(s.minLevel, 12, "a reversed range is put in order")
    assertEqual(s.maxLevel, 30)
    -- an open-ended range, a quoted free phrase, an empty value, blank input
    s = Query.Parse([[45- "Stormwind City" n-""]])
    assertEqual(s.minLevel, 45)
    assertEqual(s.maxLevel, nil)
    assertEqual(s.free, "Stormwind City", "a quoted phrase with no prefix is free text")
    assertEqual(s.name, nil, "an empty value sets nothing")
    s = Query.Parse("-20")
    assertEqual(s.minLevel, nil)
    assertEqual(s.maxLevel, 20)
    s = Query.Parse("   ")
    same(s, {})
    s = Query.Parse(nil)
    same(s, {})
end)

test("query_roundtrip", function()
    local specs = {
        {},
        { name = "Dae'gun" },
        { guild = "Night Watch", class = "Death Knight", race = "Blood Elf", zone = "Stormwind City" },
        { minLevel = 60, maxLevel = 60 },
        { minLevel = 10, maxLevel = 20, free = "pvp lfg" },
        { minLevel = 45 },
        { maxLevel = 20 },
        { free = "60 n-Bob mage", class = "Mage" },   -- free words that look like a level or a prefix
    }
    for i, spec in ipairs(specs) do
        local text = Query.Format(spec)
        same(Query.Parse(text), spec, "spec " .. i .. " (" .. text .. ")")
    end
    assertEqual(Query.Format({ name = "Bob", minLevel = 60, maxLevel = 60 }), [[n-"Bob" 60]])
    assertEqual(Query.Format({ minLevel = 10, maxLevel = 20, zone = "Durotar" }), [[z-"Durotar" 10-20]])
    local text = [[n-"Dae'gun" g-"Night Watch" c-"Warrior" 10-20 pvp]]
    assertEqual(Query.Format(Query.Parse(text)), text, "text -> spec -> text")
    assertEqual(Query.Format({ name = [[Bo"b]] }), [[n-"Bob"]], "a quote inside a value is dropped")
end)

-- ── the planner ─────────────────────────────────────────────────────────────────────────────────

test("planner_bisect_levels", function()
    local parts, floorHit = Planner.Split({ minLevel = 1, maxLevel = 60, guild = "Raiders" }, true)
    assertEqual(#parts, 2, "a range at the cap is cut in two")
    assertFalse(floorHit)
    same(parts[1], { minLevel = 1, maxLevel = 30, guild = "Raiders" }, "lower half")
    same(parts[2], { minLevel = 31, maxLevel = 60, guild = "Raiders" }, "upper half")
    parts = Planner.Split({ minLevel = 59, maxLevel = 60 }, true)
    same(parts[1], { minLevel = 59, maxLevel = 59 })
    same(parts[2], { minLevel = 60, maxLevel = 60 })
    -- no level given: the whole range up to the client's cap
    parts = Planner.Split({ zone = "Durotar" }, true)
    local max = NS.Compat.MaxLevel()
    assertEqual(parts[1].minLevel, 1)
    assertEqual(parts[2].maxLevel, max)
    assertEqual(parts[1].maxLevel + 1, parts[2].minLevel)
    -- under the cap: nothing to split
    parts, floorHit = Planner.Split({ minLevel = 1, maxLevel = 60 }, false)
    assertEqual(#parts, 0)
    assertFalse(floorHit)
    -- the input is never changed
    local spec = { minLevel = 1, maxLevel = 60 }
    Planner.Split(spec, true)
    same(spec, { minLevel = 1, maxLevel = 60 })
end)

-- `n` reply rows (Compat.WhoInfo's shape) at each of `levels`, a list of { level, n }.
local function atLevels(levels, race)
    local out = {}
    for _, l in ipairs(levels) do
        for _ = 1, l[2] do out[#out + 1] = { level = l[1], race = race } end
    end
    return out
end

test("planner_cut_by_reply: a level range is cut where the reply's own levels divide most evenly", function()
    local function cut(spec, levels)
        local parts = Planner.Split(spec, true, atLevels(levels))
        assertEqual(#parts, 2)
        assertEqual(parts[1].maxLevel + 1, parts[2].minLevel, "the two halves leave no level out")
        assertEqual(parts[1].minLevel, spec.minLevel)
        assertEqual(parts[2].maxLevel, spec.maxLevel)
        return parts[1].maxLevel
    end
    local all = { minLevel = 1, maxLevel = 60 }
    -- red under: the middle of the range, whatever the reply shows (30 every time)
    assertEqual(cut(all, { { 12, 10 }, { 44, 14 }, { 58, 26 } }), 57, "24 under, 26 over")
    assertEqual(cut(all, { { 12, 26 }, { 58, 24 } }), 12)
    assertEqual(cut(all, { { 60, 50 } }), 59, "everyone at the cap: the cap alone, then the rest")
    assertEqual(cut(all, { { 1, 50 } }), 1, "everyone at the first level: that level alone")
    assertEqual(cut({ minLevel = 20, maxLevel = 40 }, { { 30, 50 } }), 29)
    assertEqual(cut({ minLevel = 30, maxLevel = 40 }, { { 30, 50 } }), 30, "and then on its own")
    assertEqual(cut(all, {}), 30, "a reply with no level read: the middle")
end)

test("planner_race_then_class: one level at the cap splits by race, then by class", function()
    local races, classes = NS.Compat.Races(), NS.Compat.Classes()
    local rows = atLevels({ { 60, 50 } }, races[1])
    local parts = Planner.Split({ minLevel = 60, maxLevel = 60, zone = "Durotar" }, true, rows)
    -- red under: class first
    assertEqual(#parts, #races, "a single level at the cap splits by the races the player's /who can see")
    for i, race in ipairs(races) do
        same(parts[i], { minLevel = 60, maxLevel = 60, zone = "Durotar", race = race }, "race " .. race)
    end
    parts = Planner.Split({ minLevel = 60, maxLevel = 60, race = "Orc" }, true, rows)
    assertEqual(#parts, #classes, "a race at one level still at the cap splits by class")
    for i, token in ipairs(classes) do
        same(parts[i], { minLevel = 60, maxLevel = 60, race = "Orc", class = NS.Compat.ClassName(token) }, "class " .. token)
    end
    parts = Planner.Split({ minLevel = 60, maxLevel = 60, class = "Mage" }, true, rows)
    assertEqual(#parts, #races, "a search that named a class splits by race, keeping the class")
    assertEqual(parts[1].class, "Mage")
end)

test("planner_unknown_race: a race this client's list lacks means class first, and is then asked for by its name", function()
    local races, classes = NS.Compat.Races(), NS.Compat.Classes()
    local rows = atLevels({ { 60, 49 } }, races[1])
    rows[50] = { level = 60, race = "Moonfolk" }
    local parts = Planner.Split({ minLevel = 60, maxLevel = 60 }, true, rows)
    -- red under: a split by the listed races, which no Moonfolk is in
    assertEqual(#parts, #classes, "by class, so nobody is left out")
    assertEqual(parts[1].race, nil)
    parts = Planner.Split(parts[1], true, rows)
    -- red under: the listed races alone, once class is spent
    assertEqual(#parts, #races + 1)
    assertEqual(parts[#parts].race, "Moonfolk")
end)

test("planner_floor (Review Focus 4)", function()
    local parts, floorHit = Planner.Split({ minLevel = 60, maxLevel = 60, class = "Mage", race = "Orc" }, true)
    assertEqual(#parts, 0, "one level, one class, one race: nothing left to split by")
    assertTrue(floorHit)
    assertTrue(parts.floorHit, "the empty list says so too")
end)

test("planner_floor: a level-60 search at the cap for every class stops and says so", fresh(function(heard)
    -- every reply fits its query (the runner refuses one that cannot): the c- and r- filters' class and race
    install(function(text)
        local want = text:match('c%-"([^"]+)"')
        local token = "WARRIOR"
        for _, t in ipairs(NS.Compat.Classes()) do
            if want and NS.Compat.ClassName(t) == want then token = t end
        end
        return rowsNamed("Cap", 50, { filename = token, raceStr = text:match('r%-"([^"]+)"') or NS.Compat.Races()[1] })
    end)
    assertTrue(Runner.Start("60"))
    local classes, races = #NS.Compat.Classes(), #NS.Compat.Races()
    local bound = 1 + races + races * classes
    local sent = 1
    reply()
    while Runner.Continue() do
        sent = sent + 1
        assertTrue(sent <= bound, "the planner keeps splitting past its floor")
        reply()
    end
    assertEqual(sent, bound, "every race, then every class of each, then stop")
    assertEqual(#heard.done, 1)
    assertEqual(heard.done[1], true, "WHO_DONE carries floorHit")
    assertTrue(Runner.State().floorHit)
    assertFalse(Runner.State().running)
end))

-- ── the runner ──────────────────────────────────────────────────────────────────────────────────

test("runner_merge_dedupe", fresh(function(heard)
    install(function(text)
        if text:find("Durotar", 1, true) then return { row("Zul"), row("Dae'gun") } end
        return { row("Dae'gun"), row("Bob") }
    end)
    assertTrue(Runner.Start({ { zone = "Durotar" }, { zone = "Orgrimmar" } }))
    reply()
    assertTrue(Runner.Continue())
    reply()
    local results = Runner.Results()
    assertEqual(#results, 3, "a person in two replies is one result")
    local names = {}
    for _, r in ipairs(results) do names[#names + 1] = r.name end
    assertEqual(table.concat(names, ","), "Zul,Dae'gun,Bob", "first-seen order")
    assertEqual(results[1].key, Store.Key("Zul"))
    assertEqual(Runner.State().found, 3)
    assertEqual(heard.results, 2, "WHO_RESULTS after each reply")
    local last = heard.progress[#heard.progress]
    assertEqual(last[1], 2)
    assertEqual(last[2], 2)
    assertEqual(last[3], 3)
    assertEqual(#heard.done, 1)
    assertEqual(heard.done[1], false)
    -- a new search starts empty
    install(function() return { row("Kim") } end)
    assertTrue(Runner.Start("n-Kim"))
    reply()
    assertEqual(#Runner.Results(), 1)
end))

test("runner_continue_waits_for_reply", fresh(function(heard)
    install(function(text)
        if text == "1-60" then return rowsNamed("Lo", 50), 120 end
        return rowsNamed(text:sub(1, 2), 10, { level = tonumber(text:match("(%d+)$")) })
    end)
    assertTrue(Runner.Start("1-60"))
    assertEqual(server.sent[1], "1-60")
    assertEqual(server.toUi[#server.toUi], true, "replies are routed to the list, not chat")
    assertFalse(Runner.Continue(), "no second query before the first reply")
    assertEqual(#server.sent, 1)
    local st = Runner.State()
    assertTrue(st.waiting)
    assertFalse(st.canContinue)
    reply()
    st = Runner.State()
    assertFalse(st.waiting)
    assertTrue(st.canContinue, "the reply at the cap planned two halves")
    assertEqual(st.i, 1)
    assertEqual(st.n, 3)
    assertEqual(st.found, 50)
    assertEqual(#heard.done, 0, "not done while halves are left")
    assertTrue(Runner.Continue())
    assertEqual(server.sent[2], "1-59", "everyone listed was 60: the rest first, then 60 alone")
    assertFalse(Runner.Continue(), "waits again")
    reply()
    assertTrue(Runner.Continue())
    assertEqual(server.sent[3], "60")
    reply()
    assertFalse(Runner.State().running)
    assertFalse(Runner.Continue(), "nothing left")
    assertEqual(#heard.done, 1)
    -- Stop abandons the rest and keeps the partial result
    install(function() return rowsNamed("Lo", 50) end)
    assertTrue(Runner.Start("1-60"))
    reply()
    assertTrue(Runner.Stop())
    assertEqual(#Runner.Results(), 50, "the partial result stays usable")
    assertFalse(Runner.Continue())
    assertEqual(#heard.done, 2)
end))

test("runner_reply_timeout (Review Focus 3)", fresh(function(heard)
    install(function() return { row("Zul") } end)
    assertTrue(Runner.Start("n-Zul"))
    server.pending = nil   -- the reply never arrives (throttled, or eaten by another addon)
    assertFalse(Runner.Continue())
    M.__fireTimers()       -- the timeout
    local st = Runner.State()
    assertTrue(st.timedOut, "the runner says the reply never came")
    assertTrue(st.canContinue, "Continue is enabled again")
    assertFalse(st.waiting)
    assertTrue(#heard.progress >= 2, "a progress message tells the window")
    assertTrue(Runner.Continue(), "Continue sends the same query again")
    assertEqual(server.sent[2], server.sent[1])
    assertFalse(Runner.State().timedOut)
    reply()
    assertEqual(#Runner.Results(), 1)
    assertEqual(#heard.done, 1)
    -- a reply that arrives late, after the timeout but before Continue, is still the query's reply
    install(function() return { row("Kim") } end)
    assertTrue(Runner.Start("n-Kim"))
    local late = server.pending
    M.__fireTimers()
    assertTrue(Runner.State().timedOut)
    server.pending = late
    reply()
    assertEqual(#Runner.Results(), 1)
    assertFalse(Runner.State().running, "the late reply finished the search")
    assertEqual(#server.sent, 1)
end))

-- `fn(pass, heard)` with the gap on and a clock of its own, which `pass(secs)` moves on.
local function gapped(fn)
    return fresh(function(heard)
        local now = 100
        local gap = Runner.GAP
        Runner.GAP = 5
        local clock = Runner.UseClock({ now = function() return now end })
        local ok, err = pcall(fn, function(secs) now = now + secs end, heard)
        Runner.Stop()
        Runner.UseClock(clock)
        Runner.GAP = gap
        if not ok then error(err, 0) end
    end)
end

test("runner_gap: two /who go out five seconds apart, and never from a timer", gapped(function(pass, heard)
    install(function(text)
        if text == "1-60" then return rowsNamed("Lo", 50), 120 end
        return {}
    end)
    assertTrue(Runner.Start("1-60"))
    assertEqual(#server.sent, 1, "nothing sent before it: at once")
    reply()
    local st = Runner.State()
    -- red under: a Continue that sends as soon as the reply is in
    assertTrue(st.ready, "there is a next part")
    assertEqual(st.wait, 5)
    assertFalse(st.canContinue)
    assertFalse(Runner.Continue(), "pressed too early: nothing sent")
    assertEqual(#server.sent, 1)
    pass(3.5)
    assertEqual(Runner.State().wait, 1.5)
    pass(1.5)
    M.__fireTimers()
    assertEqual(#server.sent, 1, "no timer sends one")
    assertTrue(Runner.State().canContinue)
    assertTrue(Runner.Continue())
    assertEqual(#server.sent, 2)
    reply()
    -- a new search inside the gap is set up and waits for Continue
    local done = #heard.done
    assertTrue(Runner.Start("n-Zul"), "the search is taken")
    assertEqual(#server.sent, 2, "but not sent")
    st = Runner.State()
    assertTrue(st.running and st.ready)
    assertFalse(st.waiting)
    assertEqual(st.i, 0)
    assertEqual(st.search, 'n-"Zul"')
    assertEqual(#heard.done, done)
    pass(5)
    M.__fireTimers()
    assertEqual(#server.sent, 2, "still only a click sends it")
    assertTrue(Runner.Continue())
    assertEqual(server.sent[3], 'n-"Zul"')
end))

test("runner_gap_stock: the gap a player gets is five seconds", function()
    -- red under: another figure than the one measured in the game (docs/forever-quirks.md)
    assertEqual(T.newAddon().WhoRunner.GAP, 5)
end)

test("runner_not_complete: a part with no answer is named, also after Stop, and a retry clears it", fresh(function()
    install(function(text)
        if text:find("1-60", 1, true) then return rowsNamed("Lo", 50, { fullGuildName = "Silver Harbor", level = 54 }), 108 end
        return {}
    end)
    assertTrue(Runner.Start('g-"Silver Harbor" 1-60'))
    reply()
    local st = Runner.State()
    assertEqual(st.noAnswer, nil, "a part not sent yet has not failed")
    assertTrue(Runner.Continue())
    server.pending = nil
    M.__fireTimers()
    st = Runner.State()
    -- red under: a state that says only that something timed out
    assertEqual(st.noAnswer, "level 1 to 53")
    assertEqual(st.notAsked, nil, "while it runs, the rest is still to come")
    assertTrue(Runner.Stop())
    st = Runner.State()
    assertEqual(st.noAnswer, "level 1 to 53")
    assertEqual(st.notAsked, "level 54 to 60")
    -- answered at the second try
    assertTrue(Runner.Start('g-"Silver Harbor" 1-60'))
    reply()
    assertTrue(Runner.Continue())
    server.pending = nil
    M.__fireTimers()
    assertTrue(Runner.Continue())
    reply()
    assertEqual(Runner.State().noAnswer, nil)
    assertTrue(Runner.Continue())
    reply()
    st = Runner.State()
    assertFalse(st.running)
    assertEqual(st.noAnswer, nil, "every part was answered")
    assertEqual(st.notAsked, nil)
    -- a search with one query and no answer has no part to name
    assertTrue(Runner.Start('g-"Silver Harbor"'))
    server.pending = nil
    M.__fireTimers()
    assertEqual(Runner.State().noAnswer, "")
end))

test("query_part_words: neighbors are joined, a long list is cut, a list of searches names each", function()
    local function part(lo, hi, race, class) return { guild = "RUNT", minLevel = lo, maxLevel = hi, race = race, class = class } end
    assertEqual(Query.PartWords({ part(1, 20), part(21, 40), part(60, 60) }, true), "level 1 to 40, level 60")
    assertEqual(Query.PartWords({ part(60, 60, "Orc"), part(60, 60, "Troll", "Mage") }, true), "level 60 Orc, level 60 Troll Mage")
    local many = {}
    for i, race in ipairs({ "Orc", "Troll", "Tauren", "Undead", "Goblin" }) do many[i] = part(60, 60, race) end
    assertEqual(Query.PartWords(many, true), "level 60 Orc, level 60 Troll, level 60 Tauren and 2 more")
    assertEqual(Query.PartWords({ { guild = "RUNT" } }, true), "", "the whole search")
    assertEqual(Query.PartWords({ part(45), part(nil, 20) }, true), "level 45 and up, up to level 20")
    assertEqual(Query.PartWords({ { guild = "RUNT" }, { zone = "Durotar" } }, false), "Guild: RUNT, Zone: Durotar")
end)

test("runner_race_unlisted: a reply with a race the client's list lacks is not turned away for it", fresh(function()
    install(function() return { row("Kim", { raceStr = "Moonfolk" }) } end)
    assertTrue(Runner.Start({ minLevel = 60, maxLevel = 60, race = NS.Compat.Races()[1] }))
    reply()
    -- red under: a race word nobody can place read as another race, so the part is never answered however often it is tried
    assertFalse(Runner.State().waiting)
    assertEqual(#Runner.Results(), 1)
end))

test("runner_race_part: a reply of another race is not a race part's", fresh(function()
    local races = NS.Compat.Races()
    install(function() return { row("Kim", { raceStr = races[2] }) } end)
    assertTrue(Runner.Start({ minLevel = 60, maxLevel = 60, race = races[1] }))
    reply()
    -- red under: a judge that asks for level and class alone
    assertEqual(#Runner.Results(), 0)
    assertTrue(Runner.State().waiting)
end))

test("runner_restores_who_routing: a settled query puts SetWhoToUi back where Blizzard keeps it (BetterWho#1)", fresh(function()
    -- Blizzard keeps the flag true while its Who list shows and false otherwise (Retail WhoFrame's
    -- OnShow/OnHide, WoW Forever LFGWhoListFrame's), so once its query is settled the runner sets it back to
    -- whether that list is on screen.
    local name = T.forever and "LFGWhoListFrame" or "WhoFrame"
    local saved, shown = M[name], false
    M[name] = { IsVisible = function() return shown end }
    install(function() return { row("Zul") } end)
    assertTrue(Runner.Start("n-Zul"))
    assertEqual(server.toUi[#server.toUi], true, "the send asks for the reply on the list")
    reply()
    -- red under: the flag left true after the search (the issue)
    assertEqual(server.toUi[#server.toUi], false, "the reply settles the query; the list is shut, so chat")
    shown = true
    assertTrue(Runner.Start("n-Zul"))
    reply()
    assertEqual(server.toUi[#server.toUi], true, "with Blizzard's list open it stays true")
    shown = false
    assertTrue(Runner.Start("n-Zul"))
    server.pending = nil
    M.__fireTimers()
    assertEqual(server.toUi[#server.toUi], false, "a timeout settles it too")
    assertTrue(Runner.Continue())
    local n = #server.toUi
    Runner.Stop()
    assertEqual(#server.toUi, n + 1, "Stop puts it back")
    assertEqual(server.toUi[#server.toUi], false)
    Runner.Stop()
    Runner.Clear()
    assertEqual(#server.toUi, n + 1, "nothing outstanding, nothing written")
    M[name] = saved
end))

test("runner_foreign_reply_not_merged: a reply that cannot be the query's is recorded, never merged (M3 review)", fresh(function(heard)
    install(function(text)
        if text == "70" then return rowsNamed("Se", 50, { level = 70 }), 120 end
        return { row("Ona", { level = 71 }) }
    end)
    assertTrue(Runner.Start("70"))
    local first = server.pending
    assertTrue(Runner.Start("71"), "the player corrects the search before the first reply")
    local second = server.pending
    server.pending = first
    reply()
    -- red under: a runner that takes any reply while a query waits as that query's
    assertEqual(#Runner.Results(), 0, "the level-70 reply is not the level-71 search's")
    assertTrue(Runner.State().waiting, "the search still waits for its own reply")
    assertEqual(Runner.State().n, 1, "and nothing was planned from the wrong counts")
    assertTrue(Store.Person(Store.Key("Sea0")) ~= nil, "the stray rows are still sightings")
    server.pending = second
    reply()
    assertEqual(#Runner.Results(), 1, "its own reply is merged")
    assertEqual(Runner.Results()[1].name, "Ona")
    assertFalse(Runner.State().running, "and finishes the search")
    assertEqual(#heard.done, 1)
    -- a class part refuses rows of another class
    install(function() return { row("Kim", { filename = "WARRIOR" }) } end)
    assertTrue(Runner.Start({ minLevel = 60, maxLevel = 60, class = NS.Compat.ClassName("MAGE") }))
    reply()
    assertEqual(#Runner.Results(), 0, "warriors are not a mage search's reply")
    assertTrue(Runner.State().waiting)
    -- a class the client cannot name (a word the player typed) is not judged
    install(function() return { row("Kim", { filename = "WARRIOR" }) } end)
    assertTrue(Runner.Start("c-war 60"))
    reply()
    assertEqual(#Runner.Results(), 1, "an unrecognized class word takes the reply")
    -- an empty reply fits any query
    install(function() return {} end)
    assertTrue(Runner.Start("71"))
    reply()
    assertFalse(Runner.State().running, "an empty reply is the query's and ends it")
end))

test("runner_records_sightings", fresh(function()
    install(function() return { row("Zul", { fullGuildName = "Raiders", level = 42, area = "Orgrimmar" }) } end)
    assertTrue(Runner.Start("n-Zul"))
    reply()
    local p = Store.Person(Store.Key("Zul"))
    assertTrue(p ~= nil, "a /who result is a sighting")
    assertEqual(p.level, 42)
    assertEqual(p.guild, "Raiders")
    local n, s = 0, nil
    for sighting in Store.Sightings(Store.Key("Zul")) do n, s = n + 1, sighting end
    assertEqual(n, 1)
    assertEqual(s.source, "who")
    -- a reply nobody in Better Who asked for (Blizzard's Who list, another addon) is still recorded
    Runner.Clear()
    server.rows, server.total = { row("Kim") }, 1
    NS.addon.OnWhoListUpdate(NS.addon, "WHO_LIST_UPDATE")
    assertTrue(Store.Person(Store.Key("Kim")) ~= nil)
    assertEqual(#Runner.Results(), 0, "but it is not a search result")
end))

test("runner_idle: IsIdle and SearchText answer as State does, a preview included", fresh(function()
    local function agree(what, idle)
        local st = Runner.State()
        assertEqual(Runner.SearchText(), st.search, what)
        assertEqual(Runner.IsIdle(), not (st.search or st.running), what)
        assertEqual(Runner.IsIdle(), idle, what)
    end
    Runner.Clear()
    agree("nothing in hand", true)
    install(function() return { row("Zul") } end)
    assertTrue(Runner.Start("n-Zul"))
    agree("a query in flight", false)
    Runner.Preview({}, "n-Sample")
    agree("a sample laid over it", false)
    assertTrue(Runner.HidePreview())
    agree("an emptied sample over a running search", true)
    Runner.Preview(nil)
    agree("the search again", false)
    reply()
    agree("its results", false)
    Runner.Clear()
    agree("cleared", true)
end))

test("runner: refuses an empty search", fresh(function()
    install(function() return {} end)
    assertFalse(Runner.Start(nil))
    assertEqual(#server.sent, 0)
    assertFalse(Runner.Start({}))
    assertEqual(#server.sent, 0)
end))
