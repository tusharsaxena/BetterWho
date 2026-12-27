local _, NS = ...
-- core/CompatModel.lua: the compat family's seventh file (compat): a character's model, and whether an item's data
-- is there yet, for the gear window (modules/GearWindow.lua). Probe P-MODEL (docs/forever-probes.md).
--
-- THE MODEL is the client's DressUpModel, a frame of this addon's own: nothing here opens or fills one of Blizzard's
-- windows, and no item is touched. The client can show a unit it draws now, and the player's own character in any
-- items; no documented way was found to show someone of another race who is not there. Each call may raise or refuse
-- (a unit of hidden identity), so each runs in a pcall and answers whether it was done.
--
-- LOAD ORDER. LOAD-BEARING: after core/Compat.lua, whose NS.Compat it adds to, and before core/SimSetup.lua,
-- which wraps every member at load.

local Compat = NS.Compat
local isSecret = Compat.IsSecret

-- Whether `model[name](model, ...)` ran and did not answer a plain false.
local function did(model, name, ...)
  local fn = model[name]
  if type(fn) ~= "function" then return false end
  local ok, v = pcall(fn, model, ...)
  return ok and (isSecret(v) or v ~= false)
end

--- A model frame in `parent`, or nil on a client without one that can be dressed.
--- @param parent table
--- @return table|nil
function Compat.NewDressModel(parent)
  local ok, model = pcall(CreateFrame, "DressUpModel", nil, parent)
  if not ok or type(model) ~= "table" or type(model.SetUnit) ~= "function" or type(model.TryOn) ~= "function" then
    return nil
  end
  return model
end

--- Show `unit`, as they look now, on `model`. False when the client cannot draw them.
--- @param model table
--- @param unit string
--- @return boolean
function Compat.ShowUnitModel(model, unit)
  if isSecret(unit) or type(unit) ~= "string" then return false end
  return did(model, "SetUnit", unit)
end

--- Show the player's own character on `model`.
--- @param model table
--- @return boolean
function Compat.ShowOwnModel(model) return did(model, "SetUnit", "player") end

--- Take everything off `model`.
--- @param model table
--- @return boolean
function Compat.UndressModel(model) return did(model, "Undress") end

--- Put the item `link` on `model`, a weapon in `hand` ("MAINHANDSLOT", "SECONDARYHANDSLOT"; nil for anything else).
--- @param model table
--- @param link string
--- @param hand string|nil
--- @return boolean
function Compat.TryOnModel(model, link, hand)
  if isSecret(link) or type(link) ~= "string" then return false end
  return did(model, "TryOn", link, hand)
end

--- Whether the client holds the data of the item `link` names, which its level and its look need, and the item's id.
--- One it does not hold is asked for, and ITEM_DATA_LOAD_RESULT tells when it came. True where the client cannot
--- say. It asks in a simulation too: the sample items are real ones, and nothing goes to another player.
--- @param link string
--- @return boolean loaded, number|nil id
function Compat.ItemLoaded(link)
  local id = not isSecret(link) and type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
  local ci = C_Item
  if not (id and ci and ci.IsItemDataCachedByID) then return true, id end
  local cached = ci.IsItemDataCachedByID(id)
  if isSecret(cached) or cached then return true, id end
  if ci.RequestLoadItemDataByID then ci.RequestLoadItemDataByID(id) end
  return false, id
end

--- The level of the very item `link` names (C_Item.GetDetailedItemLevelInfo), or nil: not loaded, secret or no API.
--- @param link string
--- @return number|nil
function Compat.ItemLevel(link)
  local fn = C_Item and C_Item.GetDetailedItemLevelInfo
  if type(fn) ~= "function" or isSecret(link) or type(link) ~= "string" then return nil end
  local ok, level = pcall(fn, link)
  if not ok or isSecret(level) or type(level) ~= "number" or level <= 0 then return nil end
  return level
end
