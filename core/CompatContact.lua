local _, NS = ...
-- core/CompatContact.lua: the compat family's sixth file (compat): what the client says when the player and
-- another player whisper, invite, trade or duel, for modules/Contacts.lua. Plain values only: a secret or
-- missing answer reads as nil. Probe P-CONTACT (docs/forever-probes.md).
--
-- LOAD ORDER. LOAD-BEARING: after core/Compat.lua, whose NS.Compat it adds to, and before core/SimSetup.lua,
-- which wraps every member at load.

local Compat = NS.Compat
local isSecret = Compat.IsSecret

local function plainText(v)
  if isSecret(v) or type(v) ~= "string" or v == "" then return nil end
  return v
end

--- Who the character `guid` is (GetPlayerInfoByGUID): { class = token, race, sex, realm, faction }, each nil when the
--- client does not know or will not say; `realm` nil on the player's own realm too, and on a client with no
--- realms. Nil for a missing or secret GUID, or one the client has not met.
--- @param guid string
--- @return table|nil
function Compat.PlayerFacts(guid)
  guid = plainText(guid)
  local fn = _G.GetPlayerInfoByGUID
  if not guid or type(fn) ~= "function" then return nil end
  local ok, _, class, race, raceToken, sex, _, realm = pcall(fn, guid)   -- it raises on a GUID it cannot read
  if not ok then return nil end
  if isSecret(sex) or type(sex) ~= "number" then sex = nil end
  return { class = plainText(class), race = plainText(race), sex = sex,
    faction = Compat.RaceFaction(plainText(raceToken)) or Compat.RaceFaction(plainText(race)),
    realm = not Compat.RegionalNames() and plainText(realm) or nil }
end

--- The player the open trade window trades with, Compat.UnitPlayer's shape, or nil. The client calls that unit
--- "NPC", for a player as for a vendor.
--- @return table|nil
function Compat.TradePartner() return Compat.UnitPlayer("NPC") end

--- The GUID of the player whose duel request is open (C_DuelInfo.GetDuelerInfo, Retail), or nil.
--- @return string|nil
function Compat.DuelerGUID()
  local info = _G.C_DuelInfo
  if type(info) ~= "table" or type(info.GetDuelerInfo) ~= "function" then return nil end
  return plainText((info.GetDuelerInfo()))
end

local invite, inviteFrom   -- the pattern of the client's line, and the line it was made from

--- The name in a system message that says the player has invited someone to the group (the client's
--- ERR_INVITE_PLAYER_S), without link and color codes; nil for any other line or a secret one.
--- @param text any
--- @return string|nil
function Compat.InvitedName(text)
  text = plainText(text)
  local line = plainText(Compat.GlobalString("ERR_INVITE_PLAYER_S"))
  if not (text and line) then return nil end
  if line ~= inviteFrom then
    local plain = line:gsub("%%%d?%$?s", "\1"):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("\1", "(.+)")
    invite, inviteFrom = "^" .. plain .. "$", line
  end
  local name = text:match(invite)
  if not name then return nil end
  name = name:gsub("|H.-|h(.-)|h", "%1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("[%[%]]", "")
  return plainText(name:match("^%s*(.-)%s*$"))
end

--- Call `fn(target)` after the player asks someone to a duel (StartDuel): the unit of the menu, or the name typed
--- after /duel. A post-hook, installed once: it cannot be removed.
--- @param fn function
--- @return boolean whether it is installed
function Compat.HookStartDuel(fn)
  if not (hooksecurefunc and _G.StartDuel) or type(fn) ~= "function" then return false end
  hooksecurefunc("StartDuel", fn)
  return true
end
