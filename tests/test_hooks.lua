-- tests/test_hooks.lua — modules/Hooks.lua: the full card's ways in from chat, the player menus and
-- (Retail) the Group Finder's applicants (spec §3.2 to §3.5, BW-HOOKS).
--
-- Each case boots its own addon in a mock holding Blizzard's side: SetItemRef (post-hooked, fired
-- through the kit's hook record), the modified-click and edit-box reads, the name dialogs, the menu
-- registry (Menu.ModifyMenu, its callbacks kept per tag) and, on Retail, the applicant row painter and
-- C_LFGList's member read. NS.Popup is stubbed per case (the full card is BW-POPUP's), so a case
-- reads which key the hook asked it to show.
local T = _G.BW_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local APPLICANT_PAINTER = "LFGListApplicationViewer_UpdateApplicantMember"

-- Blizzard's side, built in the mock before any addon file loads.
local function blizzard(m)
    local B = { menus = {}, sent = {}, modified = true, editBox = nil, dialog = nil, applicants = {} }
    m.__blizzard = B
    m.SetItemRef = function() end
    m.IsModifiedClick = function(action) return action == "CHATLINK" and B.modified end
    m.ChatFrameUtil = { GetActiveWindow = function() return B.editBox end,
        AddMessageEventFilter = function() end }
    m.StaticPopup_Visible = function(which) return B.dialog == which and "StaticPopup1" or nil end
    m.Menu = { ModifyMenu = function(tag, fn)
        B.menus[tag] = B.menus[tag] or {}
        local list = B.menus[tag]
        list[#list + 1] = fn
    end }
    m.C_FriendList = { SendWho = function(text) B.sent[#B.sent + 1] = text end, SetWhoToUi = function() end,
        GetNumWhoResults = function() return 0, 0 end, GetWhoInfo = function() return nil end }
    m.LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Warrior", DRUID = "Druid", DEATHKNIGHT = "Death Knight" }
    m[APPLICANT_PAINTER] = function() end
    m.C_LFGList = { GetApplicantMemberInfo = function(appID, idx)
        local a = B.applicants[appID]
        return a and a[idx]
    end }
    return B
end

-- A booted addon, Blizzard's side and the popup stub's record of the keys shown.
local function boot()
    local iNS, m = T.enableAddon{ mock = blizzard }
    local shown = {}
    iNS.Popup = { Key = function() return nil end, Show = function(key) shown[#shown + 1] = key end }
    return iNS, m, m.__blizzard, shown
end

-- A player link as the chat writes it: "player:Name[-Realm]:lineID:chatType:target".
local function playerLink(name) return "player:" .. name .. ":42:WHISPER:" .. name end
local function linkName() return T.forever and "Zul Ironsky" or "Zul-Stormrage" end

local function shiftClick(m, link)
    m.__fireHooks({ name = "SetItemRef", kind = "hooksecurefunc" }, link, "[Zul]", "LeftButton", {})
end

-- The menu Blizzard builds for `tag`: every callback registered on it run on a fresh root that
-- records its entries. Answers the buttons ({ text, fn }) and the divider count.
local function openMenu(B, tag, contextData)
    local root = { buttons = {}, dividers = 0 }
    function root:CreateDivider() self.dividers = self.dividers + 1 end
    function root:CreateButton(text, fn)
        self.buttons[#self.buttons + 1] = { text = text, fn = fn }
        return {}
    end
    for _, fn in ipairs(B.menus[tag] or {}) do fn({}, root, contextData) end
    return root
end

test("hooks_shiftclick_opens_popup: shift-clicking a player's name in chat opens the full card", function()
    local iNS, m, B, shown = boot()
    -- red under: no SetItemRef post-hook
    shiftClick(m, playerLink(linkName()))
    assertEqual(#shown, 1, "the full card opened")
    assertEqual(shown[1], iNS.Store.Key(linkName()), "for the clicked player's key")
    -- red under: a hook that sends its own /who on top of the game's (probe P-SHIFT: the game sends
    -- one for the exact name on this click; a second would be throttled)
    assertEqual(#B.sent, 0, "Better Who sends no second /who")
    -- a player never seen and gone offline still opens a card (the popup says "never seen", RF1)
    shiftClick(m, playerLink("Nobody"))
    assertEqual(shown[2], iNS.Store.Key("Nobody"), "an unknown player opens the card too")
    -- not a player link, not a modified click, a GM link, a secret link: nothing
    shiftClick(m, "item:19019::::::::60:::::")
    shiftClick(m, "playerGM:Blizz:1")
    shiftClick(m, T.secret(playerLink("Zul")))
    B.modified = false
    shiftClick(m, playerLink("Zul"))
    assertEqual(#shown, 2, "only a shift-click on a player's name opens the card")
end)

test("hooks_shiftclick_chat_reply_recorded: the game's /who reply printed in chat refreshes the clicked person (M3 review)", function()
    local iNS, m = boot()
    local name = linkName()
    local key = iNS.Store.Key(name)
    local heard = {}
    local target = iNS.NewBusTarget()
    target:RegisterMessage(iNS.MSG.PERSON_UPDATED, function(_, k) heard[#heard + 1] = k end)
    shiftClick(m, playerLink(name))
    -- with the reply routed to chat no WHO_LIST_UPDATE fires (probe P-WHO4): the line is all there is
    -- a race and (on Retail) a class that hold a space
    local className, token = "Druid", "DRUID"
    if not T.forever then className, token = "Death Knight", "DEATHKNIGHT" end
    local line = "|Hplayer:" .. name .. "|h[" .. name:match("^[^%-]+") .. "]|h: Level 42 Night Elf " .. className
        .. " <Raiders> - Orgrimmar"
    m.__fireEvent("CHAT_MSG_SYSTEM", "You are now Away.")
    m.__fireEvent("CHAT_MSG_SYSTEM", line)
    -- red under: a shift-click that relies on WHO_LIST_UPDATE alone
    local p = iNS.Store.Person(key)
    assertTrue(p ~= nil, "the clicked person is recorded from the chat line")
    assertEqual(p.level, 42)
    assertEqual(p.guild, "Raiders")
    assertEqual(p.class, token, "the class read off the line's localized name")
    assertEqual(p.race, "Night Elf")
    assertEqual(heard[#heard], key, "and the card hears PERSON_UPDATED")
    -- another name's line, a line after the window, or one with no click before it records nothing
    local other = iNS.Store.Key("Bystander")
    m.__fireEvent("CHAT_MSG_SYSTEM", "|Hplayer:Bystander|h[Bystander]|h: Level 10 Orc Warrior - Durotar")
    assertEqual(iNS.Store.Person(other), nil, "a /who line for someone not clicked is not this hook's")
    shiftClick(m, playerLink("Kimu"))
    m.__now = m.__now + 60
    m.__fireEvent("CHAT_MSG_SYSTEM", "|Hplayer:Kimu|h[Kimu]|h: Level 10 Orc Warrior - Durotar")
    assertEqual(iNS.Store.Person(iNS.Store.Key("Kimu")), nil, "a line long after the click is not its reply")
    shiftClick(m, playerLink("Kimu"))
    m.__fireEvent("CHAT_MSG_SYSTEM", T.secret("|Hplayer:Kimu|h[Kimu]|h: Level 10 Orc Warrior - Durotar"))
    assertEqual(iNS.Store.Person(iNS.Store.Key("Kimu")), nil, "a secret line is never read")
    m.__fireEvent("CHAT_MSG_SYSTEM", "|Hplayer:Kimu|h[Kimu]|h: Level 10 Orc Warrior - Durotar")
    assertTrue(iNS.Store.Person(iNS.Store.Key("Kimu")) ~= nil, "a guildless line is read too")
    target:UnregisterAllMessages()
end)

test("hooks_open_ends_test_mode: a real player clicked in chat shows their own record, not \"never seen\"", function()
    local iNS, m, _, shown = boot()
    local name = linkName()
    local key = iNS.Store.Key(name)
    local line = "|Hplayer:" .. name .. "|h[" .. name .. "]|h: Level 53 Night Elf Hunter <Raiders> - Nethergarde Keep"
    shiftClick(m, playerLink(name))
    m.__fireEvent("CHAT_MSG_SYSTEM", line)
    iNS.ToggleTestMode()
    assertEqual(iNS.Store.Person(key), nil, "test mode hides the real people")
    shiftClick(m, playerLink(name))
    -- red under: a popup painted from the sample people, whatever the /who reply says
    assertEqual(iNS.IsTestMode(), false, "the click on a real player ends it")
    assertEqual(shown[#shown], key)
    assertEqual(iNS.Store.Person(key).level, 53)
    assertTrue(iNS.Sim:Start({ scenario = "who" }), "a simulation runs")
    assertEqual(iNS.Store.Person(key), nil, "which hides them too")
    shiftClick(m, playerLink(name))
    assertEqual(iNS.Sim:IsActive(), false, "the click ends it as well")
    assertEqual(iNS.Store.Person(key).level, 53)
    -- a player first met by the click
    iNS.ToggleTestMode()
    local other = name:gsub("^%a+", "Newcomer")
    shiftClick(m, playerLink(other))
    m.__fireEvent("CHAT_MSG_SYSTEM", (line:gsub(name:match("^%a+"), "Newcomer")))
    assertEqual((iNS.Store.Person(iNS.Store.Key(other)) or {}).level, 53, "the reply reaches the card")
end)

test("hooks_shiftclick_editbox_open_ignored: with the chat edit box open the click is Blizzard's alone", function()
    local _, m, B, shown = boot()
    -- the game inserts the name in the open edit box (ChatFrameUtil.InsertLink) and sends no /who
    B.editBox = {}
    shiftClick(m, playerLink(linkName()))
    -- red under: a hook that ignores the edit box
    assertEqual(#shown, 0, "an open edit box keeps the card shut")
    -- a name dialog (Add friend, Ignore, guild invite, channel invite) takes the name the same way
    B.editBox = nil
    B.dialog = "ADD_FRIEND"
    shiftClick(m, playerLink(linkName()))
    assertEqual(#shown, 0, "a name dialog keeps the card shut")
    B.dialog = nil
    shiftClick(m, playerLink(linkName()))
    assertEqual(#shown, 1, "with neither open the card opens")
end)

test("hooks_menu_entry_added: the chat-name and unit-frame menus carry a Better Who entry", function()
    local iNS, m, B, shown = boot()
    local brand = iNS.Constants.BRAND_SHORT
    -- red under: no Menu.ModifyMenu registration
    for _, tag in ipairs({ "MENU_UNIT_FRIEND", "MENU_UNIT_COMMUNITIES_GUILD_MEMBER", "MENU_UNIT_PLAYER",
        "MENU_UNIT_TARGET", "MENU_UNIT_FOCUS", "MENU_UNIT_PARTY", "MENU_UNIT_RAID_PLAYER",
        "MENU_UNIT_ENEMY_PLAYER", "MENU_UNIT_SELF" }) do
        assertEqual(#(B.menus[tag] or {}), 1, tag .. " carries one callback")
    end
    -- a chat name: the menu's context names the player (and, on a realm client, the server)
    local chat = openMenu(B, "MENU_UNIT_FRIEND", { name = "Zul", server = not T.forever and "Stormrage" or nil })
    assertEqual(#chat.buttons, 1, "one entry")
    assertEqual(chat.buttons[1].text, brand, "named Better Who")
    assertEqual(chat.dividers, 1, "set off by a divider")
    chat.buttons[1].fn()
    assertEqual(shown[1], iNS.Store.Key("Zul", not T.forever and "Stormrage" or nil), "the entry opens the card")
    -- a unit frame: the card opens and an inspectable unit is inspected (manual, out of the queue)
    m.__units.target = { name = "Kim", realm = nil, guid = "Player-1-0000KIM", level = 60, class = "Warrior",
        classToken = "WARRIOR", race = "Orc", sex = 2, canInspect = true }
    local asked = {}
    local realRequest = iNS.Inspect.Request
    iNS.Inspect.Request = function(unit, manual) asked[#asked + 1] = { unit = unit, manual = manual } end
    local unit = openMenu(B, "MENU_UNIT_TARGET", { unit = "target", name = "Kim" })
    assertEqual(#unit.buttons, 1, "the target's menu has the entry")
    unit.buttons[1].fn()
    assertEqual(shown[2], iNS.Store.Key("Kim"), "the target's card")
    assertEqual(#asked, 1, "an inspect was asked for")
    assertEqual(asked[1].unit, "target")
    assertTrue(asked[1].manual, "as a manual request")
    -- a unit that cannot be inspected opens the card and asks for nothing
    m.__units.target.canInspect = false
    openMenu(B, "MENU_UNIT_TARGET", { unit = "target" }).buttons[1].fn()
    assertEqual(#shown, 3)
    assertEqual(#asked, 1, "no inspect for a unit the client will not inspect")
    -- an NPC target (the TARGET menu is also an NPC's) and a menu with no name carry no entry
    m.__units.target = { name = "Thrall", guid = "Creature-0-1", player = false }
    assertEqual(#openMenu(B, "MENU_UNIT_TARGET", { unit = "target", name = "Thrall" }).buttons, 0, "no entry on an NPC")
    assertEqual(#openMenu(B, "MENU_UNIT_FRIEND", {}).buttons, 0, "no entry without a name")
    assertEqual(#openMenu(B, "MENU_UNIT_FRIEND", { name = T.secret("Zul") }).buttons, 0, "no entry on a secret name")
    iNS.Inspect.Request = realRequest
end)

test("hooks_menu_entry_own_frame: your own frame's menu opens your card and reads you again", function()
    local iNS, _, B, shown = boot()
    local asked, read = 0, 0
    iNS.Inspect.Request = function() asked = asked + 1 end
    iNS.Self.Rescan = function() read = read + 1 return true end
    local menu = openMenu(B, "MENU_UNIT_SELF", { unit = "player" })
    -- red under: no entry on MENU_UNIT_SELF, or a unit that must be another player
    assertEqual(#menu.buttons, 1)
    assertEqual(menu.buttons[1].text, iNS.Constants.BRAND_SHORT)
    assertEqual(menu.dividers, 1)
    menu.buttons[1].fn()
    assertEqual(shown[1], iNS.Self.Key())
    assertEqual(read, 1, "read by your own calls")
    assertEqual(asked, 0, "never an inspect of yourself")
    iNS.db.profile.hooks.unitMenu = false
    assertEqual(#openMenu(B, "MENU_UNIT_SELF", { unit = "player" }).buttons, 0, "the unit menus' setting covers it")
end)

test("hooks_applicant_retail_only: a look-up button on each Group Finder applicant, on Retail only", function()
    local iNS, m, B, shown = boot()
    local hooked = false
    for _, row in ipairs(m.__hooks()) do
        if row.kind == "hooksecurefunc" and row.name == APPLICANT_PAINTER then hooked = true end
    end
    if T.forever then
        -- red under: an applicant hook installed on WoW Forever (owner: Retail only)
        assertFalse(hooked, "WoW Forever's applicant rows are left alone")
        assertFalse(iNS.Compat.HookApplicantMember(function() end), "the seam declines on WoW Forever")
        return
    end
    -- red under: no post-hook on the applicant row painter
    assertTrue(hooked, "the applicant row painter is post-hooked")
    local member = m.CreateFrame("Frame")
    B.applicants[7] = { "Zul-Stormrage", "Kim" }
    m.__fireHooks({ name = APPLICANT_PAINTER }, member, 7, 1, "applied")
    local btn = iNS.Hooks.ApplicantButton(member)
    assertTrue(btn ~= nil, "the row has a look-up button")
    assertTrue(btn:IsShown(), "shown")
    btn:__fire("OnClick", "LeftButton")
    assertEqual(shown[1], iNS.Store.Key("Zul-Stormrage"), "the button opens the applicant's card")
    -- the row repainted for another member reuses the button and looks that one up
    m.__fireHooks({ name = APPLICANT_PAINTER }, member, 7, 2, "applied")
    assertEqual(iNS.Hooks.ApplicantButton(member), btn, "one button per row, reused")
    btn:__fire("OnClick", "LeftButton")
    assertEqual(shown[2], iNS.Store.Key("Kim"))
    -- a member whose name has not arrived (or is secret) gets no button
    B.applicants[8] = { T.secret("Hidden") }
    local other = m.CreateFrame("Frame")
    m.__fireHooks({ name = APPLICANT_PAINTER }, other, 8, 1, "applied")
    assertEqual(iNS.Hooks.ApplicantButton(other), nil, "no button without a plain name")
    m.__fireHooks({ name = APPLICANT_PAINTER }, member, 9, 1, "applied")
    assertFalse(btn:IsShown(), "a row repainted with no name hides its button")
end)

test("hooks_setting_off: each hook stays out of the way with its setting off, and all while stood down", function()
    local iNS, m, B, shown = boot()
    local hooks = iNS.db.profile.hooks
    -- red under: a shift-click hook that ignores hooks.shiftClick
    hooks.shiftClick = false
    shiftClick(m, playerLink(linkName()))
    assertEqual(#shown, 0, "shift-click off")
    hooks.shiftClick = true
    -- red under: a menu callback that ignores hooks.chatMenu / hooks.unitMenu
    hooks.chatMenu = false
    assertEqual(#openMenu(B, "MENU_UNIT_FRIEND", { name = "Zul" }).buttons, 0, "chat menu off")
    m.__units.target = { name = "Kim", guid = "Player-1-0000KIM", level = 60, classToken = "WARRIOR" }
    assertEqual(#openMenu(B, "MENU_UNIT_TARGET", { unit = "target" }).buttons, 1, "the unit menu is its own setting")
    hooks.chatMenu = true
    hooks.unitMenu = false
    assertEqual(#openMenu(B, "MENU_UNIT_TARGET", { unit = "target" }).buttons, 0, "unit menu off")
    assertEqual(#openMenu(B, "MENU_UNIT_FRIEND", { name = "Zul" }).buttons, 1, "the chat menu still has it")
    hooks.unitMenu = true
    if not T.forever then
        -- red under: an applicant button that ignores hooks.applicant
        local member = m.CreateFrame("Frame")
        B.applicants[7] = { "Zul-Stormrage" }
        m.__fireHooks({ name = APPLICANT_PAINTER }, member, 7, 1, "applied")
        local btn = iNS.Hooks.ApplicantButton(member)
        assertTrue(btn:IsShown())
        hooks.applicant = false
        iNS.Hooks.Sync()
        assertFalse(btn:IsShown(), "the setting's change hides every look-up button")
        m.__fireHooks({ name = APPLICANT_PAINTER }, member, 7, 1, "applied")
        assertFalse(btn:IsShown(), "and a repaint keeps it hidden")
        hooks.applicant = true
        m.__fireHooks({ name = APPLICANT_PAINTER }, member, 7, 1, "applied")
        assertTrue(btn:IsShown(), "back on, the next repaint shows it")
        iNS.SetByPath("enabled", false)
        assertFalse(btn:IsShown(), "the stand-down hides the buttons")
        iNS.SetByPath("enabled", true)
    end
    -- stood down, no hook does anything (they cannot be removed)
    iNS.SetByPath("enabled", false)
    shiftClick(m, playerLink(linkName()))
    assertEqual(#openMenu(B, "MENU_UNIT_FRIEND", { name = "Zul" }).buttons, 0, "no menu entry stood down")
    assertEqual(#shown, 0, "nothing opened stood down")
    iNS.SetByPath("enabled", true)
    -- the stand-up installs once: the menus keep one callback each, SetItemRef one post-hook
    assertEqual(#B.menus.MENU_UNIT_FRIEND, 1, "one menu callback after a stand-down and stand-up")
    local n = 0
    for _, row in ipairs(m.__hooks()) do
        if row.kind == "hooksecurefunc" and row.name == "SetItemRef" then n = n + 1 end
    end
    assertEqual(n, 1, "one SetItemRef post-hook")
end)

test("hooks: Popup absent, a hook opens the main window instead", function()
    local iNS, m = boot()
    iNS.Popup = nil
    shiftClick(m, playerLink(linkName()))
    assertTrue(iNS.Window.IsShown(), "the window opened in the popup's place")
end)

test("hooks: Compat's hook seams answer nothing without Blizzard's side", function()
    local C = T.NS.Compat
    local m = T.mocks
    local saved = { m.SetItemRef, m.IsModifiedClick, m.StaticPopup_Visible, m.C_LFGList, m[APPLICANT_PAINTER] }
    m.SetItemRef, m.IsModifiedClick, m.StaticPopup_Visible, m.C_LFGList, m[APPLICANT_PAINTER] =
        nil, nil, nil, nil, nil
    assertFalse(C.HookSetItemRef(function() end))
    assertFalse(C.IsChatLinkClick())
    assertFalse(C.NameDialogOpen())
    assertEqual(C.ApplicantMemberName(1, 1), nil)
    assertFalse(C.HookApplicantMember(function() end))
    m.SetItemRef, m.IsModifiedClick, m.StaticPopup_Visible, m.C_LFGList, m[APPLICANT_PAINTER] =
        saved[1], saved[2], saved[3], saved[4], saved[5]
end)
