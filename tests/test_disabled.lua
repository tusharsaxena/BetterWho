-- tests/test_disabled.lua — slash-commands-§7's ten steps: disabled means not running.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local function regKey(r)
    return ("%s|%s|%s|%s"):format(r.kind, tostring(r.event), tostring(r.unit), tostring(r.target))
end
local function regSet()
    local out = {}
    for i, r in ipairs(M.__registrations()) do out[i] = regKey(r) end
    table.sort(out)
    return out
end
local function joined(list) return table.concat(list, "\n  ") end

--- The addon's own top-level frames on screen: parented to UIParent (or to nothing) and shown.
--- A child's own shown flag outlives its hidden parent, so only the top of each tree is read.
local function shownTop()
    local out = {}
    for _, f in ipairs(M.__shownFrames()) do
        local parent = f.GetParent and f:GetParent()
        if parent == nil or parent == M.UIParent then out[f] = true end
    end
    return out
end
local function count(set)
    local n = 0
    for _ in pairs(set) do n = n + 1 end
    return n
end
--- Frames in `after` that `before` did not have: the shows a step caused.
local function newShows(before, after)
    local out = {}
    for f in pairs(after) do
        if not before[f] then out[#out + 1] = tostring(f.GetName and f:GetName() or f) end
    end
    return out
end
--- Every addon surface that can be on screen while enabled: the Better Who window.
local function showEverything()
    NS.Window.Show()
end
local function hideEverything()
    NS.Window.Hide()
end
local function disable() NS.SetByPath("enabled", false) end
local function enable() NS.SetByPath("enabled", true) end

local function bringUp()
    -- The skin library's EllesmereUI retry frame waits on PLAYER_LOGIN; the client fires it once.
    local skinLib = M.LibStub("LibKa0s-Skin-1.0", true)
    local retry = skinLib and skinLib.__euiEventFrame
    if retry then retry:__fire("OnEvent", "PLAYER_LOGIN") end
    enable()
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    -- Timers an earlier suite left queued (a library window's deferred paint) are not this addon's.
    for i = #M.__timers, 1, -1 do M.__timers[i] = nil end
    return regSet()
end

test("disabled 1: the enabled addon registers something to stand down from", function()
    local R_on = bringUp()
    assertTrue(#R_on > 0, "the baseline registration set is empty")
    -- The other two baselines: the armed timers and the frames on screen.
    NS.addon:ScheduleTimer(function() end, 5)
    showEverything()
    local T_on, F_on = #M.__timers(), shownTop()
    assertTrue(T_on > 0, "the baseline armed-timer set is empty")
    assertTrue(count(F_on) >= 1, "the baseline shown-frame set misses an addon surface")
    for i = #M.__timers, 1, -1 do M.__timers[i] = nil end
    hideEverything()
end)

test("disabled 2-3: writing `enabled` through the seam leaves NOTHING registered", function()
    -- red under: drop addon:UnregisterAllEvents() (or NS.BusStandDown()) from NS.StandDown
    -- (core/BetterWho.lua): the addon's events or the window's bus target survive the disable.
    bringUp()
    disable()
    assertEqual(#regSet(), 0, "survivors:\n  " .. joined(regSet()))
    enable()
end)

test("disabled 4: no timer is left armed", function()
    -- red under: drop addon:CancelAllTimers() from NS.StandDown (core/BetterWho.lua)
    bringUp()
    NS.addon:ScheduleTimer(function() end, 5)
    assertTrue(#M.__timers() >= 1, "precondition: a timer is armed")
    disable()
    assertEqual(#M.__timers(), 0, "timers left armed on a stood-down addon")
    enable()
    hideEverything()
end)

test("disabled 4b: a raising stand-down step still leaves nothing registered or armed", function()
    bringUp()
    NS.addon:ScheduleTimer(function() end, 5)
    local planted = function() error("planted stand-down failure", 0) end
    table.insert(NS.STAND_DOWN, 1, planted)
    local ok, err = pcall(disable)
    for i = #NS.STAND_DOWN, 1, -1 do
        if NS.STAND_DOWN[i] == planted then table.remove(NS.STAND_DOWN, i) end
    end
    -- red under: the bare runAll in core/BetterWho.lua, which lets the first raising step abort
    -- NS.StandDown before the events, timers and bus are torn down
    assertFalse(ok, "the planted step's error did not reach the caller")
    assertTrue(tostring(err):find("planted stand-down failure", 1, true) ~= nil, "wrong error: " .. tostring(err))
    assertEqual(#regSet(), 0, "survivors:\n  " .. joined(regSet()))
    assertEqual(#M.__timers(), 0, "timers left armed after a raising step")
    enable()
    hideEverything()
end)

test("disabled 5: every frame that was on screen is hidden, and Show refuses", function()
    bringUp()
    local before = shownTop()
    showEverything()
    local F_on = {}
    for f in pairs(shownTop()) do if not before[f] then F_on[f] = true end end
    assertTrue(NS.Window.IsShown(), "precondition: the window is up")
    assertTrue(count(F_on) >= 1, "precondition: every addon surface is up")
    disable()
    for f in pairs(F_on) do
        assertFalse(f.__shown, tostring(f.GetName and f:GetName() or f) .. " survived the stand-down")
    end
    M.__resetPrinted()
    NS.Window.Show()
    assertFalse(NS.Window.IsShown(), "Show let the window back while disabled")
    enable()
    hideEverything()
end)

test("disabled 6: firing every baseline event writes nothing, says nothing, shows nothing", function()
    bringUp()
    -- event -> every target registered for it: the addon object, and any module's own tracked
    -- bus target.
    local events = {}
    for _, r in ipairs(M.__registrations()) do
        if r.kind ~= "message" then
            events[r.event] = events[r.event] or {}
            events[r.event][r.target] = true
        end
    end
    assertTrue(events.PLAYER_REGEN_DISABLED, "the combat-entry event is in the baseline by name")
    -- red under: drop addon:UnregisterAllEvents() from NS.StandDown (core/BetterWho.lua):
    -- OnEnterCombat runs on PLAYER_REGEN_DISABLED, ends test mode and prints.
    disable()
    M.__resetSvWrites()
    M.__resetPrinted()
    local shown = shownTop()
    for event in pairs(events) do M.__fire(event) end
    assertEqual(#M.__svWrites(), 0, "SavedVariables writes from a game event")
    assertEqual(#M.__printed(), 0, "lines printed: " .. joined(M.__printed()))
    assertEqual(joined(newShows(shown, shownTop())), "", "frames shown by a game event")
    -- Each fire must be shown to reach a handler, or the silence above is the harness's.
    for event, targets in pairs(events) do
        local reached = 0
        for target in pairs(targets) do reached = reached + M.__fireUnconditional(target, event) end
        assertTrue(reached >= 1, event .. " reached no handler, so step 6 proved nothing")
    end
    assertEqual(#M.__printed(), 0, "lines printed by a handler fired after the stand-down")
    assertEqual(#M.__svWrites(), 0, "SavedVariables writes by a handler fired after the stand-down")
    assertEqual(joined(newShows(shown, shownTop())), "", "frames shown by a handler fired after the stand-down")
    enable()
end)

test("disabled 7: every live verb answers, and each feature verb refuses on one line", function()
    local LIVE = {
        help = true, config = true, version = true, enable = true, disable = true, debug = true,
        perf = true, get = true, set = true, list = true, reset = true, resetall = true,
        diagnostics = true,
    }
    local realOpen, opened = NS.OpenOptionsPanel, 0
    NS.OpenOptionsPanel = function() opened = opened + 1 end
    bringUp()
    local refusal = NS.Slash:DisabledLine()
    for _, entry in ipairs(NS.COMMANDS) do
        local verb = entry[1]
        disable()
        M.__resetPrinted()
        NS.Slash:OnSlash(verb)
        local out = M.__printed()
        if verb == "help" then
            -- help prints the whole index while disabled (the library heads it with the notice).
            assertTrue(#out > 2, "/bwho help prints the index while disabled: " .. joined(out))
        elseif LIVE[verb] then
            for _, line in ipairs(out) do
                assertFalse(line:find(refusal, 1, true) ~= nil, "/bwho " .. verb .. " refused: " .. line)
            end
        else
            assertEqual(#out, 1, "/bwho " .. verb .. " refuses on ONE line: " .. joined(out))
            assertTrue(out[1]:find(refusal, 1, true) ~= nil, "/bwho " .. verb .. ": " .. tostring(out[1]))
        end
    end
    -- The reserved verbs' other forms: `debug diagnostics` answers as `diagnostics` does.
    for _, line in ipairs({ "debug diagnostics", "diagnostics" }) do
        disable()
        M.__resetPrinted()
        NS.Slash:OnSlash(line)
        local out = M.__printed()
        assertTrue(#out >= 1, "/bwho " .. line .. " printed nothing while disabled")
        for _, l in ipairs(out) do
            assertFalse(l:find(refusal, 1, true) ~= nil, "/bwho " .. line .. " refused: " .. l)
        end
    end
    NS.DebugLog:Hide()
    disable()
    opened = 0
    NS.Slash:OnSlash("")
    assertEqual(opened, 1, "a bare /bwho opens the settings panel while disabled")
    NS.OpenOptionsPanel = realOpen
    enable()
    -- Under the perf hold alone, a feature verb answers the capture line, never the disabled one.
    NS.Lifecycle:Hold(NS.HOLD_PERF)
    M.__resetPrinted()
    NS.Slash:OnSlash("show")
    NS.Lifecycle:Release(NS.HOLD_PERF)
    local out = M.__printed()
    assertEqual(#out, 1, joined(out))
    assertTrue(out[1]:find("Not available during a performance capture.", 1, true) ~= nil, out[1])
    assertFalse(out[1]:find(refusal, 1, true) ~= nil, "the perf hold answered the disabled line")
    NS.Window.Hide()
end)

-- LIB-ABT-6 (Slash 24, isPerfHeld): under the perf hold alone, the dispatcher refuses every
-- feature verb on the capture line before its handler runs, so a verb whose handler writes a setting
-- (lock, unlock) writes nothing while a capture holds the addon down.
test("disabled 7b: under the perf hold alone every feature verb refuses on the capture line and writes nothing", function()
    local LIVE = {
        help = true, config = true, version = true, enable = true, disable = true, debug = true,
        perf = true, get = true, set = true, list = true, reset = true, resetall = true,
        diagnostics = true,
    }
    bringUp()
    enable()
    local line = NS.Slash:PerfHeldLine()
    T.assertLibraryConstant(line, "LibKa0s-Slash-1.0", "PERF_HELD_LINE")
    for _, entry in ipairs(NS.COMMANDS) do
        local verb = entry[1]
        if not LIVE[verb] then
            NS.Lifecycle:Hold(NS.HOLD_PERF)
            M.__resetSvWrites()
            M.__resetPrinted()
            NS.Slash:OnSlash(verb)
            local out, writes = M.__printed(), #M.__svWrites()
            NS.Lifecycle:Release(NS.HOLD_PERF)
            -- red under: no isPerfHeld in the descriptor (/bwho lock writes `locked` under the hold)
            assertEqual(#out, 1, "/bwho " .. verb .. " refuses on ONE line: " .. joined(out))
            assertTrue(out[1]:find(line, 1, true) ~= nil, "/bwho " .. verb .. ": " .. tostring(out[1]))
            assertEqual(writes, 0, "/bwho " .. verb .. " wrote SavedVariables under the perf hold")
        end
    end
    NS.Window.Hide()
end)

--- A headless MenuUtil: CreateContextMenu runs the generator on a recording root and answers it.
local function menuMock()
    local root = { rows = {} }
    local function entry(kind, label)
        local e = { kind = kind, label = label, enabled = true }
        function e.SetEnabled(_, on) e.enabled = on and true or false end
        root.rows[#root.rows + 1] = e
        return e
    end
    function root.CreateTitle(_, label) return entry("title", label) end
    function root.CreateCheckbox(_, label) return entry("checkbox", label) end
    function root.CreateButton(_, label) return entry("button", label) end
    return { CreateContextMenu = function(owner, gen) gen(owner, root) end }, root
end

test("disabled 8: the launcher's clicks and the key bindings while disabled", function()
    -- red under: a launcher whose isEnabled accessor reads the stand-down instead of the stored
    -- `enabled` (Enabled grays too), or a binding handler that toggles without the stand-down check.
    bringUp()
    disable()
    local realOpen, opened = NS.OpenOptionsPanel, 0
    NS.OpenOptionsPanel = function() opened = opened + 1 end
    M.__resetSvWrites()
    local shown = shownTop()
    NS.Launcher:Object().OnClick(nil, "LeftButton")
    assertEqual(opened, 1, "left-click opens the panel while disabled")
    assertEqual(joined(newShows(shown, shownTop())), "", "the left-click showed a frame")
    -- Right: the options menu, Enabled clickable and every other entry grayed.
    local realMU = M.MenuUtil
    local mu, root = menuMock()
    M.MenuUtil = mu
    opened = 0
    NS.Launcher:Object().OnClick(nil, "RightButton")
    M.MenuUtil = realMU
    NS.OpenOptionsPanel = realOpen
    assertEqual(opened, 0, "right-click opens the menu, not the panel")
    local checks = 0
    for _, e in ipairs(root.rows) do
        if e.kind == "checkbox" then
            checks = checks + 1
            if e.label == "Enabled" then
                assertTrue(e.enabled, "Enabled is clickable while disabled: " .. e.label)
            else
                assertFalse(e.enabled, "grayed while disabled: " .. e.label)
            end
        end
    end
    assertEqual(checks, 5, "the menu lists Enabled, Locked, Test mode, Sim mode and Show window")
    assertEqual(#M.__svWrites(), 0, "opening the menu wrote SavedVariables")
    assertEqual(joined(newShows(shown, shownTop())), "", "opening the menu showed a frame")
    -- Each binding refuses on one line, toggles nothing, writes nothing.
    for _, button in ipairs({ NS.Window.__toggleButton, NS.Window.__lookUpButton }) do
        M.__resetPrinted()
        button:GetScript("OnClick")(button, "LeftButton")
        assertFalse(NS.Window.IsShown(), "a binding showed the window while disabled")
        assertEqual(#M.__printed(), 1, "the binding refuses on one line")
        assertTrue(M.__printed()[1]:find(NS.Slash:DisabledLine(), 1, true) ~= nil, M.__printed()[1])
    end
    assertEqual(#M.__svWrites(), 0, "a SavedVariables write while disabled")
    assertEqual(joined(newShows(shown, shownTop())), "", "a binding showed a frame")
    -- Enabled, under the perf hold alone: no toggle, the capture line, never the disabled one.
    enable()
    NS.Lifecycle:Hold(NS.HOLD_PERF)
    for _, button in ipairs({ NS.Window.__toggleButton, NS.Window.__lookUpButton }) do
        M.__resetPrinted()
        button:GetScript("OnClick")(button, "LeftButton")
        local out = M.__printed()
        assertFalse(NS.Window.IsShown(), "a binding toggled under the perf hold")
        assertEqual(#out, 1, "one line under the perf hold: " .. joined(out))
        assertTrue(out[1]:find("Not available during a performance capture.", 1, true) ~= nil, out[1])
        assertFalse(out[1]:find(NS.Slash:DisabledLine(), 1, true) ~= nil, "the perf hold answered the disabled line")
    end
    NS.Lifecycle:Release(NS.HOLD_PERF)
end)

test("disabled 9: re-enabling restores the registration set from current state", function()
    local R_on = bringUp()
    disable()
    NS.SetByPath("scale", 1.25)   -- one setting changed while disabled
    local f = NS.Window.Frame()
    local realScale, scale = f.SetScale, nil
    f.SetScale = function(_, s) scale = s end
    -- red under: an NS.StandUp that skips NS.Window.ApplySettings (the window keeps the scale
    -- it had when it stood down); nothing here calls OnEnable, so only the stand-up can apply it.
    enable()
    assertEqual(joined(regSet()), joined(R_on))
    NS.Window.Show()
    f.SetScale = realScale
    assertEqual(scale, 1.25, "the rebuilt window reads the setting changed while disabled")
    NS.Window.Hide()
    NS.SetByPath("scale", 1)
end)

test("disabled 10: releasing ONE hold does not resurrect an addon the other holds down", function()
    -- red under: an enable path, or a perf resume, that calls NS.StandUp() directly instead of
    -- releasing its hold - the registration set comes back non-empty under the other hold.
    bringUp()
    T.assertLatchHoldOrder{
        lifecycle = NS.Lifecycle, perfHold = NS.HOLD_PERF,
        setEnabled = function(on) NS.SetByPath("enabled", on) end,
        regSet = regSet, label = "BetterWho",
    }
end)

-- ── what the ten steps above did not reach (BW-006) ─────────────────────────────────────────
--
-- Each case boots its own addon, so no timer or open window of another suite is counted here.

local APPLICANT_PAINTER = "LFGListApplicationViewer_UpdateApplicantMember"

-- Blizzard's side of every one-way hook, built in the mock before any addon file loads.
local function blizzard(m)
    local B = { filters = {}, menus = {}, sent = {} }
    m.__blizzard = B
    m.SlashCmdList, m.hash_SlashCmdList = { WHO = function() end }, {}
    B.events = m.CreateFrame("Frame")
    B.events:RegisterEvent("WHO_LIST_UPDATE")
    if T.forever then
        B.list = B.events
        m.LFGWhoListFrame, m.LFGParentFrame = B.list, m.CreateFrame("Frame")
        m.LFGParentFrame:Hide()
    else
        B.list = m.CreateFrame("Frame", nil, B.events)
        m.FriendsFrame, m.WhoFrame = B.events, B.list
        B.events:Hide()
    end
    B.list:Hide()
    m.ChatFrameUtil = {
        GetActiveWindow = function() return nil end,
        AddMessageEventFilter = function(event, fn) B.filters[#B.filters + 1] = { event = event, fn = fn } end,
        RemoveMessageEventFilter = function(event, fn)
            for i = #B.filters, 1, -1 do
                if B.filters[i].event == event and B.filters[i].fn == fn then table.remove(B.filters, i) end
            end
        end,
    }
    m.Menu = { ModifyMenu = function(tag, fn) B.menus[#B.menus + 1] = { tag = tag, fn = fn } end }
    m.SetItemRef, m.StartDuel, m[APPLICANT_PAINTER] = function() end, function() end, function() end
    m.IsModifiedClick = function(action) return action == "CHATLINK" end
    m.StaticPopup_Visible = function() return nil end
    m.C_LFGList = { GetApplicantMemberInfo = function() return "Zul-Stormrage" end }
    m.C_FriendList = { SendWho = function(text) B.sent[#B.sent + 1] = text end, SetWhoToUi = function() end,
        GetNumWhoResults = function() return 0, 0 end, GetWhoInfo = function() return nil end }
end

-- Fire what is due until nothing is left to run: the login's own timers, a tab's read.
local function settle(m)
    for _ = 1, 200 do if m.__fireTimers() == 0 then return end end
    error("the timers never ran out", 0)
end

-- A fresh addon with three people in its history, its login timers run and its clock standing still.
local function lone()
    local iNS, m = T.enableAddon{ mock = blizzard }
    local now = os.time()
    m.time = function(t) if t then return os.time(t) end return now end
    for i, name in ipairs({ "Anna", "Berta", "Clara" }) do
        iNS.Store.Record{ name = name, realm = "Realm", level = 50 + i, guild = "RUNT", race = "Human", class = "ROGUE",
            zone = "Westfall", source = "who", t = now - i * 60 }
    end
    settle(m)
    return iNS, m, m.__blizzard
end

-- What a store change on show, or a drag, times on a tab. Each case waits for a read in flight to land first
-- (4e is the read's own steps).
local function touch(iNS, tab)
    if tab == "search" then
        iNS.Window.Frame().panes.search.start:__fire("OnSizeChanged")
    else
        iNS.bus:SendMessage(iNS.MSG.PERSON_UPDATED, nil)
    end
end

for _, tab in ipairs({ "search", "history", "insights", "guilds" }) do
    test("disabled 4c: no re-read or layout the addon timed itself is left armed: " .. tab, function()
        local iNS, m = lone()
        iNS.MainWindow.Open(tab)
        settle(m)
        touch(iNS, tab)
        assertTrue(#m.__timers() >= 1, "precondition: the tab timed something")
        -- one more change comes while the addon is going down, after the tab's own step and with the window
        -- still up (a note being typed is saved there)
        -- red under: no NS.IsStoodDown() check where the timer is set: its flag outlives the canceled timer
        iNS.STAND_DOWN[#iNS.STAND_DOWN + 1] = function() touch(iNS, tab) end
        iNS.SetByPath("enabled", false)
        -- red under: a bare C_Timer.After in onSize (SearchStart), onPersonUpdated (HistoryTab, InsightsTab)
        -- or timeReload (GuildsTab), which nothing can cancel
        assertEqual(#m.__timers(), 0, "timers left armed on a stood-down addon")
        iNS.SetByPath("enabled", true)
        iNS.MainWindow.Open(tab)
        settle(m)
        touch(iNS, tab)
        -- red under: the timer canceled and its flag (relayDue, pendingUntil, timerPending) left standing,
        -- which keeps the next change from ever being timed
        assertTrue(#m.__timers() >= 1, "a change after the re-enable is timed again")
    end)
end

-- Frames of the Insights tally until `there()`; answers the addon standing at that frame.
local function insightsAt(there)
    local iNS, m = lone()
    iNS.MainWindow.Open("insights")
    settle(m)
    iNS.Store.CHUNK_PEOPLE = 1
    local walkers, make = 0, iNS.Store.StatsWalker
    iNS.Store.StatsWalker = function(...) walkers = walkers + 1 return make(...) end
    iNS.InsightsTab.Reload()
    for _ = 1, 50 do
        if there(iNS, walkers) then return iNS, m end
        m.__fireTimers()
    end
    error("the tally never got there", 0)
end

test("disabled 4d: the Insights figures' last two frames are not left armed", function()
    -- red under: a bare C_Timer.After before the size's first step (InsightsTab, the tally's landing)
    local iNS, m = insightsAt(function(_, walkers) return walkers > 0 end)
    assertTrue(iNS.InsightsTab.Loading() and #m.__timers() >= 1, "precondition: the size waits for its frame")
    iNS.SetByPath("enabled", false)
    assertEqual(#m.__timers(), 0, "the size's first step is left armed")
    -- red under: a bare C_Timer.After before the repaint of the landed figures
    iNS, m = insightsAt(function(i) return not i.InsightsTab.Loading() end)
    assertTrue(#m.__timers() >= 1, "precondition: the repaint waits for its frame")
    iNS.SetByPath("enabled", false)
    assertEqual(#m.__timers(), 0, "the landed figures' repaint is left armed")
end)

-- What starts a large read on each tab; `there` says when it is done.
local READS = {
    { "the history", function(i) i.MainWindow.Open("history") end, function(i) return i.HistoryTab.Loading() end },
    { "a sort of it", function(i, m)
        i.MainWindow.Open("history")
        settle(m)
        i.HistoryTab.Set("sort", "level")
    end, function(i) return i.HistoryTab.Loading() end },
    { "a fold of it", function(i, m)
        i.MainWindow.Open("history")
        i.HistoryTab.Set("groupBy", "guild")
        settle(m)
        i.HistoryTab.ToggleGroup("RUNT")
    end, function(i) return i.HistoryTab.Loading() end },
    { "the figures", function(i) i.MainWindow.Open("insights") end, function(i) return i.InsightsTab.Loading() end },
    { "the guilds", function(i) i.MainWindow.Open("guilds") end, function(i) return i.GuildsTab.Loading() end },
    { "a guild's detail", function(i, m)
        i.MainWindow.Open("guilds")
        settle(m)
        i.GuildsTab.Select("RUNT")
    end, function(i) return i.GuildsTab.Loading() end },
}

for _, read in ipairs(READS) do
    local name, begin, loading = read[1], read[2], read[3]
    test("disabled 4e: turned off at any frame of a read, nothing is left armed: " .. name, function()
        local frames = 0
        -- each round stands the addon down one frame further in, until the read is done before that
        for at = 0, 60 do
            local iNS, m = lone()
            iNS.Store.CHUNK_PEOPLE, iNS.HistoryView.STEP_OPS = 1, 1
            begin(iNS, m)
            for _ = 1, at do m.__fireTimers() end
            if not loading(iNS) then break end
            frames = frames + 1
            assertTrue(#m.__timers() >= 1, "precondition: a step is armed at frame " .. at)
            iNS.SetByPath("enabled", false)
            -- red under: a read stepped by a bare C_Timer.After, or a stepper the stand-down does not cancel
            assertEqual(#m.__timers(), 0, "a step left armed at frame " .. at)
            m.__fire("PLAYER_REGEN_ENABLED")
            assertEqual(#m.__timers(), 0, "a fight's end wakes nothing")
            iNS.SetByPath("enabled", true)
            begin(iNS, m)
            settle(m)
            assertFalse(loading(iNS), "the read lands after the re-enable")
        end
        assertTrue(frames >= 2, "the read took steps: " .. frames)
    end)
end

test("disabled 4f: a read that waits out a fight does not wake once the addon is off", function()
    for _, tab in ipairs({ "history", "insights", "guilds" }) do
        local iNS, m = lone()
        iNS.Store.CHUNK_PEOPLE = 1
        m.InCombatLockdown = function() return true end
        m.__fire("PLAYER_REGEN_DISABLED")
        iNS.MainWindow.Open(tab)
        settle(m)
        iNS.SetByPath("enabled", false)
        m.InCombatLockdown = function() return false end
        m.__fire("PLAYER_REGEN_ENABLED")
        -- red under: a stepper made with no `lifecycle` and canceled by neither stand-down step (modules/Reads.lua's
        -- and the tab's own); any one of the three holds this
        assertEqual(#m.__timers(), 0, tab)
        iNS.SetByPath("enabled", true)
        -- red under: a stand-down that keeps the fight it was in, and a stand-up that does not ask the client
        assertFalse(iNS.Reads.InFight(), "the fight that ended while off is over")
        iNS.MainWindow.Open(tab)
        settle(m)
        assertTrue(iNS.Window.Frame().foot.left:GetText():find("3 ", 1, true) ~= nil, tab .. ": read, with no fight left standing")
        iNS.SetByPath("enabled", false)
        m.InCombatLockdown = function() return true end
        iNS.SetByPath("enabled", true)
        assertTrue(iNS.Reads.InFight(), "turned on in the middle of a fight, with no first edge heard")
    end
end)

-- Every window the addon owns: how it opens, and whether it is up (nil: any new frame on screen).
local function windows(iNS)
    -- the copy window's handle is the card's own; it is caught as it is made
    local copied
    local make = iNS.Widgets.CopyWindow
    iNS.Widgets.CopyWindow = function(d)
        local win = make(d)
        if d.name == "BetterWhoCopyWindow" then copied = win end
        return win
    end
    local anna = iNS.Store.Key("Anna", "Realm")
    local run = { start = os.time() - 600, stop = os.time(), kind = "dungeon", place = "Blackmaw Hold",
        members = { { key = anna, joined = os.time() - 600 } } }
    local function frameUp(f) return f ~= nil and f:IsShown() == true end
    local function export() return iNS.ExportWindow() end
    -- somebody of the sample world, who has talents and statistics to show
    local function sampled(win)
        return function()
            if not iNS.IsTestMode() and not iNS.IsStoodDown() then iNS.ToggleTestMode() end
            for key in pairs(iNS.TestData.Root() and iNS.TestData.Root().people or { [anna] = true }) do
                if win.Open(key) or iNS.IsStoodDown() then return end
            end
        end
    end
    return {
        { "the main window", iNS.Window.Show, iNS.Window.IsShown },
        { "the full card", function() iNS.Popup.Show(anna) end, iNS.Popup.IsShown },
        { "the party summary", function() iNS.PartySummary.Open(run) end, iNS.PartySummary.IsShown },
        { "the search builder", function() iNS.SearchBuilder.Open() end, iNS.SearchBuilder.IsShown },
        { "the interactions", function() iNS.Interactions.Open(anna) end, iNS.Interactions.IsShown },
        { "the whereabouts", function() iNS.Whereabouts.Open(anna) end, iNS.Whereabouts.IsShown },
        { "the gear", sampled(iNS.GearWindow), iNS.GearWindow.IsShown },
        { "the talents", sampled(iNS.TalentWindow), iNS.TalentWindow.IsShown },
        { "the statistics", sampled(iNS.StatsWindow), iNS.StatsWindow.IsShown },
        { "the party summary's notice", function()
            iNS.db.profile.party.show = "notice"
            iNS.PartySummary.Ask(run)
        end, function() return #iNS.PartySummary.Notice():Visible() > 0 end },
        { "the History export", function() iNS.HistoryTab.Export() end,
            function() return frameUp(export():GetFrame()) end },
        { "the Insights export", function() iNS.InsightsTab.Export() end,
            function() return frameUp(export():GetFrame()) end },
        { "the export's text", function()
            if iNS.HistoryTab.Export() then export():Export("currentView", "tsv") end
        end, function() return frameUp(export():GetCopyWindow():GetFrame()) end },
        { "Copy name's window", function() iNS.Card.Run("copy", anna) end,
            function() return copied ~= nil and frameUp(copied:GetFrame()) end },
        { "the simulator's panel", function() iNS.Slash:OnSlash("sim") end },
        { "the skin picker", function() iNS.Slash:OnSlash("skin") end },
    }
end

-- The named frames on screen under UIParent. Every window has a name (Escape's list needs it); a library's
-- helper frame, such as the skin picker's font loader, has none and shows nothing.
local function topOf(m)
    local out = {}
    for _, f in ipairs(m.__shownFrames()) do
        if f:GetParent() == m.UIParent and type(f.__name) == "string" then out[f] = true end
    end
    return out
end

test("disabled 5b: every window the addon owns comes down, and none opens while disabled", function()
    -- red under: a window whose file appends no NS.STAND_DOWN step (modules/Popup.lua, PartySummary.lua,
    -- SearchBuilder.lua, Modal.lua, Card.lua's copy window, HistoryTab.lua's export and its text), or one whose
    -- way in does not ask NS.StoodDownRefusal (HT.Export, IT.Export, PS.Ask, Card's copy)
    local iNS, m = lone()
    local bare = topOf(m)
    for _, w in ipairs(windows(iNS)) do
        local name, open = w[1], w[2]
        local isShown = w[3] or function() return #newShows(bare, topOf(m)) > 0 end
        open()
        assertTrue(isShown(), "precondition: " .. name .. " is up")
        assertTrue(#newShows(bare, topOf(m)) >= 1, "precondition: " .. name .. " is a frame on screen")
        iNS.SetByPath("enabled", false)
        assertFalse(isShown() == true, name .. " survived the stand-down")
        assertEqual(joined(newShows(bare, topOf(m))), "", "left on screen by " .. name)
        open()
        assertFalse(isShown() == true, name .. " opened while disabled")
        assertEqual(joined(newShows(bare, topOf(m))), "", "opened while disabled by " .. name)
        iNS.SetByPath("enabled", true)
        assertEqual(joined(newShows(bare, topOf(m))), "", name .. " came back by itself")
    end
end)

-- Every hook the client keeps for good, fired as the client would. Answers name -> how many bodies ran.
local function fireOneWay(m, B, member)
    local ran = {}
    local function hook(name, ...)
        ran[name] = m.__fireHooks({ name = name, kind = "hooksecurefunc" }, ...)
    end
    hook("NotifyInspect", "target")
    hook("StartDuel", "target")
    hook("SetItemRef", "player:Zul:42:WHISPER:ZUL", "[Zul]", "LeftButton", {})
    hook("SetAchievementComparisonUnit", "target")
    hook("ClearAchievementComparisonUnit")
    if not T.forever then hook(APPLICANT_PAINTER, member, 7, 1, "applied") end
    ran.OnShow = m.__fireHooks({ name = "OnShow", target = B.list })
    ran.OnHide = m.__fireHooks({ name = "OnHide", target = B.list })
    ran.menus = 0
    local entries = 0
    local root = { CreateDivider = function() entries = entries + 1 end,
        CreateButton = function() entries = entries + 1 end }
    for _, row in ipairs(B.menus) do
        row.fn({}, root, { name = "Zul", unit = "target" })
        ran.menus = ran.menus + 1
    end
    return ran, entries
end

test("disabled 6b: the hooks that cannot be removed write, print, show and time nothing", function()
    local iNS, m, B = lone()
    m.__units.target = { name = "Zul", realm = "Realm", guid = "Player-1-0A", level = 60, class = "Warrior",
        classToken = "WARRIOR", race = "Human" }
    local member = m.CreateFrame("Frame")
    -- up, the same calls do something, or the silence below proves nothing
    local _, entries = fireOneWay(m, B, member)
    assertTrue(entries >= 1, "precondition: the menus get an entry")
    assertTrue(iNS.Popup.IsShown(), "precondition: the shift-click opens the popup")
    if not T.forever then assertTrue(iNS.Hooks.ApplicantButton(member):IsShown(), "precondition: the row's button") end
    iNS.SetByPath("enabled", false)
    m.__resetSvWrites()
    m.__resetPrinted()
    local bare = topOf(m)
    local ran
    ran, entries = fireOneWay(m, B, member)
    for name, n in pairs(ran) do assertTrue(n >= 1, name .. " reached no hook, so it proved nothing") end
    -- red under: any of these bodies without its stood-down check (onStartDuel's deaf(), Hooks.OnItemRef,
    -- Hooks.OnApplicantMember, addEntry, Hook.OnListShown). The inspect and the comparison hooks touch
    -- session memory alone, so nothing here can tell theirs.
    assertEqual(entries, 0, "a menu entry while disabled")
    assertEqual(#m.__svWrites(), 0, "SavedVariables writes from a hook")
    assertEqual(joined(m.__printed()), "", "lines printed by a hook")
    assertEqual(joined(newShows(bare, topOf(m))), "", "frames shown by a hook")
    assertEqual(#m.__timers(), 0, "timers armed by a hook")
    if not T.forever then
        assertFalse(iNS.Hooks.ApplicantButton(member):IsShown(), "the applicant row's button came back")
    end
end)

test("disabled 6c: the stand-up catches up with what the hooks skipped", function()
    -- red under: an NS.STAND_UP without WhoHook's Install (its Sync): the list the player opened while the
    -- addon was off stays as it was, and the wrap and the filter wait for a setting change
    local iNS, m, B = lone()
    assertFalse(B.events:IsEventRegistered("WHO_LIST_UPDATE"), "precondition: the shut list is held off the event")
    iNS.SetByPath("enabled", false)
    assertTrue(B.events:IsEventRegistered("WHO_LIST_UPDATE"), "the stand-down gives the event back")
    B.list:Show()
    B.events:Show()
    m.__fireHooks({ name = "OnShow", target = B.list })
    iNS.SetByPath("enabled", true)
    assertTrue(B.events:IsEventRegistered("WHO_LIST_UPDATE"), "a list opened meanwhile keeps its event")
    iNS.SetByPath("enabled", false)
    B.list:Hide()
    m.__fireHooks({ name = "OnHide", target = B.list })
    iNS.SetByPath("enabled", true)
    assertFalse(B.events:IsEventRegistered("WHO_LIST_UPDATE"), "a list shut meanwhile is held off it again")
end)

test("disabled 6d: the chat filter comes out with the addon and goes back in once", function()
    -- red under: a stand-down that leaves the CHAT_MSG_SYSTEM filter in (modules/WhoHook.lua)
    local iNS, _, B = lone()
    assertEqual(#B.filters, 1, "precondition: one filter while up")
    for round = 1, 2 do
        iNS.SetByPath("enabled", false)
        assertEqual(#B.filters, 0, "the filter is called for every system line while disabled, round " .. round)
        assertFalse(iNS.WhoHook.State().filter)
        iNS.SetByPath("enabled", true)
        assertEqual(#B.filters, 1, "one filter after the re-enable, round " .. round)
        assertTrue(iNS.WhoHook.State().filter)
    end
end)

test("disabled 7c: each live verb gives its normal output while disabled", function()
    -- red under: a live verb answered with an empty line or a stub while the `disabled` hold is taken
    local iNS, m = lone()
    local opened = 0
    iNS.OpenOptionsPanel = function() opened = opened + 1 end
    local function say(line)
        m.__resetPrinted()
        iNS.Slash:OnSlash(line)
        return m.__printed()
    end
    -- What each prints while up is what it must print while disabled.
    local LINES = { "version", "get scale", "set scale 1.25", "reset scale", "list", "perf" }
    local up = {}
    for _, line in ipairs(LINES) do
        up[line] = say(line)
        assertTrue(#up[line] >= 1, "/bwho " .. line .. " prints while up")
    end
    local index = say("help")
    say("disable")
    assertFalse(iNS.GetSetting("enabled"), "/bwho disable turned it off")
    for _, line in ipairs(LINES) do
        local down = say(line)
        assertEqual(#down, #up[line], "/bwho " .. line .. " prints as many lines")
        for i, text in ipairs(down) do
            -- `list` tells the one setting that differs
            if not text:find("enabled", 1, true) then assertEqual(text, up[line][i], "/bwho " .. line) end
        end
    end
    local help = joined(say("help"))
    for _, text in ipairs(index) do
        assertTrue(help:find(text, 1, true) ~= nil, "/bwho help lost a line while disabled: " .. text)
    end
    say("set scale 1.25")
    assertEqual(iNS.GetSetting("scale"), 1.25, "set writes while disabled")
    say("reset scale")
    assertEqual(iNS.GetSetting("scale"), 1, "reset writes while disabled")
    say("config")
    assertEqual(opened, 1, "config opens the panel")
    m.__popups = {}
    say("resetall")
    assertEqual(m.__popups[1], "BETTERWHO_RESET_ALL", "resetall asks")
    local console = iNS.DebugLog
    console:Hide()
    say("debug")
    assertTrue(console:IsShown(), "debug opens the console")
    console:Hide()
    say("diagnostics")
    assertTrue(console:IsShown(), "diagnostics writes its report to the console")
    console:Hide()
    say("enable")
    assertTrue(iNS.GetSetting("enabled"), "enable turns it on")
    assertFalse(iNS.IsStoodDown(), "and the addon is up again")
end)
