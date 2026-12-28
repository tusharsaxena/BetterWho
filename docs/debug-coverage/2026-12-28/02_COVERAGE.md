# Better Who: debug coverage, coverage and counts, 2026-12-28

## Each flow against the output

| Flow | Trace | Report | Not covered |
|---|---|---|---|
| F1 login | `[Init]`, `[Migrate]`, `[Launcher]` | identity | |
| F2 off and on | `[Set]`, `[Lifecycle]` | identity, the holds | a refusal by the window, a card or a search while off (DC-22) |
| F3 `/who` search | the timeout and a foreign reply | none | start, each refusal, each send, the reply, the split, the end (DC-4); the search's state in the report (DC-21) |
| F4 guild list | no list came | none | that it was asked, what it held, and that it came but could not be read (DC-4) |
| F5 typed `/who` | none | none | taken over, or handed to the game and why (DC-18) |
| F6 seen | none | counts by outcome, for the session | which player, which reason, which place (DC-5) |
| F7 retention | none | none | that it ran and what it removed (DC-6) |
| F8 deletions | none | none | all of them (DC-7) |
| F9 views | none | the window shown or not | open, close, tab, card, a window that had nothing to show (DC-8) |
| F10 recompute | `[TIMING]`, for a large history alone | none | what a read found, and that a fight holds it (DC-9) |
| F11 settings | `[Set]` | settings | the zone list prints as a memory address (DC-10) |
| F12 stars, tags, notes | none | none | the change (DC-11) |
| F13 saved searches | none | none | made, deleted, run, why nothing was compared (DC-12) |
| F14 inspects | read, no reply, dropped | counts | who was refused and why, what was sent (DC-13) |
| F15 statistics | stored | counts | no answer, taken away (DC-14) |
| F16 party run | none | counts | why a summary did or did not come (DC-15) |
| F17 group | none | how many are open | who came and went, the place (DC-16) |
| F18 contacts | none | how many were kept | why one was not (DC-17) |
| F19 combat | none | the library's combat line | the edge and what waits (DC-19) |
| F20 ways in | shift-click | the hooks | a look-up refused, a click left to the game, a card's button (DC-20) |
| F21 unit tooltip | none | hook, drawn, secret | why there is no block (DC-23) |
| F22 test and sim | `[Test]`, `[Sim]` | state, integrations | |
| F23 caught errors | `[Init]`, `[Sim]` | rejected | |

## Bug reports tried

The repository has one bug on record (`gh issue list --label bug`), closed, and CurseForge has no comment on the addon yet
(`journal/curseforge`, run of 2026-12-28). The other four are the ones its own flows make likely.

| Report | From the log and the report today |
|---|---|
| "`/who` stays quiet after a search" (#1) | No. Nothing says that a search started, was sent or ended, nor whether Blizzard's list is held shut. |
| "I searched and nothing came up" | No. Only a lost reply has a line. No query, a word with nothing to fill in, a refusal by the client and an empty answer all look the same. |
| "I met this player and they are not in my history" | No. The report counts the reasons for the session. It names neither the player nor the place. |
| "The party summary never came" | No. The report says asked and skipped, never why. |
| "My history got smaller" | No. A prune, a purge and a deletion leave no line. |

## The counts

Made headless, with the suite's fakes, by the script below. They are not counts from the game.

| | WoW Forever |
|---|---|
| Lines in a normal session (steps 1 to 3) | 36 |
| Lines in a steady state of 100 passes (step 4) | 0 |
| Lines in the report, running | 48, of 1200 allowed (18 are the library's) |
| Lines in the report, stood down | 38 |
| Lines written with logging off | 0 |
| Calls made on the way to a debug call with logging off | 20 (`Format` 2, `tostring` 7, `countSlots` 2, two reads of a flag, 7 the hook gave no name) |

```text
Lines per step, logging on:
   5  1 login, then debug on
   0  2 /who: a search with 12 results
   1  2 /who: over the cap, split, stopped
   2  2 /who: no reply, then a late one
   0  2 /who: refused, no query
   0  2 /who: a word with nothing to fill in
   0  2 /who: the client refuses it
   0  2 /who: a reply nobody here asked for
   0  2 /who: typed in chat
   2  2 /who: typed, *Replace /who output* off
   0  2 seen: a target, new
   0  2 seen: a target of the other faction
   0  2 seen: a target that is no player
   2  2 seen: a never-record zone
   2  2 seen: recording off
   0  2 seen: 20 nameplates
   0  2 seen: a mouseover
   1  2 inspect: the target, by hand
   1  2 inspect: no reply
   0  2 inspect: a fresh one is not asked again
   0  2 inspect: one's own faction only
   1  2 statistics: no answer
   0  2 look up: nobody targeted
   0  2 look up: the target
   1  2 shift-click on a name
   0  2 shift-click with a chat box open
   1  2 group: formed
   0  2 group: a dungeon, a boss, complete
   1  2 group: over
   2  2 group: a minute long, no summary
   0  2 contact: a whisper
   2  2 contact: a whisper in a never-record zone
   0  2 edit: stars, a tag, a note, always keep
   0  2 delete: a sighting, then the player
   0  2 saved search: made, run, deleted
   0  2 retention: a prune that removes
   4  2 purge: refused in test mode, then done
   0  3 window: opened
   0  3 tab: search
   1  3 tab: history
   0  3 tab: insights
   0  3 tab: guilds
   0  3 full card, statistics window, both closed
   0  3 window: closed
   2  3 a setting
   1  3 combat: in and out
   4  3 off, a refusal, on
   0  (first) the same 20 nameplates
   0  4 the same 20 nameplates x100
   0  (first) the same target
   0  4 the same target x100
   0  (first) the same mouseover
   0  4 the same mouseover x100
   0  (first) the same group
   0  4 the same group x100
   0  (first) a talk with one player
   0  4 a talk with one player x100
   0  (first) History painted
   0  4 History painted x100
   0  (first) the unit tooltip
   0  4 the unit tooltip x100
   0  (first) a prune with nothing to remove
   0  4 a prune with nothing to remove x100
normal session (steps 1 to 3): 36 lines
steady state (step 4, 100 passes): 0 lines
report, running: 48 lines, capped=false
      identity       5 lines
      settings       6 lines
      state          11 lines
      integrations   5 lines
      skin           2 lines
      rejected       1 lines
      (library)      18 lines
report, stood down: 38 lines, capped=false
      identity       5 lines
      settings       6 lines
      state          1 lines
      integrations   5 lines
      skin           2 lines
      rejected       1 lines
      (library)      18 lines
logging off: 0 lines in the buffer, 20 calls made on the way to a debug call
     1  modules/Hooks.lua:128 IsTestMode
     1  modules/Hooks.lua:129 IsActive
     1  modules/WhoRunner.lua:143 Format
     1  modules/WhoRunner.lua:441 Format
     2  modules/Inspect.lua:386 ?
     2  modules/Inspect.lua:386 tostring
     2  modules/Inspect.lua:387 countSlots
     5  modules/Inspect.lua:425 ?
     5  modules/Inspect.lua:425 tostring
```

Not measured: the player menus (the fakes have no menu), a secret value in combat, a read of a history over 400 people
(the fake history fits one step, so `[TIMING]` shows for one read only), the guild list.

The commit gate before any change: 1238 passed, 0 failed, 1 skipped; luacheck 0 warnings, 0 errors in 190 files; the
offline budgets 44 checks, 0 over.

## The measuring script

```lua
-- measure.lua: one normal session of Better Who, headless, with its console lines counted.
-- From the addon's root: KA0S_KIT_CLIENT=forever ka0s-bounded lua <this file> [lines]
local VERBOSE = arg and arg[1] == "lines"
local Loader = dofile("tests/_kit/loader.lua")
dofile("tests/client_pin.lua")(Loader)
local buildMocks = dofile("tests/wow_mock.lua")
Loader.addonName = "BetterWho"
local LIB, FILES = Loader.libKa0sFiles(), Loader.tocFiles("BetterWho.toc")
local T0, A, B = 1800000000, "Player-1-0A", "Player-1-0B"
local HELM = "|cffa335ee|Hitem:12640::::::::60:::::|h[Lionheart Helm]|h|r"

-- The lines of the addon's own files that belong to a debug call: [file][line] = true.
local SINKS = "NS%.Debug[A-Z]?%a*%s*%b()"
local spans = {}
for _, file in ipairs(FILES) do
    if not file:find("^libs/") then
        local fh = assert(io.open(file, "rb"))
        local src, at = fh:read("*a"), 1
        fh:close()
        while true do
            local s, e = src:find(SINKS, at)
            if not s then break end
            local _, first = src:sub(1, s):gsub("\n", "")
            local _, more = src:sub(s, e):gsub("\n", "")
            spans[file] = spans[file] or {}
            for l = first + 1, first + 1 + more do spans[file][l] = true end
            at = e + 1
        end
    end
end

local function session(logging)
    local NS, m = {}, buildMocks()
    m.RegionalUniqueNamesEnabled = function() return true end
    m.LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Warrior", MAGE = "Mage" }
    _G.BetterWhoDB, _G.BetterWhoPerfDB = nil, nil
    Loader.loadAll(LIB, NS, m)
    Loader.loadAll(FILES, NS, m)
    m.print = function() end
    NS.addon:OnInitialize()
    NS.db.profile.skin.pickerSeen = true
    NS.Print = function() end
    NS.addon:OnEnable()
    local clock, ctx, units, fire, S = 100, m.__context, m.__units, m.__fireEvent, NS.Store
    local function stamp() return T0 + clock end
    NS.Inspect.now = function() return clock end
    NS.Inspect.stamp, NS.Capture.now, NS.CardData.now, NS.Groups.now = stamp, stamp, stamp, stamp
    ctx.zone, ctx.faction = "Westfall", "Horde"
    NS.WhoRunner.GAP = 0
    local buffer, rows, combat = NS.DebugLog.buffer, {}, false
    m.InCombatLockdown = function() return combat end
    local function timers(n) for _ = 1, n or 1 do m.__fireTimers() end end
    local function step(name, fn, quiet)
        local before = #buffer
        local ok, err = pcall(fn)
        if not ok then io.stderr:write("STEP FAILED ", name, ": ", tostring(err), "\n") end
        rows[#rows + 1] = { name = name, n = #buffer - before, quiet = quiet }
        if VERBOSE and logging then
            print(("-- %s: %d"):format(name, #buffer - before))
            for i = before + 1, #buffer do print("   " .. (buffer[i]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))) end
        end
    end
    local function person(i, over)
        local u = { name = "Dae" .. string.char(96 + i), realm = "Sunforge", guid = "Player-1-1" .. i, level = 60, class = "Warrior",
            classToken = "WARRIOR", race = "Orc", sex = 2, guild = "Night Watch", faction = "Horde",
            items = { [1] = HELM }, ilvl = 61, spec = 1482 }
        for k, v in pairs(over or {}) do u[k] = v end
        return u
    end
    local server
    local function serve(answer)
        server = { rows = {}, total = 0 }
        m.C_FriendList = {
            SendWho = function(text) server.next = { answer(text) } end,
            SetWhoToUi = function() end,
            GetNumWhoResults = function() return #server.rows, server.total end,
            GetWhoInfo = function(i) return server.rows[i] end,
        }
    end
    local function reply()
        server.rows, server.total = server.next[1], server.next[2] or #server.next[1]
        NS.addon.OnWhoListUpdate(NS.addon, "WHO_LIST_UPDATE")
    end
    local function who(prefix, n)
        local out = {}
        for i = 1, n do
            out[i] = { fullName = prefix .. string.char(96 + (i - 1) % 26 + 1) .. string.char(97 + math.floor((i - 1) / 26)) .. " Sunforge",
                fullGuildName = "", level = 10 + i % 50, raceStr = "Orc", classStr = "Warrior", filename = "WARRIOR", area = "Durotar", gender = 0 }
        end
        return out
    end

    step("1 login, then debug on", function() if logging then NS.DebugLog:SetEnabled(true) end end)

    -- the /who search
    serve(function() return who("Al", 12) end)
    step("2 /who: a search with 12 results", function() NS.WhoRunner.Start("z-Durotar") reply() end)
    step("2 /who: over the cap, split, stopped", function()
        serve(function() return who("Be", 50), 90 end)
        NS.WhoRunner.Start("n-Be") reply() NS.WhoRunner.Continue() reply() NS.WhoRunner.Stop()
    end)
    step("2 /who: no reply, then a late one", function()
        serve(function() return who("Ce", 3) end)
        NS.WhoRunner.Start("n-Ce") timers() reply()
    end)
    step("2 /who: refused, no query", function() NS.WhoRunner.Start("") end)
    step("2 /who: a word with nothing to fill in", function() NS.WhoRunner.Start('g-"$myguild$"') end)
    step("2 /who: the client refuses it", function()
        local real = m.C_FriendList.SendWho
        m.C_FriendList.SendWho = nil
        NS.WhoRunner.Start("n-Zed")
        m.C_FriendList.SendWho = real
    end)
    step("2 /who: a reply nobody here asked for", function() NS.WhoRunner.Clear() reply() end)
    step("2 /who: typed in chat", function()
        serve(function() return who("De", 2) end)
        NS.WhoHook.OnSlashWho("n-De") reply() NS.Window.Hide()
    end)
    step("2 /who: typed, *Replace /who output* off", function()
        NS.SetByPath("hooks.who", false) NS.WhoHook.OnSlashWho("n-De") NS.SetByPath("hooks.who", true)
    end)

    -- who was seen
    step("2 seen: a target, new", function() units.target = person(1) fire("PLAYER_TARGET_CHANGED") end)
    step("2 seen: a target of the other faction", function() units.target = person(2, { faction = "Alliance" }) fire("PLAYER_TARGET_CHANGED") end)
    step("2 seen: a target that is no player", function() units.target = nil fire("PLAYER_TARGET_CHANGED") end)
    step("2 seen: a never-record zone", function()
        NS.SetByPath("capture.zones", { "Westfall" })
        units.target = person(3) fire("PLAYER_TARGET_CHANGED")
        NS.SetByPath("capture.zones", {})
    end)
    step("2 seen: recording off", function()
        NS.SetByPath("capture.world", false) fire("PLAYER_TARGET_CHANGED") NS.SetByPath("capture.world", true)
    end)
    step("2 seen: 20 nameplates", function()
        for i = 4, 23 do units["nameplate" .. i] = person(i) fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. i) end
    end)
    step("2 seen: a mouseover", function() units.mouseover = person(24) fire("UPDATE_MOUSEOVER_UNIT") end)

    -- inspects and statistics
    local function settleInspect(guid)
        fire("INSPECT_READY", guid) fire("INSPECT_HONOR_UPDATE") timers() clock = clock + 2
    end
    step("2 inspect: the target, by hand", function()
        NS.Inspect.Reset() NS.InspectStats.Reset() NS.addon:CancelAllTimers()
        units.target = person(1)
        NS.Inspect.Request("target", true) timers() settleInspect("Player-1-11")
        timers() fire("INSPECT_ACHIEVEMENT_READY", "Player-1-11") clock = clock + 5
    end)
    step("2 inspect: no reply", function()
        units.target = person(3)
        NS.Inspect.Request("target", true) timers() timers() clock = clock + 5
    end)
    step("2 inspect: a fresh one is not asked again", function() units.target = person(1) NS.Inspect.Request("target", false) end)
    step("2 inspect: one's own faction only", function() units.target = person(2, { faction = "Alliance" }) NS.Inspect.Request("target", true) end)
    step("2 statistics: no answer", function()
        units.target = person(5)
        NS.Inspect.Request("target", true) timers() settleInspect("Player-1-15") timers(2) clock = clock + 5
    end)

    -- the ways in
    step("2 look up: nobody targeted", function() units.target = nil NS.Hooks.LookUpTarget() end)
    step("2 look up: the target", function() units.target = person(1) NS.Hooks.LookUpTarget() NS.Popup.Hide() end)
    step("2 shift-click on a name", function()
        m.IsModifiedClick = function() return true end
        NS.Hooks.OnItemRef("player:Daea Sunforge:1:WHISPER") NS.Popup.Hide()
    end)
    step("2 shift-click with a chat box open", function()
        m.ChatFrameUtil = { GetActiveWindow = function() return {} end }
        NS.Hooks.OnItemRef("player:Daea Sunforge:1:WHISPER")
        m.ChatFrameUtil = nil
    end)
    NS.Inspect.Reset() NS.InspectStats.Reset() NS.addon:CancelAllTimers()

    -- a group, its dungeon and its summary
    local function party(list)
        for i = 1, 4 do units["party" .. i] = list[i] end
        ctx.inGroup, ctx.inRaid, ctx.groupSize = #list > 0, false, #list > 0 and #list + 1 or 0
        fire("GROUP_ROSTER_UPDATE") timers()
    end
    local function go(name, map)
        ctx.inInstance, ctx.instanceType, ctx.instanceName, ctx.instanceMapID = name ~= nil, name and "party" or "none", name, map
        fire("PLAYER_ENTERING_WORLD", false, false)
    end
    step("2 group: formed", function() party({ person(6), person(7) }) end)
    step("2 group: a dungeon, a boss, complete", function()
        go("Blackmaw Hold", 36) clock = clock + 1800
        fire("ENCOUNTER_END", 5, "A boss", 1, 5, 1) fire("LFG_COMPLETION_REWARD")
    end)
    step("2 group: over", function() NS.PartySummary.Hide() go(nil) party({}) clock = clock + 120 timers(2) end)
    step("2 group: a minute long, no summary", function()
        party({ person(8) }) clock = clock + 5 party({}) clock = clock + 120 timers(2)
    end)

    -- contacts
    local function whisper(name, guid) fire("CHAT_MSG_WHISPER", "a word", name, "", "", name, "", 0, 0, "", 0, 1, guid, 0) end
    m.__players[A] = { class = "Warrior", token = "WARRIOR", race = "Orc", sex = 2, name = "Zul", realm = "" }
    step("2 contact: a whisper", function() whisper("Zul Sunforge", A) end)
    step("2 contact: a whisper in a never-record zone", function()
        NS.SetByPath("capture.zones", { "Westfall" }) whisper("Zul Sunforge", A) NS.SetByPath("capture.zones", {})
    end)

    -- what the player changes and deletes
    local k = S.Key("Daea Sunforge", "Sunforge")
    local zul = S.Key("Zul Sunforge")
    step("2 edit: stars, a tag, a note, always keep", function()
        S.SetRating(k, 4) S.AddTag(k, "kind", "good") S.SetNote(k, "private words") S.SetKept(k, true)
    end)
    step("2 delete: a sighting, then the player", function()
        local s = S.Sightings(S.Key("Daed Sunforge", "Sunforge"))()
        S.DeleteSighting(S.Key("Daed Sunforge", "Sunforge"), s and s.t) S.Forget(S.Key("Daee Sunforge", "Sunforge"))
    end)
    step("2 saved search: made, run, deleted", function()
        serve(function() return who("Al", 4) end)
        local e = NS.Saved.Create("Mine", "n-Al") NS.Saved.Run(e.id) reply() NS.Saved.Delete(e.id) NS.Window.Hide()
    end)
    step("2 retention: a prune that removes", function()
        local now = NS.Capture.now
        NS.Capture.now = function() return stamp() + 86400 * 4000 end
        NS.Capture.SchedulePrune(0) timers(3)
        NS.Capture.now = now
    end)
    step("2 purge: refused in test mode, then done", function()
        NS.ToggleTestMode() NS.PageRows.Purge() NS.ToggleTestMode() NS.PageRows.Purge()
    end)
    for i = 4, 23 do fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. i) end
    units.target = person(1) fire("PLAYER_TARGET_CHANGED")

    -- windows, a setting, combat, the stand-down
    step("3 window: opened", function() NS.MainWindow.Open() end)
    for _, tab in ipairs({ "search", "history", "insights", "guilds" }) do
        step("3 tab: " .. tab, function() NS.MainWindow.SelectTab(tab) timers() end)
    end
    step("3 full card, statistics window, both closed", function()
        NS.Popup.Show(k) NS.GearWindow.Open(k) NS.Modal.Close() NS.Popup.Hide()
    end)
    step("3 window: closed", function() NS.Window.Hide() end)
    step("3 a setting", function() NS.SetByPath("locked", true) NS.SetByPath("locked", false) end)
    step("3 combat: in and out", function()
        combat = true fire("PLAYER_REGEN_DISABLED") combat = false fire("PLAYER_REGEN_ENABLED") timers()
    end)
    step("3 off, a refusal, on", function()
        NS.SetByPath("enabled", false) NS.WhoRunner.Start("n-Al") NS.Window.Show() NS.SetByPath("enabled", true)
    end)
    local TB = m.LibStub("LibKa0s-TooltipBlock-1.0", true)
    local tip = m.GameTooltip

    -- the steady state: each repeating path 100 times, nothing changed
    timers(3)
    NS.Inspect.Reset() NS.InspectStats.Reset()
    units.target, units.mouseover = person(1), person(24)
    NS.SetByPath("capture.inspect", false) NS.SetByPath("capture.inspectNearby", false)
    party({ person(6), person(7) })
    local function warm(name, fn)   -- the first pass may name a state; the next 100 are the steady state
        step("(first) " .. name, fn)
        step("4 " .. name .. " x100", function() for _ = 1, 100 do fn() end end, true)
    end
    warm("the same 20 nameplates", function() for i = 4, 23 do fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. i) end end)
    warm("the same target", function() fire("PLAYER_TARGET_CHANGED") end)
    warm("the same mouseover", function() fire("UPDATE_MOUSEOVER_UNIT") end)
    warm("the same group", function() fire("GROUP_ROSTER_UPDATE") timers() end)
    warm("a talk with one player", function() whisper("Zul Sunforge", A) end)
    NS.MainWindow.Open("history") timers()
    warm("History painted", function() NS.Window.Render() end)
    warm("the unit tooltip", function() NS.UnitTip.OnUnit(tip, { guid = "Player-1-11" }) end)
    warm("a prune with nothing to remove", function() S.Prune(stamp(), 1000) end)
    NS.Window.Hide()

    local reports = {}
    if logging then
        local function report(label)
            local r, per, order, at = NS.DebugLog:BuildDiagnostics(), {}, {}, nil
            for _, l in ipairs(r.lines) do
                local text = type(l) == "table" and (l.text or l[2] or l.msg) or l
                if VERBOSE then print("   | " .. tostring(text)) end
            end
            reports[#reports + 1] = { label = label, n = #r.lines, capped = r.capped }
            -- each section alone, less the lines the library writes around them
            local real = NS.Diagnostics.Sections
            NS.Diagnostics.Sections = function() return {} end
            local bare = #NS.DebugLog:BuildDiagnostics().lines
            for _, sec in ipairs(real()) do
                NS.Diagnostics.Sections = function() return { sec } end
                per[sec[1]], order[#order + 1] = #NS.DebugLog:BuildDiagnostics().lines - bare, sec[1]
            end
            NS.Diagnostics.Sections = real
            per["(library)"], order[#order + 1] = bare, "(library)"
            reports[#reports].per, reports[#reports].order = per, order
        end
        report("running")
        NS.SetByPath("enabled", false)
        report("stood down")
        NS.SetByPath("enabled", true)
    end
    return rows, reports, #buffer, NS
end

local rows, reports, _, NS = session(true)
local normal, steady = 0, 0
print("Lines per step, logging on:")
for _, r in ipairs(rows) do
    if not VERBOSE then print(("%4d  %s"):format(r.n, r.name)) end
    if r.quiet then steady = steady + r.n elseif not r.name:find("^%(first%)") then normal = normal + r.n end
end
print(("normal session (steps 1 to 3): %d lines"):format(normal))
print(("steady state (step 4, 100 passes): %d lines"):format(steady))
for _, r in ipairs(reports) do
    print(("report, %s: %d lines, capped=%s"):format(r.label, r.n, tostring(r.capped)))
    for _, s in ipairs(r.order) do print(("      %-14s %d lines"):format(s, r.per[s])) end
end

-- Logging off: the buffer stays empty, and what is called on a debug call's own lines is counted.
local calls, total = {}, 0
local names = { [tostring] = "tostring", [string.format] = "string.format", [table.concat] = "table.concat" }
local function hook()
    local caller = debug.getinfo(3, "Sl")
    if not caller then return end
    local file = caller.source:gsub("^@", ""):gsub("^%./", "")
    if not (spans[file] and spans[file][caller.currentline]) then return end
    local callee = debug.getinfo(2, "fSn")
    local src = callee.source or ""
    if src:find("DebugLog", 1, true) then return end
    local name = names[callee.func] or callee.name or "?"
    local id = file .. ":" .. caller.currentline .. " " .. name
    calls[id], total = (calls[id] or 0) + 1, total + 1
end
debug.sethook(hook, "c")
local _, _, off = session(false)
debug.sethook()
print(("logging off: %d lines in the buffer, %d calls made on the way to a debug call"):format(off, total))
local list = {}
for id, n in pairs(calls) do list[#list + 1] = ("%6d  %s"):format(n, id) end
table.sort(list)
for _, l in ipairs(list) do print(l) end
```
