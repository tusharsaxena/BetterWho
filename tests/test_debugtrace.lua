-- tests/test_debugtrace.lua: what the debug trace says of each flow, that a repeat says nothing more, and that with
-- logging off nothing is written and no text is built (docs/debug-coverage/2026-12-28, whose DC-<n> each case names).
local T = _G.BW_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local T0 = 1800000000

-- An addon of its own, logged in, its clocks held at `w.clock`, a Horde player in Westfall, logging off. With `self` your
-- own character is read too.
local function world(self)
    local NS, m = T.enableAddon({ self = self, mock = function(m) m.RegionalUniqueNamesEnabled = function() return true end end })
    local w = { NS = NS, m = m, units = m.__units, fire = m.__fireEvent, ctx = m.__context, clock = 100, combat = false }
    local function stamp() return T0 + w.clock end
    NS.Inspect.now = function() return w.clock end
    NS.Inspect.stamp, NS.Capture.now, NS.CardData.now, NS.Groups.now = stamp, stamp, stamp, stamp
    NS.Print = function() end
    NS.WhoRunner.GAP = 0
    m.InCombatLockdown = function() return w.combat end
    w.ctx.zone, w.ctx.faction = "Westfall", "Horde"
    function w.timers(n) for _ = 1, n or 1 do m.__fireTimers() end end
    function w.person(name, over)
        local u = { name = name, realm = "Sunforge", guid = "Player-1-" .. name, level = 60, class = "Warrior",
            classToken = "WARRIOR", race = "Orc", sex = 2, faction = "Horde", items = {}, ilvl = 61, spec = 1482 }
        for k, v in pairs(over or {}) do u[k] = v end
        return u
    end
    function w.key(name) return NS.Store.Key(name .. " Sunforge", "Sunforge") end
    -- The lines `fn` writes with logging on, without their time, one string.
    function w.log(fn)
        NS.State.debug = true
        local buffer, out = NS.DebugLog.buffer, {}
        local before = #buffer
        fn()
        for i = before + 1, #buffer do
            out[#out + 1] = (buffer[i]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^.-| ", ""))
        end
        NS.State.debug = false
        return table.concat(out, "\n"), #out
    end
    -- Nothing `fn` does with logging off reaches the console.
    function w.silent(fn)
        local before = #NS.DebugLog.buffer
        fn()
        assertEqual(#NS.DebugLog.buffer, before, "with logging off nothing is written")
    end
    return w
end

local function case(name, fn, self)
    test(name, function()
        local w = world(self)
        fn(w, w.NS)
        w.NS.Window.Hide()
    end)
end

local function says(log, line) assertTrue(log:find(line, 1, true) ~= nil, "no line '" .. line .. "' in:\n" .. log) end

-- A /who server: `w.serve(rows, total)` is the answer to the next query, `w.reply()` brings it.
local function who(w)
    local rows, total = {}, 0
    w.m.C_FriendList = {
        SendWho = function(text) w.sent = text end, SetWhoToUi = function() end,
        GetNumWhoResults = function() return #rows, total end,
        GetWhoInfo = function(i) return rows[i] end,
    }
    function w.serve(n, all)
        rows, total = {}, all or n
        for i = 1, n do
            rows[i] = { fullName = "Al" .. string.char(97 + math.floor((i - 1) / 26), 97 + (i - 1) % 26) .. " Sunforge", fullGuildName = "",
                level = 1 + i % 60, raceStr = "Orc", classStr = "Warrior", filename = "WARRIOR", area = "Durotar", gender = 0 }
        end
    end
    function w.reply() w.NS.addon.OnWhoListUpdate(w.NS.addon, "WHO_LIST_UPDATE") end
end

-- ── the /who search (DC-1, DC-4) ─────────────────────────────────────────────────────────────

-- red under: a search that says nothing between its start and its end
case("debugtrace_who_search: a search over the cap says what it sent, what came, the split and how it ended", function(w, NS)
    who(w)
    local function play()
        w.serve(50, 90)
        NS.WhoRunner.Start("n-Al")
        w.reply()
        NS.WhoRunner.Stop()
    end
    w.silent(play)
    local log = w.log(play)
    says(log, '[Who] search: n-"Al" (1 queries)')
    says(log, '[Who] sent 1 of 1: n-"Al"')
    says(log, "[Who] reply: 50 rows of 90 listed, 50 people so far, split into 2, 2 queries left")
    says(log, "[Who] search over: 50 people, 1 of 3 queries sent, stopped=true, floor=false")
end)

-- red under: "nothing happened" with no reason in the log
case("debugtrace_who_refused: each search that does not start says why", function(w, NS)
    who(w)
    local Start = NS.WhoRunner.Start
    says(w.log(function() Start("") end), "[Who] search refused: no query")
    says(w.log(function() Start('g-"$myguild$"') end), "[Who] search refused: ")
    w.m.C_FriendList.SendWho = nil
    says(w.log(function() Start("n-Al") end), "[Who] not sent, the client takes no such query now: ")
    says(w.log(function() NS.WhoRunner.Continue() end), "[Who] Continue refused: no search is running")
    NS.SetByPath("enabled", false)
    says(w.log(function() Start("n-Al") end), "[Who] search refused: stood down")
    w.silent(function() Start("") end)
end)

case("debugtrace_who_wait: the gap, a lost reply, a late one and one that is someone else's", function(w, NS)
    who(w)
    NS.WhoRunner.GAP = 5
    local now = 10
    NS.WhoRunner.UseClock({ now = function() return now end })
    w.serve(3)
    NS.WhoRunner.Start("n-Al")
    w.reply()
    says(w.log(function() NS.WhoRunner.Start("z-Durotar") end), "[Who] held for the gap: 5 s to go")
    says(w.log(function() NS.WhoRunner.Continue() end), "[Who] Continue refused: inside the gap")
    now = 20
    NS.WhoRunner.Continue()
    says(w.log(function() w.timers() end), '[Who] no reply after 5 s: z-"Durotar"')
    says(w.log(function() w.reply() end), "[Who] late reply: 3 rows of 3 listed, 3 people so far")
    now = 30
    NS.WhoRunner.Start("60-60")
    says(w.log(function() w.reply() end), "[Who] a reply that is not 60's: 3 rows recorded only")
    NS.WhoRunner.Clear()
    says(w.log(function() w.reply() end), "[Who] a reply to no search of ours: 3 rows recorded only")
end)

-- red under: `WhoQuery.Format` in the arguments of a debug call, which ran with logging off (unsafe)
case("debugtrace_who_builds_nothing: a lost and a foreign reply write no query out again while logging is off", function(w, NS)
    who(w)
    w.serve(3)
    NS.WhoRunner.Start("60-60")
    local real, n = NS.WhoQuery.Format, 0
    NS.WhoRunner.State = function() return {} end   -- the window's own reads of the query are not the trace's
    NS.WhoQuery.Format = function(...) n = n + 1 return real(...) end
    w.silent(function() w.reply() w.timers() end)
    NS.WhoQuery.Format = real
    assertEqual(n, 0)
end)

case("debugtrace_who_guild: one's own guild says that the list was asked for and how it ended", function(w, NS)
    who(w)
    local real = NS.GuildRoster
    local rows
    NS.GuildRoster = setmetatable({ Covers = function() return true end, IsWhole = function() return true end,
        Read = function() return rows end }, { __index = real })
    NS.Compat.RequestGuildRoster = function() return true end
    local log = w.log(function() NS.WhoRunner.Start("g-Night") w.timers() end)
    says(log, "[Who] asking for the guild list")
    says(log, "[Who] no guild list: none came in 5 s")
    NS.Compat.RequestGuildRoster = function() return false end
    says(w.log(function() NS.WhoRunner.Start("g-Night") end), "[Who] no guild list: the client cannot be asked")
    rows = { { name = "Zul Sunforge", level = 60 } }
    NS.Compat.RequestGuildRoster = function() return true end
    says(w.log(function() NS.WhoRunner.Start("g-Night") NS.addon.OnGuildRosterUpdate(NS.addon, "GUILD_ROSTER_UPDATE") end),
        "[Who] guild list: 1 people (all)")
end)

-- ── who was seen (DC-5) ──────────────────────────────────────────────────────────────────────

-- red under: "I met them and they are not in my history" with no reason in the log
case("debugtrace_seen_target: a target is named, recorded or not and why, and the same one again is silent", function(w, NS)
    local function target(u)
        w.units.target = u
        return w.log(function() w.fire("PLAYER_TARGET_CHANGED") end)
    end
    local real = NS.Inspect.Request
    NS.Inspect.Request = function() end
    says(target(w.person("Zul")), "[Capture] target Zul Sunforge recorded")
    says(target(w.person("Zul")), "[Capture] target Zul Sunforge seen here lately")
    local _, n = w.log(function() for _ = 1, 100 do w.fire("PLAYER_TARGET_CHANGED") end end)
    assertEqual(n, 0, "nothing changed")
    says(target(w.person("Bram", { faction = "Alliance" })), "[Capture] target Bram Sunforge not recorded: the other faction")
    says(target(nil), "[Capture] target not recorded: no other player there, or their name cannot be read")
    NS.SetByPath("capture.zones", { "Westfall" })
    says(target(w.person("Zul")), "[Capture] target Zul Sunforge not recorded: nobody is recorded in this zone (Westfall)")
    NS.SetByPath("capture.world", false)
    says(target(w.person("Zul")), "[Capture] target not recorded: recording is off")
    w.silent(function() w.fire("PLAYER_TARGET_CHANGED") end)
    NS.Inspect.Request = real
end)

-- red under: a line for each nameplate of a crowd
case("debugtrace_seen_crowd: nameplates and /who rows say each reason once, a group one line a pass", function(w, NS)
    NS.SetByPath("capture.inspectNearby", false)
    local function crowd()
        for i = 1, 20 do
            w.units["nameplate" .. i] = w.person("Pl" .. string.char(96 + i), { faction = i > 10 and "Alliance" or "Horde" })
            w.fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. i)
        end
    end
    local log, n = w.log(crowd)
    says(log, "[Capture] nameplate not recorded: the other faction")
    assertEqual(n, 1, "one line for forty plates, not one each")
    n = select(2, w.log(function() for _ = 1, 100 do crowd() end end))
    assertEqual(n, 0)
    NS.SetByPath("capture.who", false)
    log, n = w.log(function() for _ = 1, 50 do NS.Capture.FromWho({ name = "Zul Sunforge", zone = "Durotar" }) end end)
    says(log, "[Capture] who not recorded: recording is off")
    assertEqual(n, 1)
    NS.InspectWhen.Reset()
    w.units.party1, w.units.party2 = w.person("Sefa"), w.person("Odo")
    w.ctx.inGroup, w.ctx.groupSize = true, 3
    log = w.log(NS.Capture.ScanGroup)
    says(log, "[Capture] group of 2 others: 2 recorded, 0 seen here lately")
    says(w.log(NS.Capture.ScanGroup), "[Capture] group of 2 others: 0 recorded, 2 seen here lately")
    n = select(2, w.log(function() for _ = 1, 100 do NS.Capture.ScanGroup() end end))
    assertEqual(n, 0)
end)

-- red under: "no other player there, or their name cannot be read" for a row that is there and reads well
case("debugtrace_seen_self: your own row in a /who answer is left out as your own character, said once", function(w, NS)
    local name, realm = NS.Compat.UnitCharacterName("player")
    local function own() return NS.Capture.FromWho({ name = name, realm = realm, level = 60, zone = "Westfall" }) end
    local before = NS.Capture.Counters().skipped
    local log, n = w.log(function() for _ = 1, 50 do assertEqual(own(), "skipped") end end)
    says(log, "[Capture] who not recorded: your own character")
    assertEqual(n, 1)
    assertEqual(NS.Capture.Counters().skipped, before + 50, "counted as before")
    says(w.log(function() NS.Capture.FromWho({}) end), "[Capture] who not recorded: no other player there")
    w.silent(own)
end)

-- ── what goes from the history (DC-6, DC-7) ──────────────────────────────────────────────────

-- `names` seen at `w.clock`, one sighting each.
local function seen(w, names)
    for _, name in ipairs(names) do
        w.NS.Store.Record({ name = name .. " Sunforge", guid = "Player-1-" .. name, level = 60, zone = "Westfall", source = "target",
            t = T0 + w.clock })
    end
end

-- red under: "my history got smaller" with no line for the prune
case("debugtrace_prune: a prune says once what it removed and what is left, and an idle one repeats nothing", function(w, NS)
    seen(w, { "Zul", "Bram" })
    NS.Store.SetNote(w.key("Bram"), "a word")
    local late = T0 + 86400 * 4000
    local log, n = w.log(function() NS.Store.Prune(late, 1000) end)
    says(log, "[Store] prune over: 1 people (0 to make room) and 2 sightings (0 to make room) removed, 1 people left")
    assertEqual(n, 1)
    says(w.log(function() NS.Store.Prune(late, 1000) end), "[Store] prune over: 0 people (0 to make room) and 0 sightings (0 to make room) removed, 1 people left")
    assertEqual(select(2, w.log(function() for _ = 1, 100 do NS.Store.Prune(late, 1000) end end)), 0)
    w.silent(function() NS.Store.Prune(late, 1000) end)
end)

-- red under: "my history got smaller, and I keep 90 days" with a line that says how many went and not that room was short
case("debugtrace_prune_room: a prune says how many went for want of room, by a cap and by the file's budget", function(w, NS)
    local Store = NS.Store
    local function days(names)   -- a day apart, the first the oldest
        for _, name in ipairs(names) do
            w.clock = w.clock + 86400
            seen(w, { name })
        end
    end
    local function run() while not Store.Prune(T0 + w.clock, 1000) do end end
    local function prune() return w.log(run) end
    days({ "Aone", "Btwo", "Cthree", "Dfour" })
    Store.PEOPLE_CAP = 3
    says(prune(), "[Store] prune over: 1 people (1 to make room) and 1 sightings (1 to make room) removed, 3 people left")
    Store.GLOBAL_CAP = 1
    says(prune(), "[Store] prune over: 0 people (0 to make room) and 2 sightings (2 to make room) removed, 3 people left")
    -- the three left are too old by now; of the four new ones the budget takes one sighting
    Store.PEOPLE_CAP, Store.GLOBAL_CAP = 30000, 150000
    w.clock = w.clock + 86400 * 400
    days({ "Efive", "Fsix", "Gseven", "Height" })
    Store.SIGHTINGS_FLOOR, Store.CONSTANT_BUDGET = 1, 21   -- four people weigh 16, the zone and the character one each
    says(prune(), "[Store] prune over: 3 people (0 to make room) and 2 sightings (1 to make room) removed, 4 people left")
    w.silent(run)
end)

-- red under: a file near its limit that no report shows
case("debugtrace_size: the report says how many people there are and how full the last prune found the file", function(w, NS)
    seen(w, { "Zul", "Bram" })
    local function line()
        for _, l in ipairs(NS.DebugLog:BuildDiagnostics().lines) do
            local text = tostring(type(l) == "table" and l[2] or l)
            if text:find("^history people=") then return text end
        end
    end
    assertEqual(line(), "history people=2; no prune has ended since the login")
    NS.Store.Prune(T0 + w.clock, 1000)
    -- two people of 4 and a sighting each, the zone and the character once
    assertEqual(line(), "history people=2; at the last prune sightings=2 constants=12 of 200000")
    NS.ToggleTestMode()
    assertEqual(line(), "history people=2; at the last prune sightings=2 constants=12 of 200000", "your own, in test mode too")
    NS.ToggleTestMode()
    NS.SetByPath("enabled", false)
    assertEqual(line(), nil, "stood down it is released")
end)

case("debugtrace_deleted: a sighting, a player and the history each say that they went, and a refusal why it did not", function(w, NS)
    local Store = NS.Store
    local function play()
        seen(w, { "Zul", "Bram" })
        Store.DeleteSighting(w.key("Zul"), T0 + w.clock)
        Store.Forget(w.key("Zul"))
        Store.SetNote(w.key("Bram"), "a word")
        NS.PageRows.Purge()
    end
    w.silent(play)
    local log = w.log(play)
    says(log, "[Store] one sighting of Zul Sunforge deleted")
    says(log, "[Store] forgot Zul Sunforge")
    says(log, "[Store] history purged, everyone=false: 1 people kept")
    NS.ToggleTestMode()
    says(w.log(function() NS.PageRows.Purge() end), "[Store] purge refused: test mode or a simulation is on")
    says(w.log(function() NS.StoreClean.Run() end), "[Store] clean-up refused: ")
    NS.ToggleTestMode()
    says(w.log(function() NS.StoreClean.Count() end), "[Store] clean-up counted: 0 sightings, 0 players")
    says(w.log(function() NS.StoreClean.Run() end), "[Store] clean-up removed: 0 sightings, 0 players")
end)

-- ── the windows (DC-8, DC-22) ────────────────────────────────────────────────────────────────

case("debugtrace_views: the window, a tab, a card and a window over it each say that they opened", function(w, NS)
    seen(w, { "Zul" })
    local key = w.key("Zul")
    local function play()
        NS.MainWindow.Open("history")
        NS.MainWindow.SelectTab("search")
        NS.MainWindow.ShowCard(key)
        NS.Popup.Show(key)
        NS.GearWindow.Open(key)
        NS.Popup.Hide()
        NS.SearchBuilder.Open()
        NS.Window.Hide()
        NS.Window.Frame():__fire("OnHide")   -- the client's; the fakes fire none
    end
    w.silent(play)
    NS.MainWindow.SelectTab("search")
    local log = w.log(play)
    says(log, "[UI] window shown (tab=search folded=false)")
    says(log, "[UI] tab search -> history")
    says(log, "[UI] tab history -> search")
    says(log, "[UI] card of Zul Sunforge")
    says(log, "[UI] full card of Zul Sunforge")
    says(log, "[UI] BetterWhoGear of Zul Sunforge: nothing to show")
    says(log, "[UI] search builder opened")
    says(log, "[UI] window closed")
    NS.MainWindow.Open()
    assertEqual(select(2, w.log(function() for _ = 1, 100 do NS.Window.Render() end end)), 0, "a repaint is no line")
end)

case("debugtrace_down: what is asked for while the addon is off says why nothing came", function(w, NS)
    NS.SetByPath("enabled", false)
    says(w.log(function() NS.Window.Show() end), "[State] refused while off: disabled")
    says(w.log(function() NS.Popup.Show("Zul Sunforge") end), "[State] refused while off: disabled")
    w.silent(function() NS.Window.Toggle() end)
end)

-- ── the reads of the history (DC-9, DC-19) ───────────────────────────────────────────────────

-- red under: an empty tab with no line for what its read found
case("debugtrace_reads: each tab says what its read found, once for its filters, and a timed re-read adds nothing", function(w, NS)
    seen(w, { "Zul", "Bram" })
    local function open(tab) NS.MainWindow.Open(tab) w.timers(3) end
    w.silent(function() open("history") end)
    local log = w.log(function()
        NS.HistoryTab.Set("search", "Zul")
        w.timers(3)
        open("insights")
        open("guilds")
    end)
    says(log, "[Reads] History: 1 players of 2 shown, 1 of 2 sightings")
    says(log, "[Reads] Insights: 2 players, 2 sightings of 2 shown")
    says(log, "[Reads] Guilds: 0 players in a guild")
    NS.MainWindow.Open("history")
    log = w.log(function() for _ = 1, 100 do NS.HistoryTab.Reload() w.timers(3) end end)
    assertTrue(log:find("[Reads]", 1, true) == nil, log)
end)

case("debugtrace_fight: both edges of a fight say whether the reads wait, and a read held says so once", function(w, NS)
    seen(w, { "Zul", "Bram" })
    NS.MainWindow.Open("history")
    w.timers(3)
    local real = NS.Reads.FitsOneStep
    local function edge(on)
        w.combat = on
        w.fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
    end
    says(w.log(function() edge(true) end), "[Combat] entered: large reads held=false")
    says(w.log(function() edge(false) end), "[Combat] left: large reads held=false")
    NS.Reads.FitsOneStep = function() return false end
    says(w.log(function() edge(true) end), "[Combat] entered: large reads held=true")
    local log = w.log(function()
        NS.HistoryTab.Set("search", "Zul")
        for _ = 1, 20 do NS.Window.Render() end
        NS.MainWindow.SelectTab("insights")
        NS.InsightsTab.Set("search", "Zul")
    end)
    says(log, "[Reads] History: held by the fight, its rows are of other filters")
    assertEqual(select(2, log:gsub("History: held", "")), 1)
    says(log, "[Reads] Insights: held by the fight, its figures are of other filters")
    w.silent(function() edge(false) edge(true) end)
    NS.Reads.FitsOneStep = real
end)

-- ── the inspects (DC-2, DC-13, DC-14, DC-24) ─────────────────────────────────────────────────

-- The client's answer to the inspect of `name`, read to its end.
local function answered(w, name)
    w.fire("INSPECT_READY", "Player-1-" .. name)
    w.fire("INSPECT_HONOR_UPDATE")
    w.timers(8)
    w.clock = w.clock + 5
end

local HELM = "|cffa335ee|Hitem:16963::::::::60:::::|h[Helm]|h|r"

-- red under: one line for each of the tries a read took, and none for the request
case("debugtrace_inspect: a request, its send and the end of its read are one line each", function(w, NS)
    w.m.SetAchievementComparisonUnit = nil
    local function play()
        w.units.target = w.person("Zul", { items = { [1] = HELM } })
        NS.Inspect.Request("target", true)
        w.timers()
        answered(w, "Zul")
    end
    w.silent(play)
    local log = w.log(play)
    says(log, "[Inspect] asked for by hand: Zul Sunforge")
    says(log, "[Inspect] sent for Zul Sunforge (by hand)")
    says(log, "[Inspect] read Zul Sunforge: stored, 1 tries, 0 slots pending")
    assertEqual(select(2, log:gsub("%[Inspect%]", "")), 3)
    log = w.log(function() NS.Inspect.Request("target", true) w.timers() w.timers() end)
    says(log, "[Inspect] no reply for Zul Sunforge")
end)

-- red under: a card that says the talents were not scanned, and a log that says "stored" and nothing of them
case("debugtrace_inspect_talents: the line of a read says whether the talents and the PvP figures came", function(w, NS)
    w.m.SetAchievementComparisonUnit = nil
    local function read(name, level, points, honor)
        w.m.__inspect = points and { trees = { { name = "Arms", icon = 1, points = points } } } or {}
        w.units.target = w.person(name, { items = { [1] = HELM }, level = level })
        return w.log(function()
            NS.Inspect.Request("target", true)
            w.timers()
            w.fire("INSPECT_READY", "Player-1-" .. name)
            if honor then w.fire("INSPECT_HONOR_UPDATE") end
            w.timers(12)
            w.clock = w.clock + 60
        end)
    end
    local real = NS.Compat.InspectPvP
    NS.Compat.InspectPvP = function() return { honor = 1 } end
    says(read("Zul", 60, 31, true), "slots pending, talents=read, pvp=true")
    says(read("Bram", 5, 0, true), "slots pending, talents=none spent, pvp=true")
    says(read("Sefa", 60, 0, false), "slots pending, talents=no answer, pvp=false")
    says(read("Odo", 60, nil, false), "slots pending, talents=no answer, pvp=false")
    NS.Compat.InspectPvP = real
end)

case("debugtrace_inspect_refused: what was not asked for, or waits, says why", function(w, NS)
    w.m.SetAchievementComparisonUnit = nil
    w.units.target = w.person("Bram", { faction = "Alliance" })
    says(w.log(function() NS.Inspect.Request("target", true) end), "[Inspect] not asked for by hand: the other faction")
    w.units.target = nil
    says(w.log(function() NS.Inspect.Request("target", true) end), "[Inspect] not asked for by hand: no other player there")
    w.units.target = w.person("Zul", { items = { [1] = HELM } })
    NS.Inspect.Request("target", true)
    w.timers()
    answered(w, "Zul")
    says(w.log(function() w.fire("PLAYER_TARGET_CHANGED") end), "[Inspect] target Zul Sunforge not inspected by itself: fresh")
    assertEqual(select(2, w.log(function() for _ = 1, 100 do w.fire("PLAYER_TARGET_CHANGED") end end)), 0)
    -- Blizzard's own window holds the queue, looked at every second
    local real = NS.Compat.IsInspectFrameShown
    NS.Compat.IsInspectFrameShown = function() return true end
    w.units.target = w.person("Sefa")
    local log = w.log(function() NS.Inspect.Request("target", true) w.timers(20) end)
    says(log, "[Inspect] 1 waiting: the client's own inspect window is open")
    assertEqual(select(2, log:gsub("waiting", "")), 1, "said once, not each second")
    NS.Compat.IsInspectFrameShown = real
    w.units.target = nil
    says(w.log(function() w.timers() end), "[Inspect] dropped Player-1-Sefa: gone")
end)

-- red under: `tostring` on the way to a line that logging off never writes (unsafe)
case("debugtrace_statistics: statistics that do not come say why", function(w, NS)
    local Compat, S = NS.Compat, NS.InspectStats
    Compat.HasStatistics = function() return true end
    Compat.StartComparison = function() return true end
    w.units.target = w.person("Zul")
    local function ask() w.clock = w.clock + 60 S.After("Player-1-Zul", "target", true) w.timers() end
    says(w.log(function() ask() w.timers() end), "[Inspect] statistics of Player-1-Zul: no reply")
    says(w.log(function() ask() S.OnComparison("set") end), "[Inspect] statistics of Player-1-Zul lost, asked again later: another comparison")
    S.Reset()
    says(w.log(function()
        ask()
        w.combat = true
        w.fire("INSPECT_ACHIEVEMENT_READY", "Player-1-Zul")
        w.combat = false
    end), "[Inspect] statistics of Player-1-Zul lost, asked again later: a fight")
    S.Reset()
    says(w.log(function() ask() w.units.target = nil w.fire("INSPECT_ACHIEVEMENT_READY", "Player-1-Zul") end),
        "[Inspect] statistics of Player-1-Zul lost: gone before the read ended")
    says(w.log(ask), "[Inspect] statistics of Player-1-Zul dropped: gone, or waited too long")
    w.units.target = w.person("Zul")
    Compat.StartComparison = function() return false end
    says(w.log(ask), "[Inspect] statistics of Player-1-Zul not asked for: the client takes no comparison now")
    w.silent(ask)
end)

-- ── your own character (docs/debug-coverage/2026-12-30: DC-1, DC-2, DC-3) ─────────────────────

-- Your own character's reads, played as the client's events ask for them, each long after the last.
local function ownReads(w)
    local Self = w.NS.Self
    w.NS.addon:CancelAllTimers()
    Self.Reset()
    return function(event, ...)
        w.clock = w.clock + 60
        w.fire(event or "PLAYER_LEVEL_UP", ...)
        w.timers(8)
    end
end

-- red under: the pending slots counted in the arguments of the debug call, which run with logging off (unsafe)
case("debugtrace_self_costs: a read of your own character counts no slots for a line that is not written", function(w, NS)
    local own, real, n = ownReads(w), NS.Inspect.Pending, 0
    own()
    NS.Inspect.Pending = function(slots) n = n + 1 return real(slots) end
    w.silent(own)
    assertEqual(n, 0, "nobody asked")
    w.log(own)
    NS.Inspect.Pending = real
    assertEqual(n, 1, "with logging on the line has its count")
end, true)

-- red under: one line for every read, which gear and skill events ask for again and again (noise)
case("debugtrace_self_quiet: reads of your own character that find the same are one line", function(w)
    local own = ownReads(w)
    local log, n = w.log(function() for _ = 1, 100 do own() end end)
    says(log, "[Inspect] read your own character: 1 tries, 0 slots pending")
    assertEqual(n, 1)
end, true)

-- red under: one line whether or not the game's skill list answered: a profession behind on your own card, and no word why
case("debugtrace_self_skills: a read of your own character says what the skill list gave, and counts nothing unasked", function(w)
    local own, READ = ownReads(w), "[Inspect] read your own character: 1 tries, 0 slots pending, skills="
    local stat, ranks = { [1519] = "265" }, { [356] = 290, [185] = 1 }
    w.m.GetStatistic = function(id) return stat[id] or "--" end
    says(w.log(own), READ .. "no list")
    w.m.C_SkillInfo = {
        GetNumSkillLines = function() return 2 end,
        GetSkillLineInfo = function(i) local id = ({ 356, 185 })[i] return { rank = ranks[id], skillID = id } end,
    }
    stat[1524] = "300"
    says(w.log(own), READ .. "2 (1 over the statistics)")
    ranks[356] = 291
    assertEqual(select(2, w.log(function() for _ = 1, 100 do own() end end)), 0, "a skill-up adds no line")
    stat[1519] = "291"
    says(w.log(own), READ .. "2 (0 over the statistics)")
    T.kit.installSecretValue(w.m)
    ranks[356] = T.secret(300)
    says(w.log(own), READ .. "1 (0 over the statistics)")
    -- with logging off nothing is counted: the list is walked once, to lay it over the statistics
    local real, walks = pairs, 0
    w.m.pairs = function(t) if t[185] == 1 then walks = walks + 1 end return real(t) end
    w.silent(own)
    assertEqual(walks, 0, "nobody asked")
    w.log(own)
    w.m.pairs = nil
    assertEqual(walks, 1, "with logging on the line has its count")
end, true)

-- red under: "I am not in my own history" with no reason in the log
case("debugtrace_self_held: a read of your own character that waits, is refused or keeps no sighting says why", function(w, NS)
    local own, Self = ownReads(w), NS.Self
    local function hundred() for _ = 1, 100 do own() end end
    w.combat = true
    says(w.log(hundred), "[Inspect] your own character waits: in combat")
    assertEqual(select(2, w.log(hundred)), 0, "said once")
    w.combat = false
    says(w.log(function() w.fire("PLAYER_REGEN_ENABLED") w.timers(8) end), "[Inspect] read your own character: ")
    NS.ToggleTestMode()
    local log = w.log(hundred)
    says(log, "[Inspect] your own character waits: test mode or a simulation")
    assertEqual(select(2, log:gsub("waits", "")), 1, log)
    NS.ToggleTestMode()
    w.timers(8)
    w.m.IsInGuild = function() return false end
    says(w.log(function() w.clock = w.clock + 60 w.fire("PLAYER_GUILD_UPDATE") w.timers() end),
        "[Inspect] your own character waits: the guild is not known yet")
    w.timers(8)
    local real = NS.Compat.OwnPlayer
    NS.Compat.OwnPlayer = function() return nil end
    says(w.log(own), "[Inspect] your own character not read: its name cannot be read yet")
    NS.Compat.OwnPlayer = real
    NS.SetByPath("capture.zones", { "Westfall" })
    log = w.log(hundred)
    says(log, "[Inspect] your own character: no sighting, nobody is recorded in this zone (Westfall)")
    assertEqual(select(2, log:gsub("no sighting", "")), 1, log)
    NS.SetByPath("capture.zones", {})
    log = w.log(function() NS.Store.Forget(Self.Key()) hundred() end)
    says(log, "[Inspect] your own character not read: forgotten until the next login")
    assertEqual(select(2, log:gsub("not read", "")), 1, log)
    w.silent(own)
end, true)

-- ── the group, its summary and the contacts (DC-15, DC-16, DC-17) ────────────────────────────

-- The player's party: `names` in party1.. order; and a loading screen into an instance, or out of one (nil).
local function party(w, ...)
    local names = { ... }
    for i = 1, 4 do w.units["party" .. i] = names[i] and w.person(names[i]) or nil end
    w.ctx.inGroup, w.ctx.inRaid, w.ctx.groupSize = #names > 0, false, #names > 0 and #names + 1 or 0
    w.fire("GROUP_ROSTER_UPDATE")
    w.timers()
end
local function go(w, name)
    w.ctx.inInstance, w.ctx.instanceType, w.ctx.instanceName, w.ctx.instanceMapID = name ~= nil, name and "party" or "none", name, name and 36
    w.fire("PLAYER_ENTERING_WORLD", false, false)
end

-- red under: a summary that never came, with no reason in the log
case("debugtrace_party: a run, its bosses and its summary say what happened, and why none came", function(w, NS)
    NS.InspectWhen.Reset()
    local function dungeon()
        party(w, "Zul", "Sefa")
        go(w, "Blackmaw Hold")
        w.clock = w.clock + 1800
        w.fire("ENCOUNTER_END", 5, "A boss", 1, 5, 1)
        w.fire("LFG_COMPLETION_REWARD")
    end
    local log = w.log(dungeon)
    says(log, "[Groups] 2 with you: 2 joined, 0 left")
    says(log, "[Party] run started: world, Westfall")
    says(log, "[Groups] now in Blackmaw Hold")
    says(log, "[Party] in Blackmaw Hold (dungeon)")
    says(log, "[Party] boss 5 down in Blackmaw Hold")
    says(log, "[Party] complete: Blackmaw Hold")
    says(log, "[Party] a summary of Blackmaw Hold is due: 2 people")
    says(log, "[Party] summary of Blackmaw Hold asked for: 2 people")
    says(log, "[Party] summary opened: 2 people")
    NS.PartySummary.Hide()
    log = w.log(function() go(w, nil) party(w) w.clock = w.clock + 120 w.timers(2) end)
    says(log, "[Party] out of Blackmaw Hold")
    says(log, "[Groups] 0 with you: 0 joined, 2 left")
    assertTrue(not log:find("group of 0", 1, true), log)
    log = w.log(function() party(w, "Odo") w.clock = w.clock + 5 party(w) w.clock = w.clock + 120 w.timers(2) end)
    says(log, "[Party] no summary of Westfall: nobody was with you for 2 minutes")
    assertEqual(select(2, w.log(function() for _ = 1, 100 do NS.Groups.Sync() end end)), 0)
    w.silent(dungeon)
end)

case("debugtrace_party_waits: a summary that waits says for what, once, and one with nothing to show why", function(w, NS)
    NS.Capture.ScanGroup = function() end
    says(w.log(function() NS.PartySummary.Reopen() end), "[Party] no summary to open again")
    party(w, "Zul", "Sefa")
    go(w, "Blackmaw Hold")
    w.clock, w.combat = w.clock + 1800, true
    says(w.log(function() w.fire("LFG_COMPLETION_REWARD") end), "[Party] a summary waits: a fight")
    assertEqual(select(2, w.log(function() for _ = 1, 50 do NS.PartyRun.Deliver() end end)), 0)
    w.combat = false
    NS.db.profile.party.dungeon = false
    says(w.log(function() NS.PartyRun.Deliver() end), "[Party] no summary of Blackmaw Hold: switched off for a dungeon")
    says(w.log(function() NS.PartySummary.Open({ start = 1, stop = 2, kind = "dungeon", members = {} }) end),
        "[Party] summary not opened: nobody of it is known")
end)

case("debugtrace_contacts: a contact is kept, or says why not, and never quotes a word of it", function(w, NS)
    local function whisper(name, flags) w.fire("CHAT_MSG_WHISPER", "secret plans", name, "", "", name, flags or "", 0, 0, "", 0, 1, "", 0) end
    local function play()
        whisper("Zul Sunforge")
        whisper("Sam", "GM")
        whisper("")
        NS.SetByPath("capture.zones", { "Westfall" })
        whisper("Zul Sunforge")
        NS.SetByPath("capture.zones", {})
    end
    w.silent(play)
    local log = w.log(play)
    says(log, "[Contact] whisper received: kept")
    says(log, "[Contact] whisper received: not kept, a game master")
    says(log, "[Contact] whisper received: not kept, your own character or a name that cannot be read")
    says(log, "[Contact] whisper received: not kept, nobody is recorded in this zone (Westfall)")
    assertEqual(select(2, w.log(function() for _ = 1, 100 do whisper("Zul Sunforge") end end)), 1, "a talk is one line")
    assertTrue(not log:find("secret plans", 1, true) and not log:find("Contact%] [^\n]*Zul"), "neither the words nor the name")
end)

-- ── the hooks and the ways in (DC-18, DC-20) ─────────────────────────────────────────────────

case("debugtrace_slash_who: a typed /who says whether it was taken over, and why not", function(w, NS)
    who(w)
    w.serve(3)
    says(w.log(function() NS.WhoHook.OnSlashWho("n-Al") end), "[Who] typed /who taken over")
    says(w.log(function() NS.WhoHook.OnSlashWho('g-"$myguild$"') end), "[Who] typed /who not sent: ")
    NS.SetByPath("hooks.who", false)
    says(w.log(function() NS.WhoHook.OnSlashWho("n-Al") end), "[Who] typed /who left to the game: the setting is off")
    NS.SetByPath("enabled", false)
    says(w.log(function() NS.WhoHook.OnSlashWho("n-Al") end), "[Who] typed /who left to the game: stood down")
    w.silent(function() NS.WhoHook.OnSlashWho("n-Al") end)
end)

case("debugtrace_who_list: Blizzard's list held off its event and let go are one line each", function(w, NS)
    local on, visible = true, false
    local frames = { list = { IsVisible = function() return visible end },
        events = { IsEventRegistered = function() return on end, RegisterEvent = function() on = true end,
            UnregisterEvent = function() on = false end } }
    NS.Compat.WhoListFrames = function() return frames end
    local log = w.log(function() for _ = 1, 50 do NS.WhoHook.Sync() end end)
    says(log, "[Who] the client's Who list held off its event")
    assertEqual(select(2, log:gsub("held off", "")), 1)
    visible = true
    says(w.log(function() NS.WhoHook.Sync() end), "[Who] the client's Who list has its event back")
end)

case("debugtrace_ways_in: a look-up, a shift-click and a card's button say what came of them", function(w, NS)
    NS.Capture.FromUnit = function() return "new" end
    says(w.log(function() NS.Hooks.LookUpTarget() end), "[Hooks] look up the target: no other player targeted")
    w.units.target = w.person("Zul")
    says(w.log(function() NS.Hooks.LookUpTarget() end), "[Hooks] look up Zul Sunforge from target")
    w.m.IsModifiedClick = function() return true end
    w.m.ChatFrameUtil = { GetActiveWindow = function() return {} end }
    local link = "player:Zul Sunforge:1:WHISPER"
    says(w.log(function() NS.Hooks.OnItemRef(link) end), "[Hooks] shift-click left to the game: a chat box or a name dialog is open")
    assertEqual(select(2, w.log(function() NS.Hooks.OnItemRef("item:123") end)), 0, "an item is no name")
    NS.SetByPath("hooks.shiftClick", false)
    says(w.log(function() NS.Hooks.OnItemRef(link) end), "[Hooks] shift-click left to the game: the setting is off")
    seen(w, { "Zul" })
    for _, action in ipairs({ "whisper", "invite", "friend", "ignore" }) do
        local log = w.log(function() NS.Card.Run(action, w.key("Zul")) end)
        says(log, "[UI] card button " .. action .. ": done=")
        assertEqual(log:find("Zul", 1, true), nil, action .. " names nobody")
    end
    says(w.log(function() NS.Card.Run("copy", w.key("Zul")) end), "[UI] card button copy for Zul Sunforge: done=")
    w.silent(function() NS.Hooks.LookUpTarget() NS.Hooks.OnItemRef(link) NS.Card.Run("whisper", w.key("Zul")) end)
end)

-- red under: a refused save that leaves its words there with no reason in the log
case("debugtrace_unsaved: a note or a tag refused over another history says so, and the report counts what is not saved", function(w, NS)
    local Hands = dofile("tests/save_box.lua")
    seen(w, { "Zul" })
    local key = w.key("Zul")
    local function counts()
        for _, l in ipairs(NS.DebugLog:BuildDiagnostics().lines) do
            local text = tostring(type(l) == "table" and l[2] or l)
            if text:find("^typed and not saved") then return text end
        end
    end
    assertEqual(counts(), "typed and not saved: notes=0 tags=0")
    NS.MainWindow.ShowCard(key)
    local card = NS.Window.Frame().cardHost.card
    local note, line = card.sections.note.box, card.tagLine
    Hands.type(note, "private words")
    assertEqual(counts(), "typed and not saved: notes=1 tags=0")
    NS.Card.OpenTagLine(line)
    Hands.type(line.box, "ninja looter")
    assertEqual(counts(), "typed and not saved: notes=1 tags=1")
    local own = NS.Store.Attach({})   -- with no repaint yet
    local function save()
        Hands.enter(note)
        Hands.enter(line.box)
    end
    w.silent(save)
    local log, n = w.log(save)
    says(log, "[Store] note on Zul Sunforge not saved: another history is in view")
    says(log, "[Store] tag on Zul Sunforge not saved: another history is in view")
    assertEqual(n, 2, log)
    NS.Store.Attach(own)
    log = w.log(save)
    says(log, "[Store] note on Zul Sunforge saved")
    says(log, "[Store] a tag added to Zul Sunforge")
    assertTrue(not log:find("not saved", 1, true) and not log:find("private", 1, true) and not log:find("ninja", 1, true), log)
    assertEqual(counts(), "typed and not saved: notes=0 tags=0")
end)

-- red under: another addon's button that does nothing, with no line for it
case("debugtrace_api: a card another addon asks for and does not get says why, without the name", function(w, NS)
    local open = NS.API.v1.OpenCard
    local log = w.log(function() open("|Kq1|k") open("") end)
    assertEqual(select(2, log:gsub("%[Hooks%] full card for another addon refused: no player's name", "")), 2, log)
    assertTrue(not log:find("Kq1", 1, true), log)
    NS.SetByPath("enabled", false)
    log = w.log(function() open("Zul Sunforge") end)
    says(log, "[Hooks] full card for another addon refused: stood down")
    assertTrue(not log:find("Zul", 1, true), log)
    w.silent(function() open("") open("Zul Sunforge") end)
end)

-- red under: an export that ends with no file, its reason on the window alone
case("debugtrace_export: an export that test mode or a simulation cuts across says that it was refused", function(w, NS)
    local st = {}
    assertEqual(select(2, w.log(function() for _ = 1, 100 do NS.Reads.SameWorld(st) end end)), 0, "one that goes on says nothing")
    NS.ToggleTestMode()
    says(w.log(function() NS.Reads.SameWorld(st) end), "[UI] export refused: test mode or a simulation came or went under it")
    w.silent(function() NS.Reads.SameWorld(st) end)
    NS.ToggleTestMode()
end)

-- ── what the player changes (DC-10, DC-11, DC-12) ────────────────────────────────────────────

case("debugtrace_settings: a list that is set is written out, not as a table's address", function(w, NS)
    says(w.log(function() NS.SetByPath("capture.zones", { "Westfall", "Durotar" }) end), "[Set] capture.zones = Westfall, Durotar")
    says(w.log(function() NS.SetByPath("capture.zones", {}) end), "[Set] capture.zones = none")
    w.silent(function() NS.SetByPath("capture.zones", { "Westfall" }) end)
end)

case("debugtrace_words: stars, tags, notes and the mark say what was done, never the player's own words", function(w, NS)
    seen(w, { "Zul" })
    local Store, key = NS.Store, w.key("Zul")
    local function play()
        Store.SetRating(key, 4)
        Store.SetRating(key, 0)
        Store.AddTag(key, "ninja looter", "bad")
        Store.RemoveTag(key, 1)
        Store.SetNote(key, "private words")
        Store.SetNote(key, "")
        Store.SetKept(key, true)
        Store.SetKept(key, false)
        Store.AddRoleTag(key, "TANK")
        Store.RemoveTag(key, 1)
    end
    w.silent(play)
    seen(w, { "Bram" })
    key = w.key("Bram")
    local log = w.log(play)
    for _, line in ipairs({ "Bram Sunforge rated 4 stars", "Bram Sunforge rated 0 stars", "a tag added to Bram Sunforge",
        "a tag taken off Bram Sunforge", "note on Bram Sunforge saved", "note on Bram Sunforge cleared",
        "always keep Bram Sunforge: true", "always keep Bram Sunforge: false", "role tag TANK added to Bram Sunforge" }) do
        says(log, "[Store] " .. line)
    end
    assertTrue(not log:find("private", 1, true) and not log:find("ninja", 1, true), log)
end)

case("debugtrace_saved: a saved search made, changed, run and deleted, and a run not compared says why", function(w, NS)
    who(w)
    w.serve(4)
    local Saved, id = NS.Saved, nil
    local log = w.log(function()
        id = Saved.Create("My secret plan", "n-Al").id
        Saved.Rename(id, "Another")
        Saved.Edit(id, "n-Bo")
        Saved.Run(id)
        w.reply()
        Saved.Run(id)
        NS.WhoRunner.Stop()
        Saved.Delete(id)
    end)
    for _, line in ipairs({ "#%d made", "#%d renamed", "#%d edited, its last run forgotten", "#%d runs", "run of #%d: 4 found, partial=false",
        "run of #%d not kept: stopped", "#%d deleted" }) do says(log, "[Saved] " .. line:format(id)) end
    assertTrue(not log:find("secret plan", 1, true), log)
    NS.SetByPath("enabled", false)
    says(w.log(function() Saved.Run(id) end), "[Saved] #" .. id .. " not run: no such search")
    local other = Saved.List()[1].id
    says(w.log(function() Saved.Run(other) end), "[Saved] #" .. other .. " not run: stood down")
    w.silent(function() Saved.Run(other) end)
end)

-- ── the tooltip, and every line's cost (DC-3, DC-23) ─────────────────────────────────────────

case("debugtrace_tooltip: a block that is not drawn says why, once for all the hovers", function(w, NS)
    local tip = w.m.GameTooltip
    NS.SetByPath("tooltip.enabled", true)
    local function hover() for _ = 1, 100 do NS.UnitTip.OnUnit(tip, { guid = "Player-1-Nobody" }) end end
    local before = NS.UnitTip.Counters().unknown
    hover()
    assertEqual(NS.UnitTip.Counters().unknown, before + 100)
    NS.SetByPath("tooltip.modifier", "alt")
    local log, n = w.log(hover)
    says(log, "[Tooltip] no block: it waits for its key: alt")
    assertEqual(n, 1)
    NS.SetByPath("tooltip.enabled", false)
    says(w.log(hover), "[Tooltip] no block: switched off")
    NS.SetByPath("tooltip.enabled", true)
    NS.SetByPath("tooltip.combat", false)
    w.combat = true
    says(w.log(hover), "[Tooltip] no block: switched off in a fight")
    w.silent(hover)
end)

-- red under: tostring, SafeToString, a format or a join in the arguments of a debug call, which run with logging off
test("debugtrace_costs: no debug call builds a text on its way to a console that is off", function()
    local bad = {}
    local pipe = assert(io.popen("ls core/*.lua settings/*.lua modules/*.lua"))
    for path in pipe:lines() do
        local fh = assert(io.open(path, "rb"))
        local src, at, lines = fh:read("*a"):gsub("\r", ""), 1, {}
        fh:close()
        for line in (src .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
        while true do
            local s, e = src:find("NS%.Debug%a*%b()", at)
            if not s then break end
            local call = src:sub(s, e):gsub('"[^"]*"', '""')
            local n = select(2, src:sub(1, s):gsub("\n", "")) + 1
            local guarded = false
            for i = math.max(1, n - 3), n do guarded = guarded or lines[i]:find("State%.debug") ~= nil end
            local builds = call:find("tostring%(") or call:find("SafeToString%(") or call:find("[fF]ormat%(")
                or call:find("concat%(") or call:gsub("%.%.%.", ""):find("..", 1, true)
            if builds and not guarded then bad[#bad + 1] = path .. ":" .. n end
            at = e + 1
        end
    end
    pipe:close()
    assertEqual(table.concat(bad, " "), "")
end)

-- ── the report (DC-21) ───────────────────────────────────────────────────────────────────────

case("debugtrace_report: the report says where a search, the /who hook, the reads and the tooltip stand", function(w, NS)
    who(w)
    w.serve(3)
    NS.WhoRunner.Start("n-Al")
    w.reply()
    seen(w, { "Zul" })
    NS.MainWindow.Open("history")
    w.timers(3)
    local function report()
        local out = {}
        for i, line in ipairs(NS.DebugLog:BuildDiagnostics().lines) do out[i] = type(line) == "table" and table.concat(line, " ") or line end
        return (table.concat(out, "\n"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    end
    local text = report()
    says(text, "who search running=false people=3 sent=1 of 1 stopped=false floor=false")
    says(text, "typed /who taken=false, the client's list held=false")
    says(text, "reads held by a fight=false History=4 of 4 players loading=false")
    says(text, "own character reading=false waiting=false forgotten=false")
    NS.Store.Forget(NS.Self.Key())
    NS.Self.Drop(NS.Self.Key())
    says(report(), "own character reading=false waiting=false forgotten=true")
    assertTrue(text:find("unit tooltip hook=[^\n]* unknown=%d") ~= nil, text)
    NS.SetByPath("enabled", false)
    assertTrue(report():find("who search", 1, true) == nil, "stood down it is released")
end)

-- red under: a dozen lines of notes and stars nobody gave, at each start of test mode
case("debugtrace_sample: the sample world is one line, not one for each thing it is made of", function(w, NS)
    local log = w.log(function() NS.ToggleTestMode() end)
    says(log, "[Test] sample world shown")
    assertTrue(not log:find("[Store]", 1, true) and not log:find("[Saved]", 1, true), log)
    local key = next(NS.TestData.Root().people)
    says(w.log(function() NS.Store.SetRating(key, 2) end), "rated 2 stars")
    NS.ToggleTestMode()
end)

case("debugtrace_secret: a name the game hides is no error and is in no line, with logging on", function(w, NS)
    T.kit.installSecretValue(w.m)
    local hidden = T.secret("Hiddenname")
    local log = w.log(function()
        w.units.target = w.person("Zul", { name = hidden })
        w.fire("PLAYER_TARGET_CHANGED")
        NS.Inspect.Request("target", true)
        w.fire("CHAT_MSG_WHISPER", "a word", hidden, "", "", hidden, "", 0, 0, "", 0, 1, "", 0)
        NS.UnitTip.OnUnit(w.m.GameTooltip, {})
    end)
    says(log, "[Capture] target not recorded: no other player there, or their name cannot be read")
    says(log, "[Contact] whisper received: not kept, your own character or a name that cannot be read")
    assertTrue(log:find("Hiddenname", 1, true) == nil, log)
end)
