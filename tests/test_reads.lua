-- tests/test_reads.lua: modules/Reads.lua and what the three tabs do with it (performance-§13): a large history
-- is read a step a frame by the library's stepper, waits out a fight and says so, and stops off screen.
local T = _G.BW_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local PAUSED = { history = "Your history shows when the fight ends.", insights = "Your figures show when the fight ends.",
    guilds = "Your guilds show when the fight ends." }
local TABS = { "history", "insights", "guilds" }

local function settle(m)
    for _ = 1, 400 do if m.__fireTimers() == 0 then return end end
    error("the timers never ran out", 0)
end

-- A fresh addon with six people in its history, one of them without a guild, and a walk of one person a step
-- (`small`: the history fits one step). `now` moves by m.__skip(seconds).
local function world(small)
    local iNS, m = T.enableAddon()
    local now = os.time()
    m.time = function(t) if t then return os.time(t) end return now end
    m.__skip = function(s) now = now + s end
    settle(m)
    for i, name in ipairs({ "Anna", "Berta", "Clara", "Dora", "Emma" }) do
        iNS.Store.Record{ name = name, realm = "Realm", level = 50 + i, guild = i > 2 and "Alpha" or "RUNT", race = "Human",
            class = "ROGUE", zone = "Westfall", source = "who", t = now - i * 60 }
    end
    iNS.Store.Record{ name = "Fay", realm = "Realm", level = 20, guild = "", race = "Human", class = "MAGE",
        zone = "Westfall", source = "who", t = now - 900 }
    settle(m)
    if not small then iNS.Store.CHUNK_PEOPLE = 1 end
    -- every person a walk reads, whichever walk it is
    local walked = { n = 0 }
    for _, name in ipairs({ "Walker", "PeopleWalker", "StatsWalker" }) do
        local make = iNS.Store[name]
        iNS.Store[name] = function(...)
            local w = make(...)
            local step = w.Step
            w.Step = function(...) walked.n = walked.n + 1 return step(...) end
            walked.made = (walked.made or 0) + 1
            return w
        end
    end
    return iNS, m, walked
end

-- The client's order: the first edge comes before the lockdown, the second after it.
local function fight(m, on)
    if on then
        m.__fire("PLAYER_REGEN_DISABLED")
        m.InCombatLockdown = function() return true end
    else
        m.InCombatLockdown = function() return false end
        m.__fire("PLAYER_REGEN_ENABLED")
    end
end

local TAB = { history = "HistoryTab", insights = "InsightsTab", guilds = "GuildsTab" }
local function loading(iNS, tab) return iNS[TAB[tab]].Loading() end
local function result(iNS, tab) return iNS[TAB[tab]].Result() end
local function pane(iNS, tab) return iNS.Window.Frame().panes[tab] end

-- What the tab's pane says while it waits, or nil.
local function words(iNS, tab)
    local p = pane(iNS, tab)
    local host = tab == "history" and p.listHost or tab == "insights" and p.scroll or p.listView.host
    local ls = host.loading
    return ls and ls:IsShown() and ls.label:GetText() or nil
end

-- The rows on show, "" for none.
local function rows(iNS)
    local out = {}
    for _, it in ipairs(pane(iNS, "history").items) do if it.row then out[#out + 1] = it.row.name end end
    return table.concat(out, ",")
end

for _, tab in ipairs(TABS) do
    test("reads: a large history is never read in the frame that asked, and the pane says it reads: " .. tab, function()
        local iNS, m, walked = world()
        iNS.MainWindow.Open(tab)
        -- red under: a tab that takes its first step inside its paint
        assertEqual(walked.n, 0, "no step in the paint")
        -- red under: a waiting pane with a note of its own instead of W.LoadingState
        assertEqual(words(iNS, tab), "Reading your sightings...")
        settle(m)
        assertTrue(walked.n > 3, "read in steps")
        assertFalse(loading(iNS, tab))
        assertEqual(words(iNS, tab), nil, "the repaint with the rows took the words down")
    end)

    test("reads: a history that fits one step is read in the paint, in a fight too: " .. tab, function()
        local iNS, m = world(true)
        fight(m, true)
        iNS.MainWindow.Open(tab)
        -- red under: a small history left to the stepper, which waits out the fight
        assertTrue(result(iNS, tab) ~= nil, "read at once")
        assertEqual(words(iNS, tab), nil)
    end)

    test("reads: opened in a fight a large history waits for its end, and says so: " .. tab, function()
        local iNS, m, walked = world()
        fight(m, true)
        iNS.MainWindow.Open(tab)
        for _ = 1, 30 do m.__fireTimers() end
        -- red under: a stepper of the addon's own, which steps through a fight
        assertEqual(walked.n, 0, "nothing read in the fight")
        assertEqual(words(iNS, tab), "Paused while you are in combat. " .. PAUSED[tab])
        assertEqual(iNS.Window.Frame().foot.left:GetText(), "Paused while you are in combat.", "the footer")
        fight(m, false)
        assertEqual(words(iNS, tab), "Reading your sightings...", "the words follow the fight's end")
        settle(m)
        assertTrue(result(iNS, tab) ~= nil, "it lands after the fight")
        assertEqual(words(iNS, tab), nil)
    end)

    test("reads: a fight that starts in the middle of a read holds it where it is: " .. tab, function()
        local iNS, m, walked = world()
        iNS.MainWindow.Open(tab)
        for _ = 1, 3 do m.__fireTimers() end
        assertTrue(loading(iNS, tab) and walked.n > 0, "precondition: under way")
        fight(m, true)
        -- red under: no repaint at the fight's first edge: the note says it reads for the whole fight
        assertEqual(words(iNS, tab), "Paused while you are in combat. " .. PAUSED[tab])
        local n, made = walked.n, walked.made
        for _ = 1, 30 do m.__fireTimers() end
        assertEqual(walked.n, n, "no step in the fight")
        fight(m, false)
        m.__fireTimers()
        assertEqual(walked.made, made, "it goes on from where it was, not from the start")
        settle(m)
        assertTrue(result(iNS, tab) ~= nil, "it lands")
    end)

    test("reads: rows in hand stay through a fight, and the store's changes are read after it: " .. tab, function()
        local iNS, m, walked = world()
        iNS.MainWindow.Open(tab)
        settle(m)
        local had = result(iNS, tab)
        local n, made = walked.n, walked.made
        fight(m, true)
        for i = 1, 3 do
            m.__skip(10)
            iNS.Store.Record{ name = "New" .. ("abc"):sub(i, i), realm = "Realm", level = 60, guild = "RUNT", zone = "Westfall",
                source = "nameplate", t = m.time() }
            for _ = 1, 3 do m.__fireTimers() end
        end
        -- red under: a stale re-read stepped, or started, in the fight
        assertEqual(walked.n, n, "nothing read again in the fight")
        assertEqual(walked.made, made, "nor begun")
        assertTrue(result(iNS, tab) == had, "the same rows")
        assertEqual(words(iNS, tab), nil, "and no words over them")
        m.__skip(60)
        fight(m, false)
        settle(m)
        -- red under: no repaint at the fight's end: the change waits for the next one
        assertTrue(result(iNS, tab) ~= had, "read again after the fight")
    end)

    test("reads: a fight that ends with the tab off screen reads nothing until it is back: " .. tab, function()
        local iNS, m, walked = world()
        fight(m, true)
        iNS.MainWindow.Open(tab)
        for _ = 1, 3 do m.__fireTimers() end
        iNS.MainWindow.SelectTab("search")
        pane(iNS, tab):__fire("OnHide")   -- the client's, as the pane goes
        fight(m, false)
        for _ = 1, 10 do m.__fireTimers() end
        -- red under: no NS.Reads.FollowPane: the read steps on behind another tab
        assertEqual(walked.n, 0, "nothing read off screen")
        iNS.MainWindow.SelectTab(tab)
        settle(m)
        assertTrue(result(iNS, tab) ~= nil, "read once it is back")
        assertEqual(words(iNS, tab), nil)
    end)

    test("reads: hidden with the whole interface in the middle of a read, it goes on when shown: " .. tab, function()
        local iNS, m, walked = world()
        iNS.MainWindow.Open(tab)
        for _ = 1, 3 do m.__fireTimers() end
        local made = walked.made
        pane(iNS, tab):__fire("OnHide")
        local n = walked.n
        for _ = 1, 5 do m.__fireTimers() end
        assertEqual(walked.n, n, "no step while hidden")
        pane(iNS, tab):__fire("OnShow")   -- no paint comes with it
        -- red under: no resume on the pane's OnShow: the pane says it reads for good
        m.__fireTimers()
        assertEqual(walked.made, made, "from where it was")
        settle(m)
        assertTrue(result(iNS, tab) ~= nil)
    end)

    test("reads: test mode ended by a fight takes its sample rows with it: " .. tab, function()
        local iNS, m = world()
        iNS.Store.CHUNK_PEOPLE = 100   -- the sample world fits, the history below does not
        for i = 1, 120 do
            iNS.Store.Record{ name = "Bulk" .. string.char(97 + i % 26) .. string.char(97 + math.floor(i / 26)), realm = "Realm",
                level = 60, guild = "RUNT", zone = "Westfall", source = "who", t = m.time() - i }
        end
        iNS.MainWindow.Open(tab)
        settle(m)
        iNS.ToggleTestMode()
        settle(m)
        iNS.Window.Render()
        assertTrue(result(iNS, tab) ~= nil and words(iNS, tab) == nil, "precondition: the sample world is on show")
        fight(m, true)
        assertFalse(iNS.IsTestMode(), "precondition: the fight ended test mode")
        -- red under: rows kept whatever they were read from: the sample people stand as the player's own history
        -- until the fight ends
        assertEqual(result(iNS, tab), nil, "the sample rows are gone")
        assertEqual(words(iNS, tab), "Paused while you are in combat. " .. PAUSED[tab])
        fight(m, false)
        settle(m)
        assertTrue(result(iNS, tab) ~= nil, "the player's own come back")
    end)
end

for _, tab in ipairs(TABS) do
    test("reads: a small history too slow for one step still lands in a fight: " .. tab, function()
        local iNS, m = world(true)
        local ms = 0
        m.debugprofilestop = function() ms = ms + 1 return ms end
        fight(m, true)
        iNS.MainWindow.Open(tab)
        settle(m)
        -- red under: a small read left to a stepper that waits, or dropped by the next paint, for the whole fight
        assertTrue(result(iNS, tab) ~= nil and not loading(iNS, tab), "it landed")
        assertEqual(words(iNS, tab), nil)
        if tab ~= "history" then return end
        assertTrue(iNS.HistoryTab.DeleteSighting(iNS.HistoryTab.Result().rows[1]))
        settle(m)
        assertEqual(rows(iNS):find("Anna", 1, true), nil, "the deleted row went in the fight")
        iNS.HistoryTab.Set("search", "Berta")
        settle(m)
        assertEqual(words(iNS, tab), nil, "a filter does not pause")
        assertEqual(rows(iNS), "Berta")
    end)
end

test("reads: History sorts, groups and folds the rows in hand in a fight", function()
    local iNS, m, walked = world()
    iNS.MainWindow.Open("history")
    settle(m)
    -- a change is already being read again when the fight starts
    iNS.HistoryTab.Reload()
    m.__fireTimers()
    fight(m, true)
    local n = walked.n
    iNS.HistoryTab.Set("sort", "level")
    settle(m)
    -- red under: the paused re-read left in flight, which a sort waits behind
    assertEqual(rows(iNS), "Fay,Anna,Berta,Clara,Dora,Emma", "level ascending, in the fight")
    iNS.HistoryTab.Set("groupBy", "guild")
    settle(m)
    local before = #pane(iNS, "history").items
    iNS.HistoryTab.ToggleGroup("RUNT")
    settle(m)
    assertEqual(#pane(iNS, "history").items, before - 2, "the fold")
    assertEqual(walked.n, n, "and nothing of the history is read")
    fight(m, false)
    settle(m)
    assertTrue(walked.n > n, "the change is read after the fight")
end)

test("reads: a filter changed in a fight takes the other filter's rows down until it is read", function()
    local iNS, m = world()
    iNS.MainWindow.Open("history")
    settle(m)
    fight(m, true)
    iNS.HistoryTab.Set("guild", "Alpha")
    -- red under: the rows of the old filter left under the new one for the whole fight
    assertEqual(rows(iNS), "")
    assertEqual(words(iNS, "history"), "Paused while you are in combat. " .. PAUSED.history)
    fight(m, false)
    assertEqual(rows(iNS), "", "the old rows do not flash up again")
    settle(m)
    assertEqual(rows(iNS), "Clara,Dora,Emma")

    iNS.MainWindow.Open("insights")
    settle(m)
    fight(m, true)
    iNS.InsightsTab.Set("class", "MAGE")
    assertEqual(words(iNS, "insights"), "Paused while you are in combat. " .. PAUSED.insights)
    assertFalse(pane(iNS, "insights").cards[1].frame:IsShown(), "no figure of the old filter")
    fight(m, false)
    settle(m)
    iNS.Window.Render()
    assertEqual(iNS.InsightsTab.Result().tiles.players, 1)
    assertTrue(pane(iNS, "insights").cards[1].frame:IsShown())

    iNS.MainWindow.Open("guilds")
    settle(m)
    fight(m, true)
    iNS.GuildsTab.SetListFilter("text", "alp")
    assertEqual(#iNS.GuildsTab.Drawn().items, 0)
    assertEqual(words(iNS, "guilds"), "Paused while you are in combat. " .. PAUSED.guilds)
    fight(m, false)
    settle(m)
    assertEqual(iNS.GuildsTab.Drawn().items[2].name, "Alpha")
end)

test("reads: a sighting deleted, and a player forgotten, go from the rows in a fight", function()
    local iNS, m, walked = world()
    m.__skip(90000)
    iNS.Store.Record{ name = "Berta", realm = "Realm", level = 53, guild = "RUNT", race = "Human", class = "ROGUE",
        zone = "Durotar", source = "who", t = m.time() }
    iNS.MainWindow.Open("history")
    settle(m)
    fight(m, true)
    local n = walked.n
    local HT = iNS.HistoryTab
    assertEqual(rows(iNS), "Berta,Anna,Clara,Dora,Emma,Fay")
    HT.DeleteSighting(HT.Items()[1].row)
    settle(m)
    -- red under: the row of a deleted sighting left on show until the fight ends
    assertEqual(rows(iNS), "Anna,Berta,Clara,Dora,Emma,Fay", "Berta at her next newest")
    assertEqual(HT.Items()[2].row.zone, "Westfall")
    assertEqual(HT.Result().sightings, 6)
    HT.DeleteSighting(HT.Items()[2].row)
    settle(m)
    assertEqual(rows(iNS), "Anna,Clara,Dora,Emma,Fay", "her last sighting: no row")
    iNS.Store.Forget(iNS.Store.Key("Clara", "Realm"))
    settle(m)
    assertEqual(rows(iNS), "Anna,Dora,Emma,Fay")
    assertEqual(HT.Result().players, 4)
    assertEqual(walked.n, n, "without reading the history")
end)

test("reads: the Guilds tab in a fight sorts its list, opens a small guild and lets a contacted recruit go", function()
    local iNS, m = world()
    local GT = iNS.GuildsTab
    iNS.MainWindow.Open("guilds")
    settle(m)
    local function guilds()
        local out = {}
        for i, it in ipairs(GT.Drawn().items) do out[i] = it.name end
        return table.concat(out, ",")
    end
    assertEqual(guilds(), "No guild,Alpha,RUNT", "most seen first")
    fight(m, true)
    GT.SetListFilter("sort", "name")
    assertEqual(guilds(), "No guild,Alpha,RUNT")
    GT.SetListFilter("sort", "name")
    -- red under: a sort that counts every member of every guild again
    assertEqual(guilds(), "No guild,RUNT,Alpha", "turned round, in the fight")

    -- the list waits to be read again; a guild of three fits one step
    iNS.Store.SetNote(iNS.Store.Key("Anna", "Realm"), "hello")
    iNS.Window.Render()
    assertTrue(GT.Loading(), "precondition: the list waits")
    iNS.Store.CHUNK_PEOPLE = 3
    GT.Select("Alpha")
    -- red under: a small guild's detail put behind the reads that wait
    assertTrue(GT.Drawn().detail.body:IsShown(), "its detail is read at once")
    iNS.Store.CHUNK_PEOPLE = 2
    GT.Select("RUNT")
    iNS.Store.CHUNK_PEOPLE = 1
    GT.Select("Alpha")
    local host = GT.Drawn().detail
    assertFalse(host.body:IsShown() or host.placeholder:IsShown(), "a larger one waits")
    assertEqual(host.loading.label:GetText(), "Paused while you are in combat. This guild shows when the fight ends.")

    iNS.Store.CHUNK_PEOPLE = 3
    GT.Select("")
    assertEqual(#GT.Drawn().items, 1, "precondition: Fay has no guild")
    iNS.Store.CHUNK_PEOPLE = 0
    iNS.Store.MarkContacted(iNS.Store.Key("Fay", "Realm"), m.time())
    -- red under: a recruit just whispered still listed for the whole fight
    assertEqual(#GT.Drawn().items, 0, "whispered, so off the list")
end)

-- The rows of the export's Current view, prepared a step at a time.
local function exported(iNS, tab)
    local st = {}
    for _, set in ipairs(iNS[TAB[tab]].ExportView().datasets) do
        if set.key == "currentView" then
            for _ = 1, 100 do
                local ok, all = set.prepare(5, st)
                if ok then return all.rows end
            end
        end
    end
    error("never prepared", 0)
end

test("reads: Current view exports the filters on show while their rows wait for the fight's end", function()
    local iNS, m = world()
    fight(m, true)
    iNS.MainWindow.Open("history")
    -- red under: an empty file for a tab that has read nothing yet
    assertEqual(#exported(iNS, "history"), 6)
    fight(m, false)
    settle(m)
    fight(m, true)
    iNS.HistoryTab.Set("guild", "Alpha")
    -- red under: the rows of the filters before
    assertEqual(#exported(iNS, "history"), 3)

    iNS.MainWindow.Open("insights")
    fight(m, false)
    settle(m)
    local before = exported(iNS, "insights")
    fight(m, true)
    iNS.InsightsTab.Set("class", "MAGE")
    local now = exported(iNS, "insights")
    local function flat(list)
        local out = {}
        for i, row in ipairs(list) do out[i] = table.concat(row, "|") end
        return table.concat(out, ";")
    end
    assertTrue(flat(now) ~= flat(before), "the figures of the filter on show")
end)

test("reads: cards, the popup, tooltips and the exports work through a fight", function()
    local iNS, m = world()
    iNS.MainWindow.Open("history")
    settle(m)
    fight(m, true)
    local anna = iNS.Store.Key("Anna", "Realm")
    iNS.MainWindow.ShowCard(anna)
    assertEqual(iNS.MainWindow.CardKey(), anna)
    iNS.Popup.Show(anna)
    assertTrue(iNS.Popup.IsShown())
    assertEqual(iNS.Store.Record{ name = "Gina", realm = "Realm", level = 60, zone = "Westfall", source = "nameplate",
        t = m.time() }, "new", "capture goes on")
    local ok, all = iNS.HistoryTab.ExportView().datasets[1].prepare(nil, {})
    assertTrue(ok)
    assertEqual(#all.rows, 7, "All data, the new one with it")
    ok, all = iNS.InsightsTab.ExportView().datasets[1].prepare(nil, {})
    assertTrue(ok and #all.rows > 0)
end)

test("reads: without the library's stepper a read runs at once", function()
    local realStub
    local iNS = T.enableAddon{ mock = function(m)
        realStub = m.LibStub
        m.LibStub = setmetatable({}, { __index = realStub, __call = function(_, major, silent)
            if major == "LibKa0s-Stepper-1.0" then return nil end
            return realStub(major, silent)
        end })
    end }
    local n, done = 0, nil
    iNS.Reads.New({ name = "test", step = function(budgetMs) n = n + 1 return budgetMs == nil end,
        done = function(now) done = now end }).Start()
    assertEqual(n, 1, "one step with no budget")
    assertEqual(done, true, "finished inside the call")
end)
