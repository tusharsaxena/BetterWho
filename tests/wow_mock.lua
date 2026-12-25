-- tests/wow_mock.lua — Ka0s Better Who's WoW-API mock: the kit's shared base
-- (tests/_kit/mock_base.lua) plus the handful of APIs that are this addon's own.
--
-- Returns a builder, so each run gets a fresh, isolated environment.

local base = dofile("tests/_kit/mock_base.lua")
local installBindings = dofile("tests/_kit/mock_bindings.lua")
local installLayers   = dofile("tests/_kit/mock_layers.lua")
local installPaint    = dofile("tests/_kit/mock_paint.lua")

return function()
    local M = base()
    M.STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
    M.UISpecialFrames = {}
    M.YES, M.NO = "Yes", "No"
    M.StaticPopupDialogs = {}
    M.__popups = {}
    M.StaticPopup_Show = function(name) M.__popups[#M.__popups + 1] = name end
    M.__popupsHidden = {}
    M.StaticPopup_Hide = function(name) M.__popupsHidden[#M.__popupsHidden + 1] = name end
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
        if u then return u.guild end
        return nil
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
        return ctx.instanceName, ctx.instanceType, ctx.difficultyID or 0, ctx.difficultyName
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
    -- The enUS loot lines modules/Groups.lua reads CHAT_MSG_LOOT with (GlobalStrings).
    M.LOOT_ITEM = "%s receives loot: %s."
    M.LOOT_ITEM_MULTIPLE = "%s receives loot: %sx%d."
    M.LOOT_ITEM_SELF = "You receive loot: %s."
    M.LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d."
    M.LOOT_ITEM_PUSHED = "%s receives item: %s."
    M.LOOT_ITEM_PUSHED_MULTIPLE = "%s receives item: %sx%d."
    M.LOOT_ITEM_PUSHED_SELF = "You receive item: %s."
    M.LOOT_ITEM_PUSHED_SELF_MULTIPLE = "You receive item: %sx%d."
    M.LOOT_ITEM_BONUS_ROLL = "%s receives bonus loot: %s."
    M.LOOT_ITEM_BONUS_ROLL_MULTIPLE = "%s receives bonus loot: %sx%d."
    M.LOOT_ITEM_BONUS_ROLL_SELF = "You receive bonus loot: %s."
    M.LOOT_ITEM_BONUS_ROLL_SELF_MULTIPLE = "You receive bonus loot: %sx%d."
    -- The enUS /who chat lines modules/WhoHook.lua keeps quiet while a search waits (GlobalStrings).
    M.WHO_LIST_FORMAT = "|Hplayer:%s|h[%s]|h: Level %d %s %s - %s"
    M.WHO_LIST_GUILD_FORMAT = "|Hplayer:%s|h[%s]|h: Level %d %s %s <%s> - %s"
    M.WHO_NUM_RESULTS = "%d |4player:players; total"
    return M
end
