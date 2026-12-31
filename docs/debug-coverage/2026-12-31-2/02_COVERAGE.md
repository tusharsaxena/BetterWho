# Better Who: debug coverage, coverage and counts, 2026-12-31, second pass

## Each flow against the output

F1 to F29 are covered as the earlier plans left them, and the two gaps of the first pass are closed.

| Flow | Trace | Report | Not covered |
|---|---|---|---|
| F12 stars, tags, notes | `[Store]` when stored, cleared or refused | none | nothing |
| F28 text not saved | a refusal | `typed and not saved` | nothing |
| F29 a zone added | `[Set]`, and a chat line when it is on the list already | settings | nothing |
| F30 your own card read as it opens | `[UI]` for the card; `[Inspect]` for the read, its wait or its refusal, on change | `own character` | nothing |
| F31 your skills over the statistics | none: the read's line says tries and slots alone | none | whether the skill list answered, and whether it raised anything (DC-1) |

## Bug reports tried

The repository still has one bug on record (`gh issue list --label bug --state all`), closed, and the CurseForge journal has no
comment on the addon. The others are the ones the flows make likely.

| Report | From the log and the report today |
|---|---|
| "`/who` stays quiet after a search" (#1) | Yes. The search, its end and the hold on the client's list each have a line. |
| "I am not in my own history" | Yes. A read that waits, is refused or keeps no sighting says why. |
| "The note I typed is not there" | Yes. A stored note has a line, so has a refused one, and the report counts what is not saved. |
| "My card shows Fishing 265, and I have 290" (the owner's, 2026-12-31, fixed in d3f7fda) | No. The read has its line, but nothing says whether the game's skill list answered or was used. |
| "My history got smaller, and I keep 90 days" | Yes. The prune says how many went to make room, and the report how full the file is. |

## The counts

Made headless, with the suite's fakes, by the script below. They are not counts from the game. The middle column is the first pass's
own script, played again after its two rows were built.

| WoW Forever | First pass | Its rows built | This script |
|---|---|---|---|
| Lines in a normal session, the steps of 2026-12-28 | 152 | 152 | 151 |
| Lines in the steps added on 2026-12-30 (`+2`) | 38 | 38 | 38 |
| Lines in the steps of the first pass (`+3`) | 15 | 16 | 16 |
| Lines in the steps added now (`+4`) | none | none | 12 |
| Lines in a steady state of 100 passes | 0 | 0 | 0 |
| Lines in the report, running, of 1200 allowed | 56 | 57 | 57 |
| Lines in the report, stood down | 41 | 41 | 41 |
| Lines written with logging off | 0 | 0 | 0 |
| Calls made beside a debug call with logging off | 5 | 5 | 5, the paths' own conditions |

The new steps open the History tab before the old ones do, which moves a few of the old steps' lines and takes one away. Your own card
opened 100 times writes 100 lines, one `[UI]` line for each opening, which is an act of the player's; the reads behind them add none.

```text
Lines per step, logging on:
   5  1 login, then debug on
   4  2 /who: a search with 12 results
   6  2 /who: over the cap, split, stopped
   7  2 /who: no reply, then a late one
   1  2 /who: refused, no query
   1  2 /who: a word with nothing to fill in
   2  2 /who: the client refuses it
   1  2 /who: a reply nobody here asked for
   6  2 /who: typed in chat
   3  2 /who: typed, *Replace /who output* off
   1  2 seen: a target, new
   2  2 seen: a target of the other faction
   1  2 seen: a target that is no player
   4  2 seen: a never-record zone
   4  2 seen: recording off
   0  2 seen: 20 nameplates
   0  2 seen: a mouseover
   4  2 inspect: the target, by hand
   4  2 inspect: no reply
   0  2 inspect: a fresh one is not asked again
   1  2 inspect: one's own faction only
   4  2 statistics: no answer
   1  2 look up: nobody targeted
   6  2 look up: the target
   4  2 shift-click on a name
   1  2 shift-click with a chat box open
   5  2 group: formed
   7  2 group: a dungeon, a boss, complete
   8  2 group: over
   8  2 group: a minute long, no summary
   1  2 contact: a whisper
   3  2 contact: a whisper in a never-record zone
   4  2 edit: stars, a tag, a note, always keep
   2  2 delete: a sighting, then the player
   9  2 saved search: made, run, deleted
   1  2 retention: a prune that removes
   7  2 purge: refused in test mode, then done
   1  +2 own character: a read
   4  +2 own character: asked in a fight, read after it
   9  +2 own character: asked in test mode
   3  +2 own character: its name cannot be read yet
   4  +2 own character: a zone never recorded
   2  +2 own character: forgotten, then asked again
   4  +2 own character: looked up
   1  +2 own character: your own /who row
   3  +2 API: a card for another addon
   1  +2 API: a name that is no player's
   5  +2 API: while off
   1  +2 retention: a prune over the file's budget
   2  +3 a card opened
   0  +3 save box: a note typed, not saved
   1  +3 save box: Enter
   0  +3 save box: the card closed with a note not saved
   2  +3 a card opened again
   1  +3 save box: a save refused, the history changed under it
   0  +3 a card closed
   2  +3 Master scale and opacity
   2  +3 a zone added, and added again
   6  +3 an export test mode cuts across
   4  +4 save box: a tag refused, then added
   3  +4 own card: opened, with no skill list
   1  +4 own card: opened again, a profession raised
   4  +4 own card: forgotten, then opened
   1  3 window: opened
   2  3 tab: search
   2  3 tab: history
   2  3 tab: insights
   2  3 tab: guilds
   4  3 full card, statistics window, both closed
   0  3 window: closed
   2  3 a setting
   2  3 combat: in and out
   6  3 off, a refusal, on
   0  (first) the same 20 nameplates
   0  4 the same 20 nameplates x100
   1  (first) the same target
   0  4 the same target x100
   0  (first) the same mouseover
   0  4 the same mouseover x100
   0  (first) the same group
   0  4 the same group x100
   1  (first) a talk with one player
   0  4 a talk with one player x100
   0  (first) History painted
   0  4 History painted x100
   0  (first) the unit tooltip
   0  4 the unit tooltip x100
   1  (first) a prune with nothing to remove
   0  4 a prune with nothing to remove x100
   0  (first) + the scan bars looked at
   0  4 + the scan bars looked at x100
   0  (first) + your own character read, nothing changed
   0  4 + your own character read, nothing changed x100
 100  (acts) your own card opened 100 times, nothing changed
normal session (steps 1 to 3): 151 lines
the steps added since 2026-12-28 (+2): 38 lines
the steps added since 2026-12-30 (+3): 16 lines
the steps added since the first bundle of 2026-12-31 (+4): 12 lines
steady state (step 4, 100 passes): 0 lines
report, running: 57 lines, capped=false
      identity       5 lines
      settings       8 lines
      state          17 lines
      integrations   5 lines
      skin           2 lines
      rejected       1 lines
      (library)      19 lines
report, stood down: 41 lines, capped=false
      identity       5 lines
      settings       8 lines
      state          1 lines
      integrations   5 lines
      skin           2 lines
      rejected       1 lines
      (library)      19 lines
logging off: 0 lines in the buffer, 5 calls made on the way to a debug call
     1  modules/Saved.lua:693 data
     2  modules/Hooks.lua:126 setting
     2  modules/WhoHook.lua:122 WhoListDisabled
```

Not measured: the player menus (the fakes have no menu), a secret value in combat, a history of more than 400 people, the guild
list, and what the game's own skill list answers.

The commit gate, at the evaluated commit: 1391 passed, 0 failed, 1 skipped; luacheck 0 warnings, 0 errors in 203 files; 45 frame
budgets, 0 over (`reportDiagnostics` 82,567 bytes of 83,000); no function above CCN 15.

## The measuring script

```lua
-- measure.lua: the session of the first bundle of 2026-12-31 with what came since (the steps marked +4), one normal session of Better Who, headless, with its console lines counted.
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

    -- + the flows added since 2026-12-28: one's own character, the public API, the scan bar, the file's budget
    local Self = NS.Self
    local function own(event, ...)   -- an event that asks for a read, long after the last one, and the read
        clock = clock + 60 fire(event or "PLAYER_LEVEL_UP", ...) timers(8)
    end
    NS.Inspect.Reset() NS.InspectStats.Reset() NS.addon:CancelAllTimers() Self.Reset()
    step("+2 own character: a read", function() own() end)
    step("+2 own character: asked in a fight, read after it", function()
        combat = true own() combat = false fire("PLAYER_REGEN_ENABLED") timers(8)
    end)
    step("+2 own character: asked in test mode", function() NS.ToggleTestMode() own() NS.ToggleTestMode() timers(8) end)
    step("+2 own character: its name cannot be read yet", function()
        local real = NS.Compat.OwnPlayer
        NS.Compat.OwnPlayer = function() return nil end own() NS.Compat.OwnPlayer = real
    end)
    step("+2 own character: a zone never recorded", function()
        NS.SetByPath("capture.zones", { "Westfall" }) own() NS.SetByPath("capture.zones", {})
    end)
    step("+2 own character: forgotten, then asked again", function() S.Forget(Self.Key()) own() end)
    step("+2 own character: looked up", function() Self.Reset() units.target = nil
        local real = NS.Compat.UnitGUID
        NS.Compat.UnitGUID = function(u) return real(u == "target" and "player" or u) end
        NS.Hooks.LookUpTarget() timers(8) NS.Compat.UnitGUID = real NS.Popup.Hide()
    end)
    step("+2 own character: your own /who row", function()
        local n, r = NS.Compat.UnitCharacterName("player")
        NS.Capture.FromWho({ name = n, realm = r, level = 60, zone = "Westfall" })
    end)
    step("+2 API: a card for another addon", function() NS.API.v1.OpenCard("Zul Sunforge") NS.Popup.Hide() end)
    step("+2 API: a name that is no player's", function() NS.API.v1.OpenCard("|Kq1|k") end)
    step("+2 API: while off", function()
        NS.SetByPath("enabled", false) NS.API.v1.OpenCard("Zul Sunforge") NS.SetByPath("enabled", true)
    end)
    step("+2 retention: a prune over the file's budget", function()
        local b, f = S.CONSTANT_BUDGET, S.SIGHTINGS_FLOOR
        S.CONSTANT_BUDGET, S.SIGHTINGS_FLOOR = 40, 1
        while not S.Prune(stamp(), 1000) do end
        S.CONSTANT_BUDGET, S.SIGHTINGS_FLOOR = b, f
    end)
    -- +3 the flows added since 2026-12-30: text typed on a card and stored by Enter or Save alone, scale on every window,
    -- a zone added on the settings page, an export a change of world ends
    S.SetRating(k, 3)   -- someone for the card
    local function write(box, text) box:SetFocus() box:SetText(text) box:__fire("OnTextChanged", true) end
    local function enter(box) box:__fire("OnEnterPressed") box:__fire("OnTextChanged", false) end
    local f
    step("+3 a card opened", function() NS.Popup.Show(k) f = NS.Popup.Frame() end)
    step("+3 save box: a note typed, not saved", function() write(f.note.box, "my words") end)
    step("+3 save box: Enter", function() enter(f.note.box) end)
    step("+3 save box: the card closed with a note not saved", function() write(f.note.box, "other words") NS.Popup.Hide() end)
    step("+3 a card opened again", function() NS.Popup.Show(k) end)
    step("+3 save box: a save refused, the history changed under it", function()
        local real = S.World
        S.World = function() return "another" end enter(f.note.box) S.World = real
    end)
    step("+3 a card closed", function() NS.Popup.Hide() end)
    step("+3 Master scale and opacity", function() NS.SetByPath("scale", 1.1) NS.SetByPath("alpha", 0.9) end)
    step("+3 a zone added, and added again", function() NS.PageRows.AddZone("Durotar") NS.PageRows.AddZone("durotar") NS.SetByPath("capture.zones", {}) end)
    step("+3 an export test mode cuts across", function()
        local st = {}
        NS.Reads.SameWorld(st) NS.ToggleTestMode() NS.Reads.SameWorld(st) NS.ToggleTestMode()
    end)
    -- +4 what came since the first bundle of 2026-12-31: a tag refused, your own card read as it opens, your skills as they are now
    step("+4 save box: a tag refused, then added", function()
        NS.MainWindow.ShowCard(k)
        local line = NS.Window.Frame().cardHost.card.tagLine
        NS.Card.OpenTagLine(line) write(line.box, "my tag")
        local real = S.World
        S.World = function() return "another" end enter(line.box) S.World = real
        enter(line.box) NS.MainWindow.ClearCard()
    end)
    timers(8) Self.Reset()
    step("+4 own card: opened, with no skill list", function() NS.MainWindow.ShowCard(Self.Key(), "history") timers(8) end)
    step("+4 own card: opened again, a profession raised", function()
        m.C_SkillInfo = { GetNumSkillLines = function() return 1 end,
            GetSkillLineInfo = function() return { rank = 290, skillID = 356 } end, GetSkillLineInfoByID = function() end }
        NS.MainWindow.ClearCard() NS.MainWindow.ShowCard(Self.Key(), "history") timers(8)
        local st = S.Statistics(Self.Key())
        assert(st and st.values[1519] == 290, "the raised skill is stored")
    end)
    step("+4 own card: forgotten, then opened", function()
        S.Forget(Self.Key()) NS.MainWindow.ClearCard()
        NS.MainWindow.ShowCard(Self.Key(), "history") timers(8)
        if VERBOSE then print("   > back in the history: " .. tostring(S.Person(Self.Key()) ~= nil)) end
        NS.MainWindow.ClearCard() NS.Window.Hide()
    end)
    NS.addon:CancelAllTimers() Self.Reset() NS.Inspect.Reset()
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
    warm("+ the scan bars looked at", function() NS.ScanBar.Look() end)
    NS.addon:CancelAllTimers() Self.Reset()
    warm("+ your own character read, nothing changed", function() own("UNIT_INVENTORY_CHANGED", "player") end)
    step("(acts) your own card opened 100 times, nothing changed", function()   -- each opening is an act and has its [UI] line
        for _ = 1, 100 do NS.MainWindow.ShowCard(Self.Key(), "history") timers(8) NS.MainWindow.ClearCard() end
    end)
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
local normal, steady, added, latest, newest = 0, 0, 0, 0, 0
print("Lines per step, logging on:")
for _, r in ipairs(rows) do
    if not VERBOSE then print(("%4d  %s"):format(r.n, r.name)) end
    if r.name:find("^%+4") then newest = newest + r.n elseif r.name:find("^%+3") then latest = latest + r.n elseif r.name:find("^%+") then added = added + r.n
    elseif r.quiet then steady = steady + r.n elseif not r.name:find("^%(") then normal = normal + r.n end
end
print(("normal session (steps 1 to 3): %d lines"):format(normal))
print(("the steps added since 2026-12-28 (+2): %d lines"):format(added))
print(("the steps added since 2026-12-30 (+3): %d lines"):format(latest))
print(("the steps added since the first bundle of 2026-12-31 (+4): %d lines"):format(newest))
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
