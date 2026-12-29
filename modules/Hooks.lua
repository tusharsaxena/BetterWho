local _, NS = ...
-- modules/Hooks.lua — NS.Hooks, the full card's ways in (spec §3.2 to §3.5): a shift-clicked player
-- name in chat, a Better Who entry on the chat-name and unit-frame player menus, and (Retail) a
-- look-up button on each Group Finder applicant. Each has its own setting (`hooks.<name>`), and each
-- opens NS.Popup.Show(key) for the person key NS.Store.Key gives the name, seen or not (the popup
-- says "never seen" for a stranger, RF1). The taint reasoning, with the Blizzard source each step was
-- checked against, is docs/taint.md.
--
-- SHIFT-CLICK (`hooks.shiftClick`). A post-hook on SetItemRef (NS.Compat.HookSetItemRef) runs after
-- Blizzard's player link handler, inside the same click. With the chat-link click (shift), no chat
-- edit box open and no name dialog open, Blizzard's handler has itself sent a /who for the exact name
-- (probe P-SHIFT), so the hook opens the card and lets that /who's reply refresh it rather than
-- sending a second, which the server would throttle. Where that reply lands depends on the client's
-- routing (SetWhoToUi), which Better Who does not own: on the list, the runner's WHO_LIST_UPDATE
-- handler records it; in chat (no WHO_LIST_UPDATE, probe P-WHO4), the CHAT_MSG_SYSTEM row below reads
-- the one result line for the clicked name (NS.WhoHook.ParseLine), for REPLY_WINDOW seconds after the
-- click, and records it through NS.Capture.FromWho (M3 review). An open edit box or name dialog takes
-- the name instead, and the hook does nothing. The same one post-hook hands every link to
-- NS.Saved.OnItemRef too, which runs a saved search from its login reminder's link (BW-SAVED); that part
-- does not follow `hooks.shiftClick`.
--
-- THE MENUS (`hooks.chatMenu`, `hooks.unitMenu`). NS.Compat.ModifyMenus adds one callback to each tag
-- in CHAT_MENUS and UNIT_MENUS, once (Menu.ModifyMenu cannot be undone). Each callback adds a divider
-- and a **Better Who** button when its setting is on, the addon is up and the menu names a
-- player: a unit menu reads the unit (NS.Compat.UnitPlayer: never an NPC), a chat
-- menu the context's name and server. The button opens the card; a unit is also recorded as a sighting, by hand, so
-- *In capital cities* does not leave them out, and one the client can inspect is asked for with
-- NS.Inspect.Request(unit, true). The player's own menu (MENU_UNIT_SELF) carries it too, since they are in the
-- database: it opens their card and reads them again (NS.Self), as the key does on yourself.
--
-- THE KEY (Look up your target; modules/Window.lua makes its button) does the same for the target, in combat too:
-- nothing here is protected, and an inspect asked for in combat waits for its end. It has no setting: without a key
-- bound it is not there.
--
-- A SIMULATION puts its own units in the client's place, so the key ends one before it reads the target, and a menu
-- opened in one reads its unit again once it is over: the person looked up is the real one.
--
-- APPLICANTS (`hooks.applicant`, Retail only: NS.Compat.HookApplicantMember declines on WoW Forever).
-- A post-hook on Blizzard's applicant row painter gives each member row one look-up button, a child
-- of the row made once and kept in this module's weak-keyed table (nothing is written on Blizzard's
-- frame). Each repaint re-reads the member's name and shows the button only with a plain name, the
-- setting on and the addon up. Hooks.Sync (the setting's row, BW-SETTINGS) and the stand-down hide
-- every button at once.
--
-- THE INSTALL runs at each stand-up, each part once; the applicant painter's Blizzard addon may load
-- late, so ADDON_LOADED retries that part. The hooks cannot be removed: each body returns at once
-- while stood down.

NS.Hooks = NS.Hooks or {}
local Hooks = NS.Hooks

-- The chat-name menus (a name in chat, the guild roster, a community or guild member) and the unit
-- frame menus (a player as target, focus, party or raid member, an enemy player, or yourself; TARGET and
-- FOCUS also open on an NPC, which carries no entry). Blizzard tags each "MENU_UNIT_" .. which
-- (Blizzard_UnitPopupShared/UnitPopupShared.lua; probe P-MENU2). A tag the client lacks is a menu
-- without the entry, never an error.
Hooks.CHAT_MENUS = { "MENU_UNIT_FRIEND", "MENU_UNIT_CHAT_ROSTER", "MENU_UNIT_GUILD",
    "MENU_UNIT_COMMUNITIES_GUILD_MEMBER", "MENU_UNIT_COMMUNITIES_WOW_MEMBER" }
Hooks.UNIT_MENUS = { "MENU_UNIT_PLAYER", "MENU_UNIT_ENEMY_PLAYER", "MENU_UNIT_PARTY", "MENU_UNIT_RAID_PLAYER",
    "MENU_UNIT_TARGET", "MENU_UNIT_FOCUS", "MENU_UNIT_SELF" }

Hooks.BUTTON_SIZE = 14   -- the applicant look-up button's side, in pixels

Hooks.REPLY_WINDOW = 7  -- seconds a shift-click waits for its /who line in chat: the runner's timeout plus a margin,
                        -- kept in step with *Reply timeout* by settings/PageRows.lua's ApplyCache

local itemRefHooked, chatMenus, unitMenus, applicantHooked = false, 0, 0, false
local awaiting, awaitUntil = nil, 0   -- the shift-clicked person's key, while their /who line may arrive
local buttons = setmetatable({}, { __mode = "k" })   -- Blizzard's applicant member row -> our button

local function setting(key)
    local p = NS.db and NS.db.profile
    local hooks = p and p.hooks
    local v = hooks and hooks[key]
    if v == nil then v = NS.defaults.profile.hooks[key] end
    return v == true
end

local function live() return not NS.IsStoodDown() end

-- End a running simulation; answers whether there was one.
local function endSimulation()
    if not (NS.Sim and NS.Sim:IsActive()) then return false end
    NS.Sim:Stop()
    return true
end

--- Open the full card for `key` (NS.Popup.Show, modules/Popup.lua); without it the main window opens
--- on the person's card instead. Every way in here names a real player, and test mode and a simulation
--- put a pretend history over the real one (the card read "never seen", owner's report of 2026-12-26), so
--- either ends first. False for no key.
--- @param key string|nil
--- @return boolean
function Hooks.Open(key)
    if type(key) ~= "string" then return false end
    if NS.IsTestMode() then NS.ToggleTestMode() end
    endSimulation()
    local popup = NS.Popup
    if type(popup) == "table" and type(popup.Show) == "function" then
        popup.Show(key)
    else
        NS.MainWindow.ShowCard(key)
    end
    return true
end

-- ── shift-click on a player's name ──────────────────────────────────────────────────────────

-- The name a "player:" link carries ("player:Name[-Realm]:lineID:chatType:target"), or nil: another
-- link type (playerGM, BNplayer, an item), a secret or a blank name.
local function linkName(link)
    if type(link) ~= "string" or NS.Compat.IsSecret(link) then return nil end
    local kind, rest = link:match("^(%a+):(.*)$")
    if kind ~= "player" then return nil end
    local name = rest:match("^([^:]+)")
    if not name or name:match("^%s*$") then return nil end
    return name
end

--- SetItemRef's post-hook (see the header).
--- @param link string
function Hooks.OnItemRef(link)
    if not live() then return end
    local name = linkName(link)
    if not name or not NS.Compat.IsChatLinkClick() then return end
    if not setting("shiftClick") then return NS.Debug("Hooks", "shift-click left to the game: the setting is off") end
    if NS.Compat.ChatEditBoxOpen() or NS.Compat.NameDialogOpen() then
        return NS.Debug("Hooks", "shift-click left to the game: a chat box or a name dialog is open")
    end
    local key = NS.Store.Key(name)
    awaiting, awaitUntil = key, GetTime() + Hooks.REPLY_WINDOW
    if NS.State.debug then
        NS.Debug("Hooks", "shift-click %s: test mode %s, simulation %s", key, NS.IsTestMode() and "on" or "off",
            NS.Sim and NS.Sim:IsActive() and "on" or "off")
    end
    Hooks.Open(key)
end

--- CHAT_MSG_SYSTEM: the shift-clicked name's /who line, when the reply went to chat (see the header).
function NS.addon.OnHooksSystemMessage(_, _, msg)
    if not awaiting or awaitUntil <= GetTime() or not live() then return end
    local info = NS.WhoHook.ParseLine(msg)
    if not (info and NS.Store.Key(info.fullName) == awaiting) then return end
    awaiting = nil
    NS.Debug("Hooks", "chat reply for the clicked name: %s", NS.Capture.FromWho(info))
end

-- ── the player menus ────────────────────────────────────────────────────────────────────────

-- The person a menu's context names: the key and, for another player's unit, the unit. Nil for an
-- NPC, the player, a missing or secret name.
local function menuPerson(contextData)
    if type(contextData) ~= "table" then return nil end
    local unit = contextData.unit
    if type(unit) == "string" and not NS.Compat.IsSecret(unit) and unit ~= "" then
        local who = NS.Compat.UnitPlayer(unit)
        if not who then return nil end
        return NS.Store.Key(who.name, who.realm), unit
    end
    local name, server = contextData.name, contextData.server
    if NS.Compat.IsSecret(name) or NS.Compat.IsSecret(server) then return nil end
    return NS.Store.Key(name, server), nil
end

-- What the menu's entry and the key do: open `person`'s card, and record and inspect `unit` when there is one.
local function lookUp(person, unit)
    NS.Debug("Hooks", "look up %s from %s", person, unit or "a menu")
    Hooks.Open(person)
    if not unit then return end
    if NS.Capture.FromUnit(unit, "target", true) == "otherside" then
        NS.Print(NS.L["That player is of the other faction. Better Who records only your own."])
        return
    end
    if NS.Compat.CanInspect(unit) then NS.Inspect.Request(unit, true) end
end

-- Open the card of the player's own character and read it again (modules/Self.lua).
local function lookUpSelf()
    local own = NS.Self.Key()
    if not own then return end
    NS.Debug("Hooks", "look up your own character")
    Hooks.Open(own)
    NS.Self.Rescan()
end

-- Whether a unit is the player's own character.
local function isSelf(unit)
    if type(unit) ~= "string" or NS.Compat.IsSecret(unit) or unit == "" then return false end
    local guid = NS.Compat.UnitGUID(unit)
    return guid ~= nil and guid == NS.Compat.UnitGUID("player")
end

--- Look the target up, the player's own character too, or say why not: stood down, or no player targeted.
function Hooks.LookUpTarget()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return end
    endSimulation()
    if isSelf("target") then return lookUpSelf() end
    local person, unit = menuPerson({ unit = "target" })
    if not person then
        NS.Debug("Hooks", "look up the target: no other player targeted")
        NS.Print(NS.L["Target another player first."])
        return
    end
    lookUp(person, unit)
end

local function addEntry(root, contextData, key)
    if not (live() and setting(key)) or type(root) ~= "table" or type(contextData) ~= "table" then return end
    local own = isSelf(contextData.unit)
    local person, unit = menuPerson(contextData)
    if not (own or person) then return end
    root:CreateDivider()
    root:CreateButton(NS.Constants.BRAND_SHORT, function()
        if endSimulation() then own, person, unit = isSelf(contextData.unit), menuPerson(contextData) end
        if own then return lookUpSelf() end
        if person then lookUp(person, unit) end
    end)
end

--- A chat-name menu's callback (Menu.ModifyMenu's (owner, rootDescription, contextData)).
function Hooks.OnChatMenu(_, root, contextData) addEntry(root, contextData, "chatMenu") end

--- A unit-frame menu's callback.
function Hooks.OnUnitMenu(_, root, contextData) addEntry(root, contextData, "unitMenu") end

-- ── Group Finder applicants (Retail) ────────────────────────────────────────────────────────

-- RETAIL, DEAD CODE (#11): this section; NS.Compat.HookApplicantMember never calls it on WoW Forever.
local function showTooltip(btn)
    local tip = _G.GameTooltip
    if not tip then return end
    tip:SetOwner(btn, "ANCHOR_RIGHT")
    tip:SetText(NS.L["Look up in Better Who"])
    tip:Show()
end

local function hideTooltip()
    local tip = _G.GameTooltip
    if tip then tip:Hide() end
end

local function makeButton(member)
    local btn = CreateFrame("Button", nil, member)
    btn:SetSize(Hooks.BUTTON_SIZE, Hooks.BUTTON_SIZE)
    local anchor = type(member.Name) == "table" and member.Name or member
    btn:SetPoint("LEFT", anchor, anchor == member and "LEFT" or "RIGHT", 2, 0)
    local icon = NS.Icon("search")
    if icon then btn:SetNormalTexture(icon) end
    btn:SetScript("OnClick", function(self) Hooks.Open(self.bwKey) end)
    btn:SetScript("OnEnter", showTooltip)
    btn:SetScript("OnLeave", hideTooltip)
    buttons[member] = btn
    return btn
end

--- The applicant row painter's post-hook (see the header).
--- @param member table Blizzard's member row
--- @param applicantID number
--- @param memberIdx number
function Hooks.OnApplicantMember(member, applicantID, memberIdx)
    if type(member) ~= "table" then return end
    local btn = buttons[member]
    local key
    if live() and setting("applicant") then
        key = NS.Store.Key(NS.Compat.ApplicantMemberName(applicantID, memberIdx))
    end
    if not key then
        if btn then btn:Hide() end
        return
    end
    btn = btn or makeButton(member)
    btn.bwKey = key
    btn:Show()
end

--- The look-up button on `member`'s row, or nil (no row painted with a name yet).
--- @param member table
--- @return table|nil
function Hooks.ApplicantButton(member) return buttons[member] end

--- Re-sync the look-up buttons with the setting and the lifecycle: a button stays only while both
--- allow it (a shown one is re-shown by the row's next repaint). The setting's row (BW-SETTINGS)
--- calls this on a change.
function Hooks.Sync()
    if live() and setting("applicant") then return end
    for _, btn in pairs(buttons) do btn:Hide() end
end

-- ── the install ─────────────────────────────────────────────────────────────────────────────

--- Hook SetItemRef, the menus and (Retail) the applicant painter, each once and each when the client
--- has it. Run by the stand-up and by ADDON_LOADED.
function Hooks.Install()
    if not itemRefHooked then
        itemRefHooked = NS.Compat.HookSetItemRef(function(link)
            Hooks.OnItemRef(link)
            if NS.Saved then NS.Saved.OnItemRef(link) end   -- the saved-search reminder's link (BW-SAVED)
        end)
    end
    if chatMenus == 0 then
        chatMenus = NS.Compat.ModifyMenus(Hooks.CHAT_MENUS, function(...) Hooks.OnChatMenu(...) end)
    end
    if unitMenus == 0 then
        unitMenus = NS.Compat.ModifyMenus(Hooks.UNIT_MENUS, function(...) Hooks.OnUnitMenu(...) end)
    end
    if not applicantHooked then
        applicantHooked = NS.Compat.HookApplicantMember(function(...) Hooks.OnApplicantMember(...) end)
    end
    Hooks.Sync()
end

--- ADDON_LOADED: the Group Finder may load after login; hook its painter once it is there.
function NS.addon.OnHooksAddonLoaded()
    if live() and not applicantHooked then Hooks.Install() end
end

--- What the diagnostics and the suites read: { itemRef, chatMenus, unitMenus, applicant, buttons }.
--- @return table
function Hooks.State()
    local n = 0
    for _ in pairs(buttons) do n = n + 1 end
    return { itemRef = itemRefHooked, chatMenus = chatMenus, unitMenus = unitMenus, applicant = applicantHooked,
        buttons = n }
end

local EV = NS.FEATURE_EVENTS
EV[#EV + 1] = { "ADDON_LOADED", "OnHooksAddonLoaded" }
EV[#EV + 1] = { "CHAT_MSG_SYSTEM", "OnHooksSystemMessage" }

NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    awaiting = nil
    Hooks.Sync()
end
NS.STAND_UP[#NS.STAND_UP + 1] = function() Hooks.Install() end
