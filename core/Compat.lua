local _, NS = ...
-- core/Compat.lua — the compat family's root (compat): every client read Better Who makes goes
-- through NS.Compat, so feature modules never touch a varying or deprecated API directly.
--
-- THE CLIENT (clients-§3). The client questions (IsForever, IsRetail, ClientKey, ForClient) and the
-- character-name readers (RegionalNames, UnitCharacterName, CharacterKey, RealmKey) are
-- LibKa0s-Compat-1.0 members (vendored in libs/LibKa0s/Compat.lua, loaded by LibKa0s.xml), so this
-- file routes them, each with its library-absent stub, rather than re-implementing them. This is the
-- ONE file in the addon that reads a WOW_PROJECT_* constant or RegionalUniqueNamesEnabled; every
-- other file asks NS.Compat. Feature presence on a client is a declaration through ForClient
-- (clients-§4), never feature detection.
--
-- THE STUBS are the library's bodies, globals read bare at call time, so an install missing
-- LibKa0s answers the client questions exactly as one with it. The character keys (CharacterKey,
-- RealmKey) answer nil without the library: they mirror AceDB-3.0's key block, and a second copy of
-- it here would be one more place for the two to drift. A secret part is never answered or joined.
--
-- THE WORLD. InCombatLockdown, IsInInstance and IsInGroup are read here so the in-game simulator
-- can answer them (core/SimSetup.lua wraps every member that is not a fact of the install), and so
-- the simulator's refusals read the same seam the rest of the addon reads.
--
-- THE PROBED SEAMS (/who, inspect, menus, the roster's classes, races and max level). Each reads its
-- client the way docs/forever-probes.md says the code assumes, so a probe that answers otherwise is
-- a finding in one place, never a crash. The class and race lists are per-client seed data, two
-- lists picked once by ClientKey (clients-§5), never one Retail list filtered at run time.
--
-- LOAD-BEARING POSITION: straight after core/Namespace.lua and before core/SimSetup.lua, which wraps
-- every NS.Compat function member at load (Sim-1.0 host contract H2). Read inside functions only.

NS.Compat = NS.Compat or {}
local Compat = NS.Compat
local CompatLib = LibStub and LibStub("LibKa0s-Compat-1.0", true)

--- True when `v` is a 12.0 secret value: the library's guard, else the same one-rung body.
local isSecret = CompatLib and CompatLib.IsSecret or function(v)
  return issecretvalue ~= nil and issecretvalue(v) and true or false
end

-- A plain (non-secret) string, or nil.
local function plainString(v)
  if isSecret(v) or type(v) ~= "string" then return nil end
  return v
end

-- ── The client: LibKa0s-Compat-1.0's, with the stub arm (clients-§3) ──────────────────────────
-- The nil guard keeps a client with neither constant from reading as Forever (nil == nil).

local function isForeverStub()
  return WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
end

local function isRetailStub()
  return WOW_PROJECT_MAINLINE ~= nil and WOW_PROJECT_ID == WOW_PROJECT_MAINLINE and not isForeverStub()
end

local function clientKeyStub()
  if isForeverStub() then return "forever" end
  if isRetailStub() then return "retail" end
  return nil
end

local CLIENT_TOKENS = { retail = true, forever = true, both = true }

local function forClientStub(clients)
  if clients == nil or clients == "both" then return true end
  if type(clients) ~= "table" then error('ForClient: unknown client "' .. tostring(clients) .. '"', 2) end
  local key, hit = clientKeyStub(), false
  for _, token in ipairs(clients) do
    if not CLIENT_TOKENS[token] then error('ForClient: unknown client "' .. tostring(token) .. '"', 2) end
    hit = hit or token == "both" or token == key
  end
  return hit
end

--- Whether this is a WoW Forever client. Exactly one boolean.
Compat.IsForever = CompatLib and CompatLib.IsForever or isForeverStub

--- Whether this is a Retail client (the mainline project id and NOT Forever). Exactly one boolean.
Compat.IsRetail = CompatLib and CompatLib.IsRetail or isRetailStub

--- The client's key: "retail", "forever", or nil when the project constants say neither. The key a
--- per-client table is seeded by, once (clients-§5).
Compat.ClientKey = CompatLib and CompatLib.ClientKey or clientKeyStub

--- Whether a `clients` declaration (nil, "both", or an array of "retail" / "forever" / "both")
--- includes this client; nil means both (clients-§4). An unknown token raises on any client.
Compat.ForClient = CompatLib and CompatLib.ForClient or forClientStub

-- ── The character's name (forever-quirks-§4) ──────────────────────────────────────────────────

--- Whether character names are unique per region (true on WoW Forever, where a character is its
--- first name and surname together and carries no realm). False where the switch is absent.
--- @return boolean
Compat.RegionalNames = CompatLib and CompatLib.RegionalNames or function()
  return RegionalUniqueNamesEnabled ~= nil and RegionalUniqueNamesEnabled() == true
end

--- A unit's whole character name and its realm: "Traxex Silentshot" and a nil realm with regional
--- names (WoW Forever); UnitName's name and realm otherwise (the realm nil on the player's own).
--- With the library absent, the library's own answer from UnitName: with regional names its second
--- value is the SURNAME, joined into the name and never read as a realm (BL-REV: dropping it gave
--- two Forever characters who share a first name one record key). The name is nil for no unit, a
--- secret or ""; the realm nil for a secret or "".
--- @param unit string
--- @return string|nil name, string|nil realm
function Compat.UnitCharacterName(unit)
  local read = CompatLib and CompatLib.UnitCharacterName or UnitName
  if not (unit and read) then return nil end
  local name, realm = read(unit)
  name = plainString(name)
  if not name or name == "" then return nil end
  realm = plainString(realm)
  if realm == "" then realm = nil end
  if not CompatLib and Compat.RegionalNames() then
    if realm then name = name .. " " .. realm end
    realm = nil
  end
  return name, realm
end

--- The player's character key, AceDB-3.0's: "First Surname" with regional names, "Name - Realm"
--- otherwise. Nil until the client can answer, for a secret, and with the library absent.
--- @return string|nil
function Compat.CharacterKey()
  if not (CompatLib and CompatLib.CharacterKey) then return nil end
  return plainString(CompatLib.CharacterKey())
end

--- The player's realm key, AceDB-3.0's: the ruleset ("Hardcore", "RP-PvP", "RP", "PvP", "PvE")
--- with regional names, GetRealmName() otherwise. Nil until the client can answer, for a secret,
--- and with the library absent.
--- @return string|nil
function Compat.RealmKey()
  if not (CompatLib and CompatLib.RealmKey) then return nil end
  return plainString(CompatLib.RealmKey())
end

-- ── The world the simulator can answer ────────────────────────────────────────────────────────

--- Whether the player's combat lockdown is on. False where the API is absent.
--- @return boolean
function Compat.InCombatLockdown()
  return InCombatLockdown ~= nil and InCombatLockdown() == true
end

--- Whether the player is in an instance, and its type ("party", "raid", "pvp", "arena",
--- "scenario"), or false and "none".
--- @return boolean, string
function Compat.IsInInstance()
  if IsInInstance == nil then return false, "none" end
  local inside, kind = IsInInstance()
  return inside == true, kind or "none"
end

--- Whether the player is in a party or raid. False where the API is absent.
--- @return boolean
function Compat.IsInGroup()
  return IsInGroup ~= nil and IsInGroup() == true
end

-- ── Secret values ─────────────────────────────────────────────────────────────────────────────

--- True when `v` is a 12.0 secret value (LibKa0s-Compat-1.0's guard, else one issecretvalue rung).
--- A secret is skipped, never stored, compared or joined (spec §6.1).
--- @param v any
--- @return boolean
function Compat.IsSecret(v)
  return isSecret(v)
end

local function plainNumber(v)
  if isSecret(v) or type(v) ~= "number" then return nil end
  return v
end

local function plainText(v)
  v = plainString(v)
  if v == "" then return nil end
  return v
end

-- ── The roster: classes, races, max level (per-client seed data, clients-§5) ──────────────────

-- Class tokens (classFile). Forever's class ids skip 6 and 10 (forever-quirks-§5), so the list is a
-- declaration, never a 1..GetNumClasses() loop (probe P-CLASS).
local CLASSES = {
  retail = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE",
             "WARLOCK", "MONK", "DRUID", "DEMONHUNTER", "EVOKER" },
  forever = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" },
}

-- Race names as /who's r-"…" filter takes them (enUS), with the faction that can see them. "both" is
-- a neutral race either faction plays. /who lists the player's own faction only (probe P-WHO5).
local RACES = {
  retail = {
    { "Human", "Alliance" }, { "Dwarf", "Alliance" }, { "Night Elf", "Alliance" }, { "Gnome", "Alliance" },
    { "Draenei", "Alliance" }, { "Worgen", "Alliance" }, { "Void Elf", "Alliance" },
    { "Lightforged Draenei", "Alliance" }, { "Dark Iron Dwarf", "Alliance" }, { "Kul Tiran", "Alliance" },
    { "Mechagnome", "Alliance" },
    { "Orc", "Horde" }, { "Undead", "Horde" }, { "Tauren", "Horde" }, { "Troll", "Horde" },
    { "Blood Elf", "Horde" }, { "Goblin", "Horde" }, { "Nightborne", "Horde" },
    { "Highmountain Tauren", "Horde" }, { "Mag'har Orc", "Horde" }, { "Zandalari Troll", "Horde" },
    { "Vulpera", "Horde" },
    { "Pandaren", "both" }, { "Dracthyr", "both" }, { "Earthen", "both" }, { "Haranir", "both" },
  },
  forever = {
    { "Human", "Alliance" }, { "Dwarf", "Alliance" }, { "Night Elf", "Alliance" }, { "Gnome", "Alliance" },
    { "Orc", "Horde" }, { "Undead", "Horde" }, { "Tauren", "Horde" }, { "Troll", "Horde" },
  },
}

-- The level cap when the client cannot answer (probe P-LEVEL): Midnight's on Retail, vanilla's on Forever.
local MAX_LEVEL = { retail = 90, forever = 60 }

-- Picked once, at first use, by ClientKey (clients-§5); Retail's when the client says neither.
local seedKey
local function seed()
  if not seedKey then seedKey = Compat.ClientKey() == "forever" and "forever" or "retail" end
  return seedKey
end

--- This client's class tokens ("WARRIOR", ...), a fresh copy the caller may change. The split planner
--- divides a single level still at the /who cap by these.
--- @return string[]
function Compat.Classes()
  local out = {}
  for i, token in ipairs(CLASSES[seed()]) do out[i] = token end
  return out
end

--- A class token's display name as /who's c-"…" filter takes it (LOCALIZED_CLASS_NAMES_MALE), else
--- the token itself. Nil for a secret or a non-string token.
--- @param token string
--- @return string|nil
function Compat.ClassName(token)
  token = plainText(token)
  if not token then return nil end
  local names = LOCALIZED_CLASS_NAMES_MALE
  return type(names) == "table" and plainText(names[token]) or token
end

--- This client's race names the player's /who can return: the player's faction's and the neutral
--- ones, or every race when the faction is not known (a fresh copy).
--- @return string[]
function Compat.Races()
  local faction = UnitFactionGroup and plainText((UnitFactionGroup("player")))
  if faction ~= "Alliance" and faction ~= "Horde" then faction = nil end
  local out = {}
  for _, row in ipairs(RACES[seed()]) do
    if not faction or row[2] == "both" or row[2] == faction then out[#out + 1] = row[1] end
  end
  return out
end

--- The highest level any character on this client can be: GetMaxLevelForLatestExpansion when it
--- answers a plain positive number, else this client's seeded cap. Never the player's own expansion
--- cap (GetMaxLevelForPlayerExpansion): the planner searches other players, and an account behind the
--- latest expansion would plan no band above its own cap.
--- @return number
function Compat.MaxLevel()
  local v = GetMaxLevelForLatestExpansion and plainNumber(GetMaxLevelForLatestExpansion())
  if v and v > 0 then return v end
  return MAX_LEVEL[seed()]
end

-- ── /who (probes P-WHO1..P-WHO8) ──────────────────────────────────────────────────────────────

--- Send a /who query (C_FriendList.SendWho). The client allows it only from a hardware-event path
--- (P-WHO1), so callers are click and slash handlers. False with no API or an empty query.
--- @param text string
--- @return boolean
function Compat.SendWho(text)
  local fl = C_FriendList
  text = plainText(text)
  if not (text and fl and fl.SendWho) then return false end
  fl.SendWho(text)
  return true
end

--- How many rows the last /who reply holds, and how many matched in total (the server caps the rows
--- at 50, P-WHO3). 0, 0 with no API; a secret count reads 0.
--- @return number shown, number total
function Compat.WhoCount()
  local fl = C_FriendList
  if not (fl and fl.GetNumWhoResults) then return 0, 0 end
  local shown, total = fl.GetNumWhoResults()
  shown = plainNumber(shown) or 0
  return shown, plainNumber(total) or shown
end

--- Row `i` of the last /who reply as a plain table, each field skipped when secret or blank:
--- { name, realm, fullName, guild, level, race, class, classToken, zone, sex }. With regional names
--- (WoW Forever, forever-quirks-§4) the name is whole and the realm nil; otherwise "Name-Realm" is
--- split at its first hyphen (a character name never holds one). Nil when the row or its name is
--- missing or secret (P-WHO2, P-WHO8).
--- @param i number
--- @return table|nil
function Compat.WhoInfo(i)
  local fl = C_FriendList
  if not (fl and fl.GetWhoInfo and plainNumber(i)) then return nil end
  local row = fl.GetWhoInfo(i)
  if isSecret(row) or type(row) ~= "table" then return nil end
  local full = plainText(row.fullName)
  if not full then return nil end
  local name, realm = full, nil
  if not Compat.RegionalNames() then
    local n, r = full:match("^([^%-]+)%-(.+)$")
    if n then name, realm = n, r end
  end
  return {
    name = name, realm = realm, fullName = full,
    guild = plainText(row.fullGuildName),
    level = plainNumber(row.level),
    race = plainText(row.raceStr),
    class = plainText(row.classStr),
    classToken = plainText(row.filename),
    zone = plainText(row.area),
    sex = plainNumber(row.gender),
  }
end

-- ── Inspect (probe P-INSPECT) ─────────────────────────────────────────────────────────────────

--- True when the client allows inspecting `unit` now (CanInspect). False for a secret answer or no API.
--- @param unit string
--- @return boolean
function Compat.CanInspect(unit)
  if not (CanInspect and plainText(unit)) then return false end
  local v = CanInspect(unit)
  if isSecret(v) then return false end
  return v == true or v == 1
end

-- ── Menus (probes P-MENU1, P-MENU2) ───────────────────────────────────────────────────────────

--- Add `fn(owner, rootDescription)` to every menu the game builds with each tag in `tags`
--- (Menu.ModifyMenu; its callbacks run after the game's own entries). Additive: each call adds one
--- more callback per tag, so call it once. Answers how many tags took the callback (0 with no API).
--- @param tags string[]
--- @param fn function
--- @return number
function Compat.ModifyMenus(tags, fn)
  local M = Menu
  if type(M) ~= "table" or type(M.ModifyMenu) ~= "function" then return 0 end
  if type(tags) ~= "table" or type(fn) ~= "function" then return 0 end
  local n = 0
  for _, tag in ipairs(tags) do
    if pcall(M.ModifyMenu, tag, fn) then n = n + 1 end
  end
  return n
end
