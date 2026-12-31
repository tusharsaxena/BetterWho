local addonName, NS = ...
-- modules/API.lua — what Better Who offers other addons (public-api): `BetterWho.API.v1`, today one function,
-- which Ka0s Chat Sorter's *Better Who* button calls. The contract is docs/ARCHITECTURE.md, Public API; v1 keeps
-- it, and a change that breaks it is a v2 beside this one.
--
-- IT STAYS while the addon is stood down: the global is there from load on, and its functions answer false then. A
-- caller gets an answer and never a chat line, so what to tell the player is the caller's to say.
--
-- LOAD ORDER. Conventional: everything is reached at CALL time.

NS.API = NS.API or {}
NS.API.v1 = NS.API.v1 or {}
local v1 = NS.API.v1

-- The person key a chat sender's name means, or nil. NS.Store.Key reads the name as this client writes it, and
-- refuses a secret or blank one. A Battle.net friend's is a token between bars (|K…|k), which is no character's.
local function keyFor(name)
    local key = NS.Store.Key(name)
    if not key or key:find("|", 1, true) then return nil end
    return key
end

--- Open the full card of the player `name`, as a shift-click on it in chat does: a player never seen has one too,
--- and test mode or a running simulation ends first (NS.Hooks.Open). It sends no /who. False, with nothing shown,
--- for a name that names no player, before its settings have loaded, and while Better Who is disabled or stood down.
--- @param name string as a chat event's sender gives it
--- @return boolean whether the card is open
function v1.OpenCard(name)
    if not NS.db then return false end   -- logging is never on this early
    if NS.IsStoodDown() then
        NS.Debug("Hooks", "full card for another addon refused: stood down")
        return false
    end
    local key = keyFor(name)
    if not key then
        NS.Debug("Hooks", "full card for another addon refused: no player's name")
        return false
    end
    NS.Debug("Hooks", "full card asked for by another addon")
    NS.Hooks.Open(key)
    return NS.Popup.IsShown()
end

-- `API` alone, never NS (architecture-§1). At load, so an addon finds it at its own PLAYER_LOGIN.
rawset(_G, addonName, { API = NS.API })
