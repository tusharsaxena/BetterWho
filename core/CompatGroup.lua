local _, NS = ...
-- core/CompatGroup.lua: the compat family's fourth file (compat): what the client says of a group and of the
-- instance it is in, and whether the player is dead, for the party summary (modules/PartyRun.lua). Plain values only: a secret or missing
-- answer reads as nil. Probes P-ROLE and P-RUNDONE (docs/forever-probes.md).
--
-- LOAD ORDER. LOAD-BEARING: after core/Compat.lua, whose NS.Compat it adds to, and before core/SimSetup.lua,
-- which wraps every member at load.

local Compat = NS.Compat
local isSecret = Compat.IsSecret

local ROLES = { TANK = true, HEALER = true, DAMAGER = true }

local function roleOf(v)
  if isSecret(v) or type(v) ~= "string" then return nil end
  return ROLES[v] and v or nil
end

--- The role `unit` was given in the group ("TANK", "HEALER", "DAMAGER"; UnitGroupRolesAssigned), or nil for
--- none ("NONE"), a secret answer or a client without roles.
--- @param unit string
--- @return string|nil
function Compat.UnitRole(unit)
  local fn = _G.UnitGroupRolesAssigned
  if type(fn) ~= "function" or isSecret(unit) or type(unit) ~= "string" then return nil end
  return roleOf(fn(unit))
end

--- The role of the specialization `id` (GetSpecializationRoleByID), or nil: WoW Forever's are the whole class.
--- @param id number
--- @return string|nil
function Compat.SpecRole(id)
  local fn = _G.GetSpecializationRoleByID
  if type(fn) ~= "function" or type(id) ~= "number" or id <= 0 or Compat.ForClient({ "forever" }) then return nil end
  return roleOf(fn(id))
end

--- Whether the player is dead or a ghost (UnitIsDeadOrGhost). False where the API is absent or the answer is
--- secret.
--- @return boolean
function Compat.PlayerDead()
  local fn = _G.UnitIsDeadOrGhost
  if type(fn) ~= "function" then return false end
  local dead = fn("player")
  return not isSecret(dead) and dead == true
end

local KINDS = { party = "dungeon", scenario = "dungeon", raid = "raid", pvp = "battleground", arena = "battleground" }

--- What sort of instance the player is in: "dungeon" (a scenario too), "raid" or "battleground" (an arena
--- too), and its map id (GetInstanceInfo). Nil outside one, or for a secret answer.
--- @return string|nil kind, number|nil mapID
function Compat.InstanceKind()
  local fn = _G.GetInstanceInfo
  if type(fn) ~= "function" or not Compat.IsInInstance() then return nil end
  local _, instanceType, _, _, _, _, _, mapID = fn()
  if isSecret(instanceType) or type(instanceType) ~= "string" then return nil end
  if isSecret(mapID) or type(mapID) ~= "number" then mapID = nil end
  return KINDS[instanceType], mapID
end
