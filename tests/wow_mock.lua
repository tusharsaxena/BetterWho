-- tests/wow_mock.lua — Ka0s Better Who's WoW-API mock: the kit's shared base
-- (tests/_kit/mock_base.lua) plus the handful of APIs that are this addon's own.
--
-- Returns a builder, so each run gets a fresh, isolated environment.

local base = dofile("tests/_kit/mock_base.lua")
local installBindings = dofile("tests/_kit/mock_bindings.lua")
local installLayers   = dofile("tests/_kit/mock_layers.lua")
local installPaint    = dofile("tests/_kit/mock_paint.lua")

-- Blizzard's confirmation dialogs as Blizzard_StaticPopup/StaticPopup.lua runs them: one visible dialog a
-- name, hidden before the name is shown again, so its OnHide runs with the OLD data; OnAccept, OnCancel and
-- OnHide handed the dialog and its data; a pressed button hides the dialog unless its handler answers true.
-- `__popups` and `__popupsHidden` list the names asked to show and to hide. `__popupsFull` = true stands for a
-- client with no dialog to spare: StaticPopup_Show answers nil and shows nothing. A frame handed over as
-- `insertedFrame` stands in the dialog while it is up, and is hidden and let go before OnHide.
local function installPopups(M)
    local shown = {}   -- name -> the visible dialog
    M.StaticPopupDialogs = {}
    M.__popups, M.__popupsHidden = {}, {}
    local function hide(dialog)
        if not dialog or shown[dialog.which] ~= dialog then return end
        shown[dialog.which] = nil
        if dialog.insertedFrame then dialog.insertedFrame:Hide() end
        dialog.insertedFrame = nil
        local info = M.StaticPopupDialogs[dialog.which]
        if info.OnHide then info.OnHide(dialog, dialog.data) end
    end
    M.StaticPopup_Show = function(which, a, b, data, insertedFrame)
        local info = M.StaticPopupDialogs[which]
        if not info then error("Dialog " .. tostring(which) .. " does not exist.") end
        M.__popups[#M.__popups + 1] = which
        local old = shown[which]
        if old then
            hide(old)
            if info.OnCancel then info.OnCancel(old, old.data, "override") end
        end
        if M.__popupsFull then return nil end
        local dialog = { which = which, text_arg1 = a, text_arg2 = b, data = data, insertedFrame = insertedFrame }
        if insertedFrame then insertedFrame:Show() end
        shown[which] = dialog
        if info.OnShow then info.OnShow(dialog, data) end
        return dialog
    end
    M.StaticPopup_Hide = function(which)
        M.__popupsHidden[#M.__popupsHidden + 1] = which
        hide(shown[which])
    end
    -- The visible dialog of that name, or nil.
    M.__popup = function(which) return shown[which] end
    -- Press Yes (true) or No (false) on the visible dialog of that name.
    M.__answerPopup = function(which, yes)
        local dialog = shown[which]
        if not dialog then error("no " .. tostring(which) .. " dialog is up to answer", 2) end
        local info = M.StaticPopupDialogs[which]
        local keep
        if yes then
            keep = info.OnAccept and info.OnAccept(dialog, dialog.data)
        else
            keep = info.OnCancel and info.OnCancel(dialog, dialog.data, "clicked")
        end
        if not keep then hide(dialog) end
    end
end

-- The kit's AceDB fake has no logout. The library's own handler fires OnDatabaseShutdown while the defaults
-- are still in place, then strips them and the client saves; `M.__logout()` does the first half.
local function installLogout(M)
    local lib, saved = M.__libs["AceDB-3.0"], {}
    local new = lib.New
    lib.New = function(...)
        local db = new(...)
        local register = db.RegisterCallback
        db.RegisterCallback = function(target, event, fn)
            if event == "OnDatabaseShutdown" then saved[#saved + 1] = function() fn(event, db) end end
            return register(target, event, fn)
        end
        return db
    end
    M.__logout = function() for _, fn in ipairs(saved) do fn() end end
end

return function()
    local M = base()
    M.STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
    M.UISpecialFrames = {}
    M.YES, M.NO = "Yes", "No"
    installPopups(M)
    installLogout(M)
    -- The TOC fields the addon reads through NS.Meta.
    M.__metadata = {
        Version = "0.1.0",
        Notes   = "A better /who: search, remember and get to know the players you meet.",
    }
    M.C_AddOns = M.C_AddOns or {}
    M.C_AddOns.GetAddOnMetadata = function(_, field) return M.__metadata[field] end
    -- The launcher's two libraries, as fakes that record what the addon hands them.
    M.__ldbObjects = {}
    M.__libs["LibDataBroker-1.1"] = {
        NewDataObject = function(_, name, tbl)
            if M.__ldbObjects[name] then return nil end
            M.__ldbObjects[name] = tbl
            return tbl
        end,
        GetDataObjectByName = function(_, name) return M.__ldbObjects[name] end,
    }
    M.__minimapButtons = {}
    M.__libs["LibDBIcon-1.0"] = {
        Register = function(_, name, object, db)
            M.__minimapButtons[name] = { object = object, db = db, shown = not (db and db.hide) }
        end,
        IsRegistered = function(_, name) return M.__minimapButtons[name] ~= nil end,
        Show = function(_, name) local b = M.__minimapButtons[name] if b then b.shown = true end end,
        Hide = function(_, name) local b = M.__minimapButtons[name] if b then b.shown = false end end,
        GetMinimapButton = function(_, name) return M.__minimapButtons[name] end,
    }
    -- The addon reads a slash alias by its built name (settings/Slash.lua's IsSlashClaimed reads
    -- `_G["SLASH_" .. key .. n]`), so `_G` answers what the mock publishes, then the real globals; a write lands in the real
    -- globals, as the loader's environment writes do.
    M._G = setmetatable({}, { __index = function(_, k)
        local v = M[k]
        if v ~= nil then return v end
        return _G[k]
    end, __newindex = function(_, k, v) _G[k] = v end })
    installBindings(M)
    -- Frames answer strata and level (frame-layering-§5): the window sets both.
    installLayers(M)
    -- Distinct, recording regions: the window's title and the test strip's line are read back.
    installPaint(M)
    -- An edit box's text and focus (the Search tab's box, modules/SearchTab.lua): the kit's frame
    -- answers its own table to every getter it does not model, so the box records what it is told.
    -- A scroll frame keeps the offset it is given and, as the client's does, never clamps it.
    local createFrame = M.CreateFrame
    M.CreateFrame = function(kind, ...)
        local f = createFrame(kind, ...)
        if kind == "EditBox" then
            rawset(f, "SetText", function(self, t) self.__text = t; return self end)
            rawset(f, "GetText", function(self) return self.__text or "" end)
            rawset(f, "SetFocus", function(self) self.__focus = true; return self end)
            rawset(f, "ClearFocus", function(self) self.__focus = false; return self end)
            rawset(f, "HasFocus", function(self) return self.__focus == true end)
        elseif kind == "ScrollFrame" then
            rawset(f, "SetVerticalScroll", function(self, v) self.__scroll = v; return self end)
            rawset(f, "GetVerticalScroll", function(self) return self.__scroll or 0 end)
        end
        return f
    end
    -- Other players' units (modules/Capture.lua through core/Compat.lua's UnitPlayer):
    -- `M.__units[unit]` = { name, realm, guid, level, class, classToken, race, sex, guild, player,
    -- visible }. A unit with no row reads as the base mock reads it (the player's own context), and is
    -- not a player to UnitIsPlayer unless it is "player".
    M.__units = {}
    M.__playerGUID = "Player-0-0000PLYR"
    local baseName, baseLevel, baseClass = M.UnitName, M.UnitLevel, M.UnitClass
    local function row(unit) return unit ~= "player" and M.__units[unit] or nil end
    M.UnitIsPlayer = function(unit)
        if unit == "player" then return true end
        local u = row(unit)
        if u == nil then return false end
        if u.player == nil then return true end
        return u.player   -- false, true or a secret, as the client hands it
    end
    M.UnitGUID = function(unit)
        if unit == "player" then return M.__playerGUID end
        local u = row(unit)
        return u and u.guid
    end
    M.UnitName = function(unit)
        local u = row(unit)
        if u then return u.name, u.realm end
        return baseName(unit)
    end
    M.UnitLevel = function(unit)
        local u = row(unit)
        if u then return u.level end
        return baseLevel(unit)
    end
    M.UnitClass = function(unit)
        local u = row(unit)
        if u then return u.class, u.classToken end
        return baseClass(unit)
    end
    M.UnitRace = function(unit)
        local u = row(unit)
        if u then return u.race, u.race end
        return "Human", "Human"
    end
    M.UnitSex = function(unit)
        local u = row(unit)
        if u then return u.sex end
        return 2
    end
    M.GetGuildInfo = function(unit)
        local u = row(unit)
        if u then return u.guild, u.guildRank end
        return nil
    end
    -- What a unit shows: a row's `pvpName` (the name with its title; the bare name without one), `faction`
    -- and `mplus` (the season's score; the call answers nothing without one). The player reads as before.
    M.UnitPVPName = function(unit)
        local u = row(unit)
        if u then return u.pvpName or u.name end
        return baseName(unit)
    end
    local baseFaction = M.UnitFactionGroup
    M.UnitFactionGroup = function(unit)
        local u = row(unit)
        if u then return u.faction, u.faction end
        if unit == "player" and M.__context.faction then return M.__context.faction, M.__context.faction end
        if baseFaction then return baseFaction(unit) end
        return "Alliance", "Alliance"
    end
    -- Whether a row says it is in the player's group (`inGroup`), or its token is a group's.
    local function grouped(unit)
        local u = row(unit)
        return u ~= nil and (u.inGroup == true or unit:find("^party%d") ~= nil or unit:find("^raid%d") ~= nil)
    end
    M.UnitInParty = grouped
    M.UnitInRaid = function(unit) return grouped(unit) and 1 or nil end
    M.C_PlayerInfo = M.C_PlayerInfo or {}
    M.C_PlayerInfo.GetPlayerMythicPlusRatingSummary = function(unit)
        local u = row(unit)
        if u and u.mplus then return { currentSeasonScore = u.mplus, runs = {} } end
    end
    -- a unit row exists (a group member whose name is still loading reads as one, BW-VFY-M2)
    local baseExists = M.UnitExists
    M.UnitExists = function(unit)
        if row(unit) then return true end
        return baseExists(unit)
    end
    M.UnitIsVisible = function(unit)
        local u = row(unit)
        if u then return u.visible ~= false end
        return unit == "player"
    end
    M.GetRealZoneText = function() return M.__context.zone end
    -- The instance the player is in (modules/Groups.lua through core/Compat.lua's InstanceInfo):
    -- `M.__context.instanceName` and `.difficultyName`, read only while IsInInstance answers true.
    M.GetInstanceInfo = function()
        local ctx = M.__context
        return ctx.instanceName, ctx.instanceType, ctx.difficultyID or 0, ctx.difficultyName, 0, 0, false, ctx.instanceMapID
    end
    M.UnitGroupRolesAssigned = function(unit)
        local u = M.__units[unit]
        return u and u.role or "NONE"
    end
    -- The inspect reads (modules/Inspect.lua through core/Compat.lua): a unit row's `items`
    -- ({[slot] = link}), `ids` ({[slot] = item id}, for an item whose link the client has not loaded; a
    -- slot with a link answers the link's own id), `ilvl`, `spec`, `talents`, `canInspect` (default true) and `inRange` (default
    -- true). NotifyInspect records each unit in `M.__notified`; ClearInspectPlayer counts in
    -- `M.__inspectCleared`.
    M.__notified, M.__inspectCleared = {}, 0
    M.NotifyInspect = function(unit) M.__notified[#M.__notified + 1] = unit end
    M.ClearInspectPlayer = function() M.__inspectCleared = M.__inspectCleared + 1 end
    M.CanInspect = function(unit)
        local u = row(unit)
        return u ~= nil and u.canInspect ~= false
    end
    M.CheckInteractDistance = function(unit)
        local u = row(unit)
        return u ~= nil and u.inRange ~= false
    end
    M.GetInventoryItemLink = function(unit, slot)
        local u = row(unit)
        return u and u.items and u.items[slot] or nil
    end
    M.GetInventoryItemID = function(unit, slot)
        local u = row(unit)
        if not u then return nil end
        if u.ids and u.ids[slot] then return u.ids[slot] end
        local link = u.items and u.items[slot]
        if type(link) == "string" then return tonumber(link:match("|Hitem:(%d+)")) end
        return link   -- a secret link's id is a secret too
    end
    -- the items the client was asked to load, in order (Compat.RequestItemData)
    M.__itemRequests = {}
    M.C_Item = M.C_Item or {}
    M.C_Item.RequestLoadItemDataByID = function(id) M.__itemRequests[#M.__itemRequests + 1] = id end
    M.C_PaperDollInfo = M.C_PaperDollInfo or {}
    M.C_PaperDollInfo.GetInspectItemLevel = function(unit)
        local u = row(unit)
        return u and u.ilvl or 0
    end
    M.C_SpecializationInfo = M.C_SpecializationInfo or {}
    M.C_SpecializationInfo.GetInspectSpecialization = function(unit)
        local u = row(unit)
        return u and u.spec or 0
    end
    M.C_Traits = M.C_Traits or {}
    M.C_Traits.GenerateInspectImportString = function(unit)
        local u = row(unit)
        return u and u.talents or nil
    end
    -- What an inspect answers for no unit, `M.__inspect`: whoever the client inspected last. `trees` is
    -- { { name, icon, points, id?, order? } }, answered as WoW Forever's groups of tree 77 there and as
    -- Retail's currencies of it (class, spec, hero) here; nil is no valid inspect data. `honor`, `kills` and
    -- the ratings `v2`, `v3`, `rbg`, `shuffle`, `blitz` are the PvP figures (0 when absent).
    M.__inspect = {}
    M.Constants = M.Constants or {}
    M.Constants.TraitConsts = { INSPECT_TRAIT_CONFIG_ID = -1 }
    M.C_Traits.HasValidInspectData = function() return M.__inspect.trees ~= nil end
    M.C_Traits.GetConfigInfo = function(id) return id == -1 and { ID = -1, treeIDs = { 77 } } or nil end
    M.C_Traits.GetGroupDisplayInfoByTreeID = function()
        local out = {}
        for i, t in ipairs(M.__inspect.trees or {}) do
            out[i] = { groupID = t.id or i, displayName = t.name, icon = t.icon, orderIndex = t.order or i }
        end
        return out
    end
    M.C_Traits.GetGroupCurrencyInfo = function()
        local out = {}
        for i, t in ipairs(M.__inspect.trees or {}) do
            out[i] = { traitNodeGroupID = t.id or i, currencyInfos = { { traitCurrencyID = 100 + i, spent = t.points } } }
        end
        return out
    end
    M.C_Traits.GetTreeCurrencyInfo = function()
        local out = {}
        for i, t in ipairs(M.__inspect.trees or {}) do out[i] = { traitCurrencyID = 100 + i, spent = t.points } end
        return out
    end
    M.C_ClassTalents = M.C_ClassTalents or {}
    M.C_ClassTalents.GetHeroTalentSpecsForClassSpec = function() return { 11, 12 }, 71 end
    M.C_Traits.GetSubTreeInfo = function(_, id)
        local hero = (M.__inspect.trees or {})[3]
        return { ID = id, name = hero and hero.name, isActive = id == 12 and hero ~= nil, traitCurrencyID = id == 12 and 103 or 104,
            iconElementID = "talents-heroclass" }
    end
    -- The talents one by one: `M.__inspect.nodes`, GetNodeInfo's answers in order, each { ID, posX, posY,
    -- activeRank, maxRanks, entryIDs, groupIDs, activeEntry, subTreeID, isVisible }, with `cost` its currency.
    -- An entry's definition and spell are the entry's own id. Nil: the client answers no nodes at all.
    local function node(id)
        for _, n in ipairs(M.__inspect.nodes or {}) do
            if n.ID == id then return n end
        end
    end
    M.C_Traits.GetTreeNodes = function()
        if not M.__inspect.nodes then return nil end
        local out = {}
        for i, n in ipairs(M.__inspect.nodes) do out[i] = n.ID end
        return out
    end
    M.__nodeReads = 0
    M.C_Traits.GetNodeInfo = function(_, id)
        M.__nodeReads = M.__nodeReads + 1
        return node(id)
    end
    M.C_Traits.GetNodeCost = function(_, id)
        local n = node(id)
        return n and n.cost and { { ID = n.cost, amount = 1 } } or {}
    end
    M.C_Traits.GetEntryInfo = function(_, id) return { definitionID = id > 0 and id or nil } end
    M.C_Traits.GetDefinitionInfo = function(id) return { spellID = id } end
    M.C_Spell = M.C_Spell or {}
    M.C_Spell.GetSpellTexture = M.C_Spell.GetSpellTexture or function(id) return 100000 + id end
    -- The achievement comparison (modules/InspectStats.lua through core/CompatStats.lua): each unit compared with
    -- in `M.__compared`, the times it was let go in `M.__comparisonCleared`, and the compared unit row's
    -- `statistics` ({[id] = text}) as its answers. `M.__statistics` lists the statistics there are:
    -- {[category] = { { id, name } }}.
    M.__compared, M.__comparisonCleared, M.__statistics = {}, 0, {}
    local compared
    M.SetAchievementComparisonUnit = function(unit)
        compared = unit
        M.__compared[#M.__compared + 1] = unit
    end
    M.ClearAchievementComparisonUnit = function()
        compared = nil
        M.__comparisonCleared = M.__comparisonCleared + 1
    end
    M.GetComparisonStatistic = function(id)
        local u = compared and row(compared)
        return u and u.statistics and u.statistics[id] or "--"
    end
    M.GetCategoryNumAchievements = function(category) return #(M.__statistics[category] or {}) end
    M.GetAchievementInfo = function(id, i)
        if i then
            local s = (M.__statistics[id] or {})[i]
            if s then return s[1], s[2] end
            return
        end
        for _, list in pairs(M.__statistics) do
            for _, s in ipairs(list) do
                if s[1] == id then return id, s[2] end
            end
        end
    end
    M.GetInspectHonorData = function()
        local d = M.__inspect
        return 0, 0, 0, 0, d.kills or 0, 0, d.honor or 0, 0, 0
    end
    M.GetInspectArenaData = function(i)
        local d = M.__inspect
        return i == 1 and d.v2 or i == 2 and d.v3 or 0, 0, 0, 0, 0
    end
    for name, key in pairs({ GetInspectRatedBGData = "rbg", GetInspectRatedSoloShuffleData = "shuffle",
        GetInspectRatedBGBlitzData = "blitz" }) do
        M.C_PaperDollInfo[name] = function() return { rating = M.__inspect[key] or 0 } end
    end
    -- What tells of a contact (core/CompatContact.lua): the invite's line, a player's facts by GUID
    -- (`M.__players[guid]` = { class, token, race, sex, name, realm }) and the duel's call.
    M.ERR_INVITE_PLAYER_S = "You have invited %s to join your group."
    M.__players = {}
    M.GetPlayerInfoByGUID = function(guid)
        local p = M.__players[guid]
        if p then return p.class, p.token, p.race, p.race, p.sex, p.name, p.realm end
    end
    M.StartDuel = function() end
    -- The enUS /who chat lines modules/WhoHook.lua keeps quiet while a search waits (GlobalStrings).
    M.WHO_LIST_FORMAT = "|Hplayer:%s|h[%s]|h: Level %d %s %s - %s"
    M.WHO_LIST_GUILD_FORMAT = "|Hplayer:%s|h[%s]|h: Level %d %s %s <%s> - %s"
    M.WHO_NUM_RESULTS = "%d |4player:players; total"
    return M
end
