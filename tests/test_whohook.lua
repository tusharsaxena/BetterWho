-- tests/test_whohook.lua — modules/WhoHook.lua: the typed /who replaced by Better Who's search, the
-- Blizzard Who list kept from popping and its chat lines kept quiet while Better Who searches, and
-- Better Who opened beside the Who list the player opens by hand (spec §3.1, §3.6, BW-WHOHOOK).
--
-- Each case boots its own addon in a mock holding Blizzard's side: the typed /who's handler in
-- SlashCmdList, the Who list's frames under this client's names (Retail: FriendsFrame and its
-- WhoFrame; WoW Forever: LFGWhoListFrame inside LFGParentFrame), the chat filter registry, the /who
-- GlobalStrings and a fake /who server.
local T = _G.BW_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local function row(name, over)
    local r = { fullName = name, fullGuildName = "", level = 60, raceStr = "Orc", classStr = "Warrior",
        filename = "WARRIOR", area = "Durotar", gender = 0 }
    for k, v in pairs(over or {}) do r[k] = v end
    return r
end

-- Blizzard's side, built in the mock before any addon file loads.
local function blizzard(m)
    local B = { calls = {}, filters = {}, sent = {}, toUi = {}, rows = {}, total = 0 }
    m.__blizzard = B
    m.SlashCmdList, m.hash_SlashCmdList = {}, {}
    B.original = function(msg, editBox) B.calls[#B.calls + 1] = { msg = msg, editBox = editBox } end
    m.SlashCmdList.WHO = B.original
    B.events = m.CreateFrame("Frame")
    B.events:RegisterEvent("WHO_LIST_UPDATE")
    if T.forever then
        B.list, B.dock = B.events, m.CreateFrame("Frame")
        m.LFGWhoListFrame, m.LFGParentFrame = B.list, B.dock
    else
        B.dock = B.events
        B.list = m.CreateFrame("Frame", nil, B.events)
        m.FriendsFrame, m.WhoFrame = B.dock, B.list
    end
    -- Blizzard's windows start hidden (hidden="true" in their XML)
    B.list:Hide()
    B.dock:Hide()
    m.ChatFrameUtil = { AddMessageEventFilter = function(event, fn)
        B.filters[#B.filters + 1] = { event = event, fn = fn }
    end }
    m.WhoFrame_GetDefaultWhoCommand = function() return 'z-"Orgrimmar" 57-63' end
    m.Enum = m.Enum or {}
    m.Enum.SocialWhoOrigin = { Chat = 1, Item = 2 }
    B.origins = {}
    m.C_FriendList = {
        SendWho = function(text, origin)
            B.sent[#B.sent + 1] = text
            B.origins[#B.sent] = origin
        end,
        SetWhoToUi = function(on) B.toUi[#B.toUi + 1] = on end,
        GetNumWhoResults = function() return #B.rows, B.total end,
        GetWhoInfo = function(i) return B.rows[i] end,
    }
    return B
end

local function boot()
    local iNS, m = T.enableAddon{ mock = blizzard }
    return iNS, m, m.__blizzard
end

-- The reply to the query in flight: rows in place, WHO_LIST_UPDATE fired to the addon.
local function reply(iNS, B, rows)
    B.rows, B.total = rows, #rows
    iNS.addon.OnWhoListUpdate(iNS.addon, "WHO_LIST_UPDATE")
end

-- The one CHAT_MSG_SYSTEM filter the addon put in: answers whether `line` is dropped.
local function dropped(B, line)
    assertEqual(#B.filters, 1, "one chat filter installed")
    assertEqual(B.filters[1].event, "CHAT_MSG_SYSTEM")
    return B.filters[1].fn(nil, "CHAT_MSG_SYSTEM", line) == true
end

local WHO_LINE = "|Hplayer:Zul|h[Zul]|h: Level 42 Orc Warrior <Raiders> - Orgrimmar"
local WHO_LINE_NOGUILD = "|Hplayer:Kim|h[Kim]|h: Level 12 Orc Warrior - Durotar"
local TOTAL_LINE = "1 |4player:players; total"

test("whohook_replace_on: a typed /who runs Better Who's search, keeps Blizzard's list shut and its chat lines quiet", function()
    local iNS, m, B = boot()
    -- red under: a hook that never wraps SlashCmdList.WHO
    assertTrue(m.SlashCmdList.WHO ~= B.original, "the typed /who's handler is Better Who's")
    local box = {}
    m.SlashCmdList.WHO("n-Zul", box)
    assertEqual(#B.calls, 0, "Blizzard's handler did not run")
    assertEqual(B.sent[1], 'n-"Zul"', "the runner sent the query (as the planner writes it)")
    assertTrue(iNS.WhoRunner.State().waiting)
    assertTrue(iNS.Window.IsShown(), "the main window opened")
    -- red under: a Sync that leaves Blizzard's list on WHO_LIST_UPDATE (it pops on every reply)
    assertFalse(B.events:IsEventRegistered("WHO_LIST_UPDATE"), "Blizzard's list does not hear the reply")
    -- the chat's result lines and the total are dropped while the search waits; others pass
    assertTrue(dropped(B, WHO_LINE), "a guild row is quiet")
    assertTrue(dropped(B, WHO_LINE_NOGUILD), "a guildless row is quiet")
    assertTrue(dropped(B, TOTAL_LINE), "the total is quiet")
    assertFalse(dropped(B, "You are now Away."), "an unrelated system line passes")
    assertFalse(dropped(B, T.secret(WHO_LINE)), "a secret line is never read, so it passes")
    reply(iNS, B, { row("Zul", { fullGuildName = "Raiders", level = 42, area = "Orgrimmar" }) })
    assertEqual(#iNS.WhoRunner.Results(), 1, "the reply is the search's")
    assertTrue(iNS.Store.Person(iNS.Store.Key("Zul")) ~= nil, "and recorded")
    assertTrue(dropped(B, TOTAL_LINE), "a line just after the reply is still quiet")
    m.__now = m.__now + 60
    assertFalse(dropped(B, WHO_LINE), "a minute later the chat's /who lines pass again")
    -- an empty /who searches Blizzard's own default (the zone and levels around the player's)
    m.SlashCmdList.WHO("", box)
    assertEqual(B.sent[2], 'z-"Orgrimmar" 57-63')
    assertEqual(#B.calls, 0)
end)

test("whohook_replace_off_passthrough: with Replace /who output off, the typed /who goes to the game as typed, with no Blizzard Lua run under Better Who", function()
    local iNS, m, B = boot()
    iNS.db.profile.hooks.who = false
    iNS.WhoHook.Sync()
    -- red under: a Sync that keeps Blizzard's list off WHO_LIST_UPDATE once the setting is off
    assertTrue(B.events:IsEventRegistered("WHO_LIST_UPDATE"), "Blizzard's list hears replies again")
    local box = {}
    m.SlashCmdList.WHO("n-Zul", box)
    -- red under: a pass-through that calls Blizzard's handler from Better Who's wrapper, so its
    -- ShowWhoPanel (PanelTemplates_SetTab, ShowUIPanel) runs under Better Who's taint
    -- (events-frames-taint-§10, M3 review)
    assertEqual(#B.calls, 0, "Blizzard's handler is never called from the wrapper")
    assertEqual(B.sent[1], "n-Zul", "the line reaches the server exactly as typed")
    assertEqual(B.origins[1], 1, "with the origin Blizzard's own /who passes (Enum.SocialWhoOrigin.Chat)")
    assertFalse(iNS.WhoRunner.State().running, "no Better Who search")
    assertFalse(iNS.Window.IsShown(), "and nothing opened")
    assertFalse(dropped(B, WHO_LINE), "the chat's /who lines pass")
    -- an empty /who: Blizzard's default query, with the reply asked for on the list, so the list
    -- opens through Blizzard's own WHO_LIST_UPDATE handler (an event, never Better Who's call)
    m.SlashCmdList.WHO("  ", box)
    assertEqual(#B.calls, 0, "an empty /who runs no Blizzard handler either")
    assertEqual(B.sent[2], 'z-"Orgrimmar" 57-63', "the default query went out")
    assertEqual(B.toUi[#B.toUi], true, "its reply goes to the list, which shows itself")
    -- a stood-down addon passes the typed /who through the same way, whatever the setting
    iNS.db.profile.hooks.who = true
    iNS.SetByPath("enabled", false)
    assertTrue(B.events:IsEventRegistered("WHO_LIST_UPDATE"), "the stand-down gives the event back")
    m.SlashCmdList.WHO("n-Kim", box)
    assertEqual(#B.calls, 0, "stood down, no Blizzard handler under Better Who")
    assertEqual(B.sent[3], "n-Kim")
    iNS.SetByPath("enabled", true)
    assertFalse(B.events:IsEventRegistered("WHO_LIST_UPDATE"), "the stand-up takes it again")
    -- the setting on, a query Better Who refuses (it formats to nothing) still reaches the game as typed
    m.SlashCmdList.WHO("n-", box)
    assertEqual(#B.calls, 0, "a refused query runs no Blizzard handler")
    assertEqual(B.sent[4], "n-")
    -- the game's Who list switched off: nothing is sent at all
    m.C_GameRules = { IsGameRuleActive = function() return true end }
    m.Enum = m.Enum or {}
    m.Enum.GameRule = { IngameWhoListDisabled = 7 }
    m.SlashCmdList.WHO("n-Bob", box)
    assertEqual(#B.sent, 4, "a switched-off Who list sends nothing")
    assertEqual(#B.calls, 0)
end)

test("whohook: the typed /who is wrapped only once Replace /who output is on with the addon up", function()
    local iNS, m = T.bootAddon{ mock = blizzard }
    local B = m.__blizzard
    iNS.db.profile.skin.pickerSeen = true
    iNS.db.profile.hooks.who = false
    iNS.addon:OnEnable()
    -- red under: an install that wraps SlashCmdList.WHO whatever the setting says
    assertTrue(m.SlashCmdList.WHO == B.original, "with Replace off the game's /who entry is never written")
    assertFalse(iNS.WhoHook.State().wrapped)
    iNS.db.profile.hooks.who = true
    iNS.WhoHook.Sync()
    assertTrue(m.SlashCmdList.WHO ~= B.original, "turning it on wraps the entry")
    assertTrue(iNS.WhoHook.State().wrapped)
end)

-- The window built and closed, its SetPoint calls recorded (the mock's frames keep no anchors).
local function spyPoints(iNS)
    iNS.Window.Show()
    iNS.Window.Hide()
    local f = iNS.Window.Frame()
    local rec = { calls = 0 }
    rawset(f, "SetPoint", function(_, ...)
        rec.calls = rec.calls + 1
        rec.last = { ... }
    end)
    return f, rec, function() rawset(f, "SetPoint", nil) end
end

test("whohook_whoframe_opens_alongside: the Who list opened by hand opens Better Who docked beside it", function()
    local iNS, m, B = boot()
    local f, rec, unspy = spyPoints(iNS)
    assertFalse(B.events:IsEventRegistered("WHO_LIST_UPDATE"))
    B.list:Show()
    B.list:__fire("OnShow")
    -- red under: no OnShow hook on the list
    assertTrue(iNS.Window.IsShown(), "Better Who opened")
    assertEqual(rec.last[1], "TOPLEFT")
    assertEqual(rec.last[2], B.dock, "docked to the Who list's window")
    assertEqual(rec.last[3], "TOPRIGHT", "on its right")
    -- red under: a Sync that keeps the list deaf while the player has it open
    assertTrue(B.events:IsEventRegistered("WHO_LIST_UPDATE"), "the open list hears its replies")
    -- a search made in Blizzard's list is still recorded
    reply(iNS, B, { row("Kim", { level = 12 }) })
    assertTrue(iNS.Store.Person(iNS.Store.Key("Kim")) ~= nil, "the Who list's result is a sighting")
    assertEqual(#iNS.WhoRunner.Results(), 0, "but no Better Who search result")
    -- closing the list takes the event away again; closing Better Who puts it back where it was saved
    B.list:Hide()
    B.list:__fire("OnHide")
    assertFalse(B.events:IsEventRegistered("WHO_LIST_UPDATE"), "a shut list cannot pop")
    iNS.Window.Hide()
    f:__fire("OnHide")
    assertTrue(rec.last[2] ~= B.dock, "undocked once closed")
    assertEqual(iNS.db.profile.window.point, nil, "the dock was never saved")
    unspy()
    -- with the Who list hook off, opening the list opens nothing
    iNS.db.profile.hooks.whoFrame = false
    B.list:Show()
    B.list:__fire("OnShow")
    assertFalse(iNS.Window.IsShown(), "the hook is off")
    B.list:Hide()
    B.list:__fire("OnHide")
    -- stood down, the hooks (which cannot be removed) do nothing
    iNS.db.profile.hooks.whoFrame = true
    iNS.SetByPath("enabled", false)
    m.__fireHooks({ name = "OnShow", target = B.list })
    assertFalse(iNS.Window.IsShown(), "a stood-down addon opens nothing")
    iNS.SetByPath("enabled", true)
end)

test("whohook: an already open Better Who is left where it is", function()
    local iNS, _, B = boot()
    local _, rec, unspy = spyPoints(iNS)
    iNS.Window.Show()
    local before = rec.calls
    B.list:Show()
    B.list:__fire("OnShow")
    assertEqual(rec.calls, before, "not moved beside the list")
    unspy()
end)

test("whohook: the Who list loaded after login is hooked on its ADDON_LOADED", function()
    local iNS, m = T.enableAddon{ mock = function(mm)
        blizzard(mm)
        mm.__late = { FriendsFrame = mm.FriendsFrame, WhoFrame = mm.WhoFrame,
            LFGWhoListFrame = mm.LFGWhoListFrame, LFGParentFrame = mm.LFGParentFrame }
        mm.FriendsFrame, mm.WhoFrame, mm.LFGWhoListFrame, mm.LFGParentFrame = nil, nil, nil, nil
    end }
    local B = m.__blizzard
    assertTrue(B.events:IsEventRegistered("WHO_LIST_UPDATE"), "nothing to guard before the list loads")
    for k, v in pairs(m.__late) do m[k] = v end
    iNS.addon.OnWhoHookAddonLoaded(iNS.addon, "ADDON_LOADED", "Blizzard_FriendsFrame")
    assertFalse(B.events:IsEventRegistered("WHO_LIST_UPDATE"), "guarded once loaded")
    B.list:Show()
    B.list:__fire("OnShow")
    assertTrue(iNS.Window.IsShown(), "and its OnShow is hooked")
end)

test("whohook: Compat's /who seams answer nothing without Blizzard's side", function()
    local C = T.NS.Compat
    local m = T.mocks
    local saved = { m.SlashCmdList, m.FriendsFrame, m.WhoFrame, m.LFGWhoListFrame, m.LFGParentFrame }
    m.SlashCmdList, m.FriendsFrame, m.WhoFrame, m.LFGWhoListFrame, m.LFGParentFrame = nil, nil, nil, nil, nil
    assertEqual(C.SlashWho(), nil)
    assertFalse(C.SetSlashWho(function() end))
    assertEqual(C.WhoListFrames(), nil)
    assertEqual(C.DefaultWhoQuery(), nil)
    m.SlashCmdList, m.FriendsFrame, m.WhoFrame, m.LFGWhoListFrame, m.LFGParentFrame =
        saved[1], saved[2], saved[3], saved[4], saved[5]
end)

test("whohook: Compat takes a chat filter out by the client's call, its older one, or says it cannot", function()
    local C, m = T.NS.Compat, T.mocks
    local util, old = m.ChatFrameUtil, m.ChatFrame_RemoveMessageEventFilter
    local fn, out = function() end, {}
    local function note(which) return function(event, f) out[#out + 1] = { which, event, f } end end
    local ok, err = pcall(function()
        m.ChatFrameUtil = { RemoveMessageEventFilter = note("new") }
        m.ChatFrame_RemoveMessageEventFilter = note("old")
        assertTrue(C.RemoveChatFilter("CHAT_MSG_SYSTEM", fn))
        assertEqual(out[1][1], "new")
        assertEqual(out[1][2], "CHAT_MSG_SYSTEM")
        assertEqual(out[1][3], fn, "by the reference it was added with")
        m.ChatFrameUtil = nil
        assertTrue(C.RemoveChatFilter("CHAT_MSG_SYSTEM", fn))
        assertEqual(out[2][1], "old")
        m.ChatFrame_RemoveMessageEventFilter = nil
        assertFalse(C.RemoveChatFilter("CHAT_MSG_SYSTEM", fn), "no way out")
        assertFalse(C.RemoveChatFilter(nil, fn))
        assertFalse(C.RemoveChatFilter("CHAT_MSG_SYSTEM", nil))
        assertEqual(#out, 2)
    end)
    m.ChatFrameUtil, m.ChatFrame_RemoveMessageEventFilter = util, old
    if not ok then error(err, 0) end
end)

test("whohook: on a client that cannot take the filter out it is added once, and passes every line while off", function()
    -- red under: a stand-down that forgets a filter it could not remove, so each re-enable adds another
    local iNS, _, B = boot()
    iNS.SetByPath("enabled", false)
    assertEqual(#B.filters, 1, "precondition: this client has no removal call")
    assertFalse(dropped(B, WHO_LINE), "every line passes while off")
    iNS.SetByPath("enabled", true)
    assertEqual(#B.filters, 1, "not added a second time")
end)
