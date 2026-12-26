local _, NS = ...
-- core/CompatTooltip.lua: the compat family's fifth file (compat): whose unit tooltip this is, whether the mouse is
-- still on them, whether a modifier key is held, and the rebuild of a tooltip on show, for the unit tooltip's block (modules/UnitTip.lua).
-- Plain values only: a secret is never compared or answered. Nothing here reads a tooltip's size, place or text.
-- Probe P-TIP (docs/forever-probes.md).
--
-- LOAD ORDER. LOAD-BEARING: after core/Compat.lua, whose NS.Compat it adds to, and before core/SimSetup.lua,
-- which wraps every member at load.

local Compat = NS.Compat
local isSecret = Compat.IsSecret

local function plainText(v)
  if isSecret(v) or type(v) ~= "string" or v == "" then return nil end
  return v
end

-- The GUID the tooltip data names, or nil for none or one that may not be read.
local function dataGUID(data)
  if isSecret(data) or type(data) ~= "table" then return nil end
  return plainText(data.guid)
end

local function otherPlayer(guid)
  return guid:find("^Player%-") ~= nil and guid ~= Compat.UnitGUID("player")
end

--- The unit token `tip` shows: its own GetUnit's, else "mouseover" for the game's own tooltip. Nil with
--- neither. With `guid`, only a unit that has that GUID.
--- @param tip table
--- @param guid string|nil
--- @return string|nil
function Compat.TooltipUnit(tip, guid)
  local unit
  if type(tip.GetUnit) == "function" then
    local ok, _, token = pcall(tip.GetUnit, tip)
    unit = ok and plainText(token) or nil
  end
  if not unit and rawequal(tip, GameTooltip) then unit = "mouseover" end
  if guid and unit and Compat.UnitGUID(unit) ~= guid then return nil end
  return unit
end

-- Whether `unit` is another player, by the client's flag: true, false, or nil for a secret answer.
local function unitIsPlayer(unit)
  local flag = UnitIsPlayer and UnitIsPlayer(unit)
  if isSecret(flag) then return nil end
  return flag == true or flag == 1
end

--- The other player a unit tooltip is about: the GUID, and the unit where the data named no GUID. The data's
--- GUID when it is plain, else the tooltip's unit; the GUID is nil when only the unit's name may be read. Nil,
--- nil for a creature, the player themself or nobody; `refused` is true when a secret value was the reason.
--- @param tip table
--- @param data table|nil the tooltip data a post call is handed
--- @return string|nil guid, string|nil unit, boolean refused
function Compat.TooltipPlayer(tip, data)
  local guid = dataGUID(data)
  if guid then
    if not otherPlayer(guid) then return nil, nil, false end
    return guid, nil, false
  end
  local unit = Compat.TooltipUnit(tip)
  local isPlayer = unit and unitIsPlayer(unit)
  if not isPlayer then return nil, nil, unit ~= nil and isPlayer == nil end
  guid = Compat.UnitGUID(unit)
  if guid then
    if not otherPlayer(guid) then return nil, nil, false end
    return guid, unit, false
  end
  local name, realm = Compat.UnitCharacterName(unit)
  if not name then return nil, nil, true end
  local ownName, ownRealm = Compat.UnitCharacterName("player")
  if name == ownName and realm == ownRealm then return nil, nil, false end
  return nil, unit, false
end

--- The GUID of the other player the mouse is on, when the shown `tip` is a unit tooltip about them. By the tooltip's
--- own GetUnit alone, never the mouse's unit in its place: a spell's or an item's tooltip has no unit. Nil otherwise,
--- and for a GUID that may not be read.
--- @param tip table
--- @return string|nil
function Compat.PointedPlayer(tip)
  if type(tip.GetUnit) ~= "function" then return nil end
  local ok, _, unit, guid = pcall(tip.GetUnit, tip)
  if not ok then return nil end
  unit = plainText(unit)
  guid = plainText(guid) or unit and Compat.UnitGUID(unit)
  if not guid or not otherPlayer(guid) or Compat.UnitGUID("mouseover") ~= guid then return nil end
  return guid
end

--- Whether the modifier `key` ("shift", "ctrl", "alt") is held now; false for any other word.
--- @param key string
--- @return boolean
function Compat.ModifierDown(key)
  local fn
  if key == "shift" then fn = IsShiftKeyDown elseif key == "ctrl" then fn = IsControlKeyDown
  elseif key == "alt" then fn = IsAltKeyDown end
  if type(fn) ~= "function" then return false end
  local down = fn()
  return not isSecret(down) and down == true
end

--- Have the client fill the unit tooltip `tip` again: its own RefreshData, else SetUnit with the unit it shows.
--- Answers whether it was asked to.
--- @param tip table
--- @return boolean
function Compat.RefreshUnitTooltip(tip)
  if type(tip.RefreshData) == "function" then return (pcall(tip.RefreshData, tip)) end
  local unit = Compat.TooltipUnit(tip)
  if not unit or type(tip.SetUnit) ~= "function" then return false end
  return (pcall(tip.SetUnit, tip, unit))
end
