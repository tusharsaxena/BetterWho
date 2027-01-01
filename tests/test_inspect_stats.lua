-- tests/test_inspect_stats.lua: modules/InspectStats.lua: the statistics read after an inspect: when they
-- are asked for, whose they are, what gives them up, and that the inspect itself never waits for them.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local Store, Inspect, IS = NS.Store, NS.Inspect, NS.InspectStats
local T0 = 1800000000
local HELM = "|cffa335ee|Hitem:19019::::::::60:::::|h[Crown]|h|r"
local A, B = "Player-1-0A", "Player-1-0B"
local addon = NS.addon
local BOSS = NS.STATISTICS.retail.bosses.category

local function unitRow(over)
    local u = { name = "Sefa", realm = "Argent Dawn", guid = A, level = 60, class = "Hunter", classToken = "HUNTER",
        race = "Troll", sex = 3, items = { [1] = HELM }, ilvl = 62, spec = 253,
        statistics = { [588] = "289", [98] = "1,204", [328] = "4,812g" } }
    for k, v in pairs(over or {}) do u[k] = v end
    return u
end

local function other() return unitRow{ name = "Zul", guid = B, statistics = { [588] = "7" } } end

-- Someone whose gear was read long ago: statistics are only kept behind an inspect.
local function inspectedOnce(u)
    Store.SetInspect({ name = u.name, realm = u.realm, guid = u.guid }, { t = T0 - 86400, ilvl = 60 })
    return u
end

local function statsOf(name) return Store.Statistics(Store.Key(name or "Sefa", "Argent Dawn")) end

local clock
local function tick(s) clock = clock + s end

local function fresh(fn)
    return function()
        local before = Store.Attach({})
        Inspect.Reset()
        IS.Reset()
        addon:CancelAllTimers()
        clock = 100
        local real = { now = Inspect.now, stamp = Inspect.stamp, combat = M.InCombatLockdown, step = IS.STEP }
        Inspect.now = function() return clock end
        Inspect.stamp = function() return T0 + clock end
        IS.STEP = 1000   -- a read is one frame's work, but where a case says otherwise
        local capture = NS.db.profile.capture
        local saved = capture.statistics
        M.__notified, M.__compared, M.__comparisonCleared, M.__statistics = {}, {}, 0, {}
        local ok, err = pcall(fn)
        for k in pairs(M.__units) do M.__units[k] = nil end
        M.AchievementFrame, M.__statistics = nil, {}
        Inspect.now, Inspect.stamp, M.InCombatLockdown, IS.STEP = real.now, real.stamp, real.combat, real.step
        capture.statistics = saved
        Inspect.Reset()
        IS.Reset()
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

-- Inspect the target and let the read end; the comparison is asked for on the next frame.
local function inspect(guid)
    Inspect.Request("target", true)
    Inspect.Pump()
    addon.OnInspectHonor(addon, "INSPECT_HONOR_UPDATE")
    addon.OnInspectReady(addon, "INSPECT_READY", guid or A)
    M.__fireTimers()
end

local function answer(guid) addon.OnStatisticsReady(addon, "INSPECT_ACHIEVEMENT_READY", guid) end

local function inCombat(on) M.InCombatLockdown = function() return on end end

test("inspect_stats: asked for once the inspect is over, read when the client names the player, let go", fresh(function()
    M.__units.target = unitRow()
    inspect()
    assertTrue(Store.Person(Store.Key("Sefa", "Argent Dawn")).inspect ~= nil, "the gear is stored first")
    assertEqual(Inspect.QueueState().inFlight, nil, "the inspect is over before the comparison")
    assertEqual(#M.__compared, 0)
    M.__fireTimers()
    assertEqual(M.__compared[1], "target")
    assertEqual(statsOf(), nil, "nothing before the answer")
    local cleared = M.__comparisonCleared
    answer(A)
    local s = statsOf()
    assertEqual(s.t, T0 + 100)
    assertEqual(s.values[588], 289)
    assertEqual(s.values[98], 1204)
    assertEqual(s.values[328], 48120000)
    assertEqual(s.values[107], nil, "-- is not stored")
    assertEqual(M.__comparisonCleared, cleared + 1, "the comparison is let go")
end))

test("inspect_stats: an alchemist's First Aid is stored without the Alchemy the client adds to it", fresh(function()
    M.__units.target = unitRow{ statistics = { [281] = "600", [1527] = "300" } }
    inspect()
    M.__fireTimers()
    answer(A)
    -- red under: the statistic stored as it comes
    assertEqual(statsOf().values[281], 300)
    assertEqual(statsOf().values[1527], 300)
end))

test("inspect_stats: only the player asked for: another GUID's answer and a secret one are not read", fresh(function()
    M.__units.target = unitRow()
    inspect()
    M.__fireTimers()
    -- red under: any ready event taken for ours
    answer(B)
    answer(T.secret(A))
    assertEqual(statsOf(), nil)
    assertEqual(statsOf("Zul"), nil)
    answer(A)
    assertEqual(statsOf().values[588], 289)
end))

test("inspect_stats: the unit holds someone else by the time the answer is in: nothing lands on anyone", fresh(function()
    M.__units.target = unitRow()
    inspect()
    M.__fireTimers()
    M.__units.target = other()
    answer(A)
    -- red under: a read by unit token
    assertEqual(statsOf(), nil)
    assertEqual(statsOf("Zul"), nil)
end))

test("inspect_stats: anyone else's comparison ends ours, is left alone, and ours gets another turn", fresh(function()
    M.__units.target = unitRow()
    inspect()
    M.__fireTimers()
    local cleared = M.__comparisonCleared
    IS.OnComparison("set")
    answer(A)
    assertEqual(statsOf(), nil, "their figures are not read")
    assertEqual(M.__comparisonCleared, cleared, "and theirs is not cleared")
    M.__fireTimers()
    assertEqual(#M.__compared, 1, "nor another asked for while theirs is up")
    IS.OnComparison("clear")
    tick(IS.RECHECK)
    M.__fireTimers()
    assertEqual(#M.__compared, 2, "once they are done the player's turn comes")
    answer(A)
    assertEqual(statsOf().values[588], 289)
end))

test("inspect_stats: our own calls are no takeover, through the hooks the client runs", fresh(function()
    M.__units.target = unitRow()
    local set = M.SetAchievementComparisonUnit
    M.SetAchievementComparisonUnit = function(unit)
        set(unit)
        M.__fireHooks({ name = "SetAchievementComparisonUnit", kind = "hooksecurefunc" }, unit)
    end
    local ok, err = pcall(function()
        inspect()
        M.__fireTimers()
        answer(A)
        -- red under: a hook that does not know its own call
        assertEqual(statsOf().values[588], 289)
        -- the same hook, called by someone else
        tick(Inspect.TTL + 1)
        inspect()
        tick(IS.SPACING)
        M.__fireTimers()
        assertEqual(#M.__compared, 2)
        local lost = IS.Counters().lost
        M.SetAchievementComparisonUnit("focus")
        assertEqual(IS.Counters().lost, lost + 1)
    end)
    M.SetAchievementComparisonUnit = set
    if not ok then error(err, 0) end
end))

test("inspect_stats: the achievement window holds everything: no start, no read, no clear", fresh(function()
    M.__units.target = unitRow()
    local shown = true
    M.AchievementFrame = { IsShown = function() return shown end }
    inspect()
    M.__fireTimers()
    assertEqual(#M.__compared, 0, "not while it is open")
    shown = false
    tick(IS.RECHECK)
    M.__fireTimers()
    assertEqual(#M.__compared, 1)
    -- opened between the question and the answer
    shown = true
    local cleared = M.__comparisonCleared
    answer(A)
    assertEqual(statsOf(), nil)
    -- red under: a release that empties the comparison the player is looking at
    assertEqual(M.__comparisonCleared, cleared)
end))

test("inspect_stats: out of combat alone, and after it the player's turn comes", fresh(function()
    M.__units.target = unitRow()
    inspect()
    inCombat(true)
    M.__fireTimers()
    assertEqual(#M.__compared, 0)
    inCombat(false)
    addon.OnStatisticsRegen(addon, "PLAYER_REGEN_ENABLED")
    M.__fireTimers()
    assertEqual(#M.__compared, 1)
    -- combat between the question and the answer
    inCombat(true)
    answer(A)
    assertEqual(statsOf(), nil)
    M.__units.party1 = inspectedOnce(other())
    IS.After(B, "party1")
    inCombat(false)
    tick(IS.KEEP)
    addon.OnStatisticsRegen(addon, "PLAYER_REGEN_ENABLED")
    M.__fireTimers()
    M.__fireTimers()
    -- red under: one asked for by hand dropped for a long fight
    assertEqual(table.concat(M.__compared, " "), "target target", "the one asked for by hand still gets their turn")
    answer(A)
    for _ = 1, 3 do M.__fireTimers() end
    assertEqual(#M.__compared, 2, "one asked for by nobody waited too long and is dropped")
end))

test("inspect_stats: one asked for by hand goes before those who wait, and no crowd pushes them out", fresh(function()
    inCombat(true)
    for i = 1, IS.QUEUE_CAP + 5 do
        IS.After("Player-1-1" .. i, "raid" .. i)
        if i == 3 then IS.After(A, "target", true) end
    end
    assertEqual(IS.Counters().queued, IS.QUEUE_CAP)
    M.__units.target = unitRow()
    inCombat(false)
    addon.OnStatisticsRegen(addon, "PLAYER_REGEN_ENABLED")
    M.__fireTimers()
    -- red under: the oldest dropped from a full queue, whoever asked
    assertEqual(M.__compared[1], "target")
end))

test("inspect_stats: no answer in time is given up, and the next player asked for", fresh(function()
    M.__units.target = unitRow()
    inspect()
    M.__fireTimers()
    M.__units.party1 = inspectedOnce(other())
    IS.After(B, "party1")
    local timeouts, cleared = IS.Counters().timeouts, M.__comparisonCleared
    tick(IS.READY_TIMEOUT)
    M.__fireTimers()
    assertEqual(IS.Counters().timeouts, timeouts + 1)
    assertTrue(M.__comparisonCleared > cleared)
    assertEqual(M.__compared[2], "party1")
    answer(A)
    assertEqual(statsOf(), nil, "the late answer is nobody's")
    answer(B)
    assertEqual(statsOf("Zul").values[588], 7)
end))

test("inspect_stats: off with its switch, and not again inside the inspect's TTL", fresh(function()
    M.__units.target = unitRow()
    NS.db.profile.capture.statistics = false
    inspect()
    M.__fireTimers()
    assertEqual(#M.__compared, 0, "the switch is off")
    NS.db.profile.capture.statistics = nil
    IS.After(A, "target")
    M.__fireTimers()
    assertEqual(#M.__compared, 1, "a profile from before the switch counts as on")
    answer(A)
    tick(Inspect.TTL - 1)
    IS.After(A, "target")
    M.__fireTimers()
    assertEqual(#M.__compared, 1, "read less than a TTL ago")
    tick(2)
    IS.After(A, "target")
    M.__fireTimers()
    assertEqual(#M.__compared, 2)
end))

-- An inspect whose statistics went unread: the switch was off meanwhile.
local function gearOnly(guid)
    NS.db.profile.capture.statistics = false
    inspect(guid)
    M.__fireTimers()
    NS.db.profile.capture.statistics = true
end

test("inspect_stats: an inspect by hand reads them again however new they are, an automatic one does not", fresh(function()
    M.__units.target = unitRow()
    inspect()
    M.__fireTimers()
    answer(A)
    assertEqual(statsOf().values[588], 289)
    M.__units.target.statistics[588] = "290"
    tick(60)
    -- red under: the TTL held against a manual inspect
    inspect()
    M.__fireTimers()
    assertEqual(#M.__compared, 2)
    answer(A)
    assertEqual(statsOf().values[588], 290)
    -- the same read, of an inspect nobody asked for by hand
    tick(60)
    addon.OnInspectReady(addon, "INSPECT_READY", A)
    for _ = 1, 3 do M.__fireTimers() end
    assertEqual(#M.__compared, 2)
    -- a click while an automatic inspect is on its way counts as by hand
    tick(Inspect.TTL)
    M.__units.party1 = inspectedOnce(other())
    Inspect.Request("party1", false)
    Inspect.Pump()
    IS.After(B, "party1")
    Store.SetStatistics({ name = "Zul", realm = "Argent Dawn", guid = B }, { t = T0 + clock, values = { [588] = 1 } })
    assertEqual(Inspect.Request("party1", true), "queued")
    addon.OnInspectHonor(addon, "INSPECT_HONOR_UPDATE")
    addon.OnInspectReady(addon, "INSPECT_READY", B)
    for _ = 1, 3 do M.__fireTimers() end
    assertEqual(M.__compared[3], "party1")
end))

test("inspect_stats: a target whose gear is fresh has them read when none are stored, without another inspect", fresh(function()
    M.__units.target = unitRow()
    gearOnly()
    assertEqual(#M.__compared, 0)
    local asked = #M.__notified
    -- red under: a fresh inspect that ends the request there
    assertEqual(Inspect.Request("target", false), "fresh")
    M.__fireTimers()
    assertEqual(#M.__compared, 1)
    assertEqual(#M.__notified, asked, "the gear is not read again")
    -- nobody answers: not again at every target swap
    tick(IS.READY_TIMEOUT)
    M.__fireTimers()
    Inspect.Request("target", false)
    M.__fireTimers()
    assertEqual(#M.__compared, 1)
    tick(IS.RETRY)
    Inspect.Request("target", false)
    M.__fireTimers()
    assertEqual(#M.__compared, 2)
    answer(A)
    assertEqual(statsOf().values[588], 289)
    tick(IS.RETRY)
    Inspect.Request("target", false)
    M.__fireTimers()
    assertEqual(#M.__compared, 2, "stored: the TTL holds")
end))

test("inspect_stats: someone read before the boss kills were gets another turn at once, and only one", fresh(function()
    M.__units.target = unitRow()
    inspect()
    M.__fireTimers()
    answer(A)
    local key = Store.Key("Sefa", "Argent Dawn")
    Store.Person(key).stats.rev = nil   -- as an earlier version stored it
    tick(IS.RETRY)
    local asked = #M.__notified
    -- red under: an hour's wait for a figure the first read never asked about
    assertEqual(Inspect.Request("target", false), "fresh")
    M.__fireTimers()
    assertEqual(#M.__compared, 2)
    assertEqual(#M.__notified, asked, "the gear is not read again")
    -- an answer that never comes is not asked for at every target swap
    tick(IS.READY_TIMEOUT)
    M.__fireTimers()
    Inspect.Request("target", false)
    M.__fireTimers()
    assertEqual(#M.__compared, 2)
    tick(IS.RETRY)
    Inspect.Request("target", false)
    M.__fireTimers()
    answer(A)
    assertEqual(#M.__compared, 3)
    assertEqual(Store.Person(key).stats.rev, NS.STATISTICS_REV)
    tick(IS.RETRY)
    Inspect.Request("target", false)
    M.__fireTimers()
    assertEqual(#M.__compared, 3, "once: no boss kill answered or not")
end))

test("inspect_stats: neither the switches off nor combat ask for a fresh target's", fresh(function()
    M.__units.target = unitRow()
    gearOnly()
    local capture = NS.db.profile.capture
    local was = capture.inspect
    capture.inspect = false
    Inspect.Request("target", false)
    capture.inspect = was
    M.__fireTimers()
    inCombat(true)
    Inspect.Request("target", false)
    inCombat(false)
    capture.statistics = false
    Inspect.Request("target", false)
    M.__fireTimers()
    assertEqual(#M.__compared, 0)
end))

test("inspect_stats: a nearby player with fresh gear and none stored takes the nearby turn for them alone", fresh(function()
    local cap = NS.db.profile.capture
    local cities = cap.cities
    cap.cities = "all"   -- the suite stands in a capital
    M.__units.target = unitRow()
    gearOnly()
    M.__units.nameplate1, M.__units.target = M.__units.target, nil
    local asked = #M.__notified
    Inspect.Nearby("nameplate1")
    assertEqual(Inspect.QueueState().nearby, 1)
    tick(Inspect.NEARBY_SPACING)
    for _ = 1, 2 do M.__fireTimers() end
    assertEqual(M.__compared[1], "nameplate1")
    assertEqual(#M.__notified, asked, "the gear is not read again")
    answer(A)
    assertEqual(statsOf().values[588], 289)
    Inspect.Nearby("nameplate1")
    assertEqual(Inspect.QueueState().nearby, 0, "nothing left to ask for")
    cap.cities = cities
end))

test("inspect_stats: the boss kills are asked for by id, on Retail listed once, a few a frame", fresh(function()
    local ids = T.forever and { 1092, 1093, 1094, 1095, 1096, 1098, 6137, 63593 } or { 5001, 5002, 5003, 5004, 5005, 5006, 5007, 5008 }
    local list, values = {}, { [588] = "289", [15329] = "9" }
    for i, id in ipairs(ids) do
        list[i] = { id, "Boss " .. i .. " kills (Somewhere)" }
        values[id] = tostring(i)
    end
    list[9] = { 15329, "Has Died" }
    M.__statistics = { [BOSS] = list }
    M.__units.target = unitRow{ statistics = values }
    IS.STEP = 10
    local listed, real = 0, M.GetAchievementInfo
    M.GetAchievementInfo = function(id, i)
        if i then listed = listed + 1 end
        return real(id, i)
    end
    local once = T.forever and 0 or 9
    local ok, err = pcall(function()
        inspect()
        M.__fireTimers()
        answer(A)
        assertEqual(statsOf(), nil, "more than one frame's work")
        local frames = 1
        while not statsOf() and frames < 20 do
            M.__fireTimers()
            frames = frames + 1
        end
        assertTrue(frames > 2 and frames < 10, "frames: " .. frames)
        -- red under: what the game's own statistics window hides left out, on WoW Forever every boss
        assertEqual(statsOf().values[ids[1]], 1)
        assertEqual(statsOf().values[ids[8]], 8)
        assertEqual(statsOf().values[15329], nil, "no boss's kills: its title names no place")
        assertEqual(listed, once)
        assertEqual(IS.Counters().bosses .. "/" .. IS.Counters().listed, T.forever and "8/34" or "8/8")
        -- red under: a list made for every player
        M.__units.party1 = inspectedOnce(other())
        IS.After(B, "party1")
        for _ = 1, 3 do M.__fireTimers() end
        tick(IS.SPACING)
        M.__fireTimers()
        answer(B)
        for _ = 1, 8 do M.__fireTimers() end
        assertEqual(statsOf("Zul").values[588], 7)
        assertEqual(listed, once)
        assertEqual(IS.Counters().bosses, 0, "the last read's")
    end)
    M.GetAchievementInfo = real
    if not ok then error(err, 0) end
end))

test("inspect_stats: the whole list is asked once each, no more than a step's worth a frame, in three frames at most", fresh(function()
    local statistics = { [588] = "289", [840] = "17", [839] = "26", [105] = "8", [931] = "20" }
    M.__units.target = unitRow{ statistics = statistics }
    local real, asked, frame, most = M.GetComparisonStatistic, {}, 0, 0
    M.GetComparisonStatistic = function(id)
        asked[id], frame = (asked[id] or 0) + 1, frame + 1
        return real(id)
    end
    local frames = 0
    local ok, err = pcall(function()
        inspect()
        M.__fireTimers()
        answer(A)
        repeat
            frames, most, frame = frames + 1, math.max(most, frame), 0
            M.__fireTimers()
        until statsOf() or frames > 10
        most = math.max(most, frame)
        for _, id in ipairs(NS.Statistics.IDs()) do assertEqual(asked[id], 1, "statistic " .. id) end
        -- red under: a figure of the window's own sections never asked for, or the longer list read in one frame
        assertTrue(most <= IS.STEP and frames <= 3, most .. " a frame, " .. frames .. " frames")
        assertEqual(statsOf().values[105], T.forever and 8 or nil)
        assertEqual(statsOf().values[931], T.forever and 20 or nil)
        assertEqual(statsOf().rev, 3)
    end)
    M.GetComparisonStatistic = real
    if not ok then error(err, 0) end
end))

test("inspect_stats: a takeover in the middle of the read stores none of it", fresh(function()
    M.__units.target = unitRow()
    IS.STEP = 5
    inspect()
    M.__fireTimers()
    answer(A)
    IS.OnComparison("set")
    for _ = 1, 10 do M.__fireTimers() end
    assertEqual(statsOf(), nil)
end))

test("inspect_stats: Forget and Purge hold against an answer still on its way", fresh(function()
    for _, how in ipairs({ "Forget", "Purge" }) do
        tick(60)
        M.__units.target = unitRow()
        inspect()
        tick(IS.SPACING)
        M.__fireTimers()
        Store[how](Store.Key("Sefa", "Argent Dawn"))
        answer(A)
        for _ = 1, 4 do M.__fireTimers() end
        -- red under: the person stored again, with their statistics and nothing else
        assertEqual(Store.Person(Store.Key("Sefa", "Argent Dawn")), nil, how)
    end
    assertEqual(#M.__compared, 2)
end))

test("inspect_stats: secret answers are skipped one by one, and a client without the API is never asked", fresh(function()
    M.__units.target = unitRow{ statistics = { [588] = T.secret("289"), [98] = "12" } }
    inspect()
    M.__fireTimers()
    answer(A)
    assertEqual(statsOf().values[588], nil)
    assertEqual(statsOf().values[98], 12)
    local real = M.GetComparisonStatistic
    M.GetComparisonStatistic = nil
    M.__units.party1 = other()
    IS.After(B, "party1")
    M.__fireTimers()
    M.GetComparisonStatistic = real
    assertEqual(#M.__compared, 1)
end))

test("inspect_stats: the stand-down lets the comparison go and forgets who waited", function()
    local iNS, _, m = T.enableAddon()
    m.__units.target = unitRow()
    iNS.InspectStats.After(A, "target")
    m.__fireTimers()
    assertEqual(#m.__compared, 1)
    local cleared = m.__comparisonCleared
    iNS.SetByPath("enabled", false)
    assertEqual(m.__comparisonCleared, cleared + 1)
    iNS.InspectStats.After(A, "target")
    assertEqual(iNS.InspectStats.Counters().queued, 0)
end)

-- ── Blizzard's comparison panel ──────────────────────────────────────────────────────────────

-- Blizzard's panel as far as this needs it: it hears the answer from the moment its addon loads.
local function panel()
    local f = { on = true }
    function f.IsEventRegistered(_, e) return e == "INSPECT_ACHIEVEMENT_READY" and f.on end
    function f.UnregisterEvent(_, e) if e == "INSPECT_ACHIEVEMENT_READY" then f.on = false end end
    function f.RegisterEvent(_, e) if e == "INSPECT_ACHIEVEMENT_READY" then f.on = true end end
    M.AchievementFrameComparison = f
    return f
end

-- Inspect the target and let the comparison be asked for, a frame later.
local function ask()
    inspect()
    M.__fireTimers()
    assertEqual(#M.__compared > 0, true, "asked")
end

local function withPanel(fn)
    return fresh(function()
        local ok, err = pcall(fn)
        IS.Reset()
        M.AchievementFrameComparison = nil
        if not ok then error(err, 0) end
    end)
end

test("inspect_stats_panel: Blizzard's comparison panel does not hear our answers, late ones neither", withPanel(function()
    local f = panel()
    M.__units.target = unitRow()
    ask()
    -- red under: the panel left listening (GetCategoryNumAchievements("summary") raised at each answer)
    assertEqual(f.on, false)
    answer(A)
    assertEqual(f.on, false, "the same event reaches the panel after us")
    tick(IS.READY_TIMEOUT + 1)
    M.__fireTimers()
    assertEqual(f.on, false, "an answer may still come")
end))

test("inspect_stats_panel: it hears again once someone else compares, and at a stand-down", withPanel(function()
    local f = panel()
    M.__units.target = unitRow()
    ask()
    IS.OnComparison("set")
    assertEqual(f.on, true, "the player's own comparison")
    IS.Reset()
    ask()
    assertEqual(f.on, false)
    IS.Reset()
    assertEqual(f.on, true, "a stand-down")
end))

test("inspect_stats_panel: one that loads while an answer is due is quiet too, one for a comparison is not", withPanel(function()
    M.__units.target = unitRow()
    ask()
    local f = panel()
    addon.OnStatisticsAddonLoaded(addon, "ADDON_LOADED", "Blizzard_Other")
    assertEqual(f.on, true)
    addon.OnStatisticsAddonLoaded(addon, "ADDON_LOADED", "Blizzard_AchievementUI")
    assertEqual(f.on, false)
    IS.OnComparison("set")
    addon.OnStatisticsAddonLoaded(addon, "ADDON_LOADED", "Blizzard_AchievementUI")
    assertEqual(f.on, true)
end))

test("inspect_stats_panel: one that did not listen is not made to", withPanel(function()
    local f = panel()
    f.on = false
    M.__units.target = unitRow()
    ask()
    IS.Reset()
    assertEqual(f.on, false)
end))
